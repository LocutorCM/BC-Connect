# EC ACTION - O3DE Editor scene bootstrap.
# Run from O3DE Editor Python Console after importing Assets/Art:
# exec(open(r"<project>/Tools/O3DE/Build_EC_ACTION_Level.py").read())
#
# Uses the documented Editor Python Bindings API. It creates a level and a
# configurable entity/component skeleton. Asset property labels can vary by
# engine release; unresolved assignments are printed for inspection.
import os
import re
import azlmbr.bus as bus
import azlmbr.editor as editor
import azlmbr.entity as entity
import azlmbr.math as math
import azlmbr.components as components
import azlmbr.asset
import azlmbr.legacy.general
from azlmbr.entity import EntityId

PROJECT_ASSETS = {
    "environment": "Assets/Art/EC_ACTION_Coastal_Ruins_Environment.azmodel",
    "environment_physx": "Assets/Art/EC_ACTION_Coastal_Ruins_Environment.pxmesh",
    "enemy_actor": "Assets/Art/EC_ACTION_Enemy_Soldier.actor",
    "rifle": "Assets/Art/EC_ACTION_Rifle.azmodel",
    "input_bindings": "Assets/Input/EC_ACTION.inputbindings",
    "mobile_hud": "UI/Canvases/EC_ACTION_MobileHUD.uicanvas",
    "player_script": "Assets/Scripts/ECPlayerController.lua",
    "health_script": "Assets/Scripts/ECPlayerHealth.lua",
    "weapon_script": "Assets/Scripts/ECWeaponController.lua",
    "wave_script": "Assets/Scripts/ECWaveDirector.lua",
    "session_script": "Assets/Scripts/ECGameSession.lua",
    "enemy_script": "Assets/Scripts/ECEnemyBrain.lua",
}
LEVEL_NAME = "EC_ACTION_Coastal_Ruins"
ENEMY_POOL_SIZE = 12

def log(message):
    print("[EC ACTION LEVEL] " + str(message))

def asset_id(path):
    try:
        result = azlmbr.asset.AssetCatalogRequestBus(
            bus.Broadcast, "GetAssetIdByPath", path, math.Uuid(), False)
        if result and result.IsValid():
            return result
    except Exception as exc:
        log("Asset lookup failed for {}: {}".format(path, exc))
    log("Asset not ready in catalog: " + path)
    return None

def create_entity(name, position=(0.0, 0.0, 0.0), parent=None):
    parent_id = parent if parent is not None else EntityId()
    eid = editor.ToolsApplicationRequestBus(bus.Broadcast, "CreateNewEntity", parent_id)
    if not eid or not eid.IsValid():
        raise RuntimeError("Could not create entity: " + name)
    editor.EditorEntityAPIBus(bus.Event, "SetName", eid, name)
    vec = math.Vector3(float(position[0]), float(position[1]), float(position[2]))
    components.TransformBus(bus.Event, "SetLocalTranslation", eid, vec)
    return eid

def add_component(eid, type_name, required=False):
    ids = editor.EditorComponentAPIBus(bus.Broadcast, "FindComponentTypeIds", [type_name])
    if not ids:
        if required:
            raise RuntimeError("Required component type not found: " + type_name)
        log("Optional component unavailable: " + type_name)
        return None
    outcome = editor.EditorComponentAPIBus(bus.Broadcast, "AddComponentsOfType", eid, [ids[0]])
    if not outcome.IsSuccess():
        if required:
            raise RuntimeError("Could not add component: " + type_name)
        log("Could not add optional component: " + type_name)
        return None
    return outcome.GetValue()[0]

def set_property(component_id, tokens, value):
    if component_id is None:
        return False
    paths = editor.EditorComponentAPIBus(bus.Broadcast, "BuildComponentPropertyList", component_id)
    normalize = lambda value: re.sub(r"[^a-z0-9]", "", value.lower())
    tokens = [normalize(t) for t in tokens]
    candidates = [p for p in paths if all(t in normalize(p) for t in tokens)]
    for path in candidates:
        try:
            outcome = editor.EditorComponentAPIBus(bus.Broadcast, "SetComponentProperty", component_id, path, value)
            if outcome.IsSuccess():
                log("Set {} = {}".format(path, value))
                return True
        except Exception:
            pass
    log("Property not set; component paths matching {}: {}".format(tokens, candidates))
    return False

def set_asset_property(component_id, asset_path, token):
    aid = asset_id(asset_path)
    if aid is None:
        return False
    return set_property(component_id, token, aid)

def add_lua(eid, script_path, custom_properties=None):
    comp = add_component(eid, "Lua Script", required=True)
    paths = editor.EditorComponentAPIBus(bus.Broadcast, "BuildComponentPropertyList", comp)
    candidates = [p for p in paths if "script" in p.lower() and ("asset" in p.lower() or "file" in p.lower())]
    assigned = False
    sid = asset_id(script_path)
    if sid:
        for path in candidates:
            try:
                outcome = editor.EditorComponentAPIBus(bus.Broadcast, "SetComponentProperty", comp, path, sid)
                if outcome.IsSuccess():
                    assigned = True
                    log("Attached {} to {}".format(script_path, eid.ToString()))
                    break
            except Exception:
                pass
    if not assigned:
        log("Lua script asset assignment needs review: {} ; paths={}".format(script_path, paths))
    azlmbr.legacy.general.idle_wait(0.25)
    for key, value in (custom_properties or {}).items():
        set_property(comp, [key], value)
    return comp

def add_enemy_pool(wave_entity, target_entity, actor_asset):
    enemy_ids = []
    for i in range(ENEMY_POOL_SIZE):
        angle = (i / float(ENEMY_POOL_SIZE)) * 6.283185307
        import math as pymath
        x = pymath.cos(angle) * 23.0
        y = pymath.sin(angle) * 23.0
        enemy = create_entity("EC_ACTION_Enemy_{:02d}".format(i + 1), (x, y, 1.0))
        actor = add_component(enemy, "Actor", required=True)
        set_asset_property(actor, actor_asset, ["actor", "asset"])
        motion = add_component(enemy, "Simple Motion", required=False)
        if motion:
            set_asset_property(motion, "Assets/Art/EC_ACTION_Enemy_Soldier.motion", ["motion"])
            set_property(motion, ["loopmotion"], True)
            set_property(motion, ["playonactive"], True)
        add_component(enemy, "Capsule Shape", required=False)
        add_component(enemy, "PhysX Dynamic Rigid Body", required=False)
        add_component(enemy, "PhysX Shape Collider", required=False)
        brain = add_lua(enemy, PROJECT_ASSETS["enemy_script"], {
            "TargetEntity": target_entity,
            "WaveDirectorEntity": wave_entity
        })
        enemy_ids.append(enemy)
    return enemy_ids

def append_entity_array(component_id, token, entity_ids):
    try:
        pte_result = editor.EditorComponentAPIBus(
            bus.Broadcast, "BuildComponentPropertyTreeEditor", component_id)
        if not pte_result.IsSuccess():
            log("Could not build property editor for enemy pool")
            return False
        pte = pte_result.GetValue()
        paths = pte.build_paths_list()
        for path in paths:
            if token.lower() in path.lower() and pte.is_container(path):
                pte.reset_container(path)
                for eid in entity_ids:
                    result = pte.append_container_item(path, eid)
                    if hasattr(result, "IsSuccess") and not result.IsSuccess():
                        raise RuntimeError("Failed appending enemy EntityId")
                log("Assigned {} enemy references to {}".format(len(entity_ids), path))
                return True
    except Exception as exc:
        log("Could not populate enemy pool property: " + str(exc))
    return False

def main():
    # Prevent accidental duplicate generation.
    search = entity.SearchFilter()
    search.names = ["EC_ACTION_Player"]
    found = entity.SearchBus(bus.Broadcast, "SearchEntities", search)
    if found:
        log("EC_ACTION_Player already exists. Remove the old level entities or create a fresh level before rerunning.")
        return

    azlmbr.legacy.general.create_level_no_prompt(LEVEL_NAME, 128, 1.0, False)
    azlmbr.legacy.general.idle_wait(2.0)

    # Environment mesh and collision.
    environment = create_entity("EC_ACTION_Coastal_Ruins_Environment")
    mesh = add_component(environment, "Mesh", required=True)
    set_asset_property(mesh, PROJECT_ASSETS["environment"], ["mesh", "asset"])
    add_component(environment, "PhysX Static Rigid Body", required=False)
    collider = add_component(environment, "PhysX Mesh Collider", required=False)
    if collider:
        set_asset_property(collider, PROJECT_ASSETS["environment_physx"], ["mesh", "asset"])
    else:
        add_component(environment, "Box Shape", required=False)
        add_component(environment, "PhysX Shape Collider", required=False)

    # Player root, camera, health receiver and weapon.
    player = create_entity("EC_ACTION_Player", (0.0, -42.0, 1.0))
    input_component = add_component(player, "Input", required=True)
    set_asset_property(input_component, PROJECT_ASSETS["input_bindings"], ["bindings"])
    add_component(player, "PhysX Character Controller", required=True)
    player_controller = add_lua(player, PROJECT_ASSETS["player_script"])
    camera = create_entity("EC_ACTION_Player_Camera", (0.0, 0.0, 1.6), player)
    add_component(camera, "Camera", required=True)
    set_property(player_controller, ["cameraentity"], camera)

    health_entity = create_entity("EC_ACTION_Player_Health", (0.0, 0.0, 0.0), player)
    add_lua(health_entity, PROJECT_ASSETS["health_script"])

    weapon = create_entity("EC_ACTION_Rifle", (0.24, 0.32, -0.24), camera)
    weapon_mesh = add_component(weapon, "Mesh", required=True)
    set_asset_property(weapon_mesh, PROJECT_ASSETS["rifle"], ["mesh", "asset"])
    weapon_script = add_lua(weapon, PROJECT_ASSETS["weapon_script"])
    set_property(weapon_script, ["cameraentity"], camera)

    # Wave manager and a pool of 12 pre-placed enemies. Later waves reuse this pool.
    wave_entity = create_entity("EC_ACTION_Wave_Director")
    wave_script = add_lua(wave_entity, PROJECT_ASSETS["wave_script"])
    enemies = add_enemy_pool(wave_entity, health_entity, PROJECT_ASSETS["enemy_actor"])
    append_entity_array(wave_script, "EnemyEntities", enemies)

    session = create_entity("EC_ACTION_Game_Session")
    session_script = add_lua(session, PROJECT_ASSETS["session_script"])
    set_property(session_script, ["playerentity"], health_entity)

    hud = create_entity("EC_ACTION_Mobile_HUD")
    hud_canvas = add_component(hud, "UI Canvas Asset Ref", required=False)
    if hud_canvas:
        set_asset_property(hud_canvas, PROJECT_ASSETS["mobile_hud"], ["canvas", "asset"])

    azlmbr.legacy.general.save_level()
    log("Level creation finished. Check the log for unresolved asset/property assignments.")
    log("Open the level and press Ctrl+G only after Asset Processor reports all FBX assets ready.")

main()
