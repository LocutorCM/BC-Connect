extends CharacterBody3D
class_name ECPlayer

signal health_changed(value: int)
signal ammo_changed(current: int, reserve: int)
signal player_died

@export var walk_speed := 5.2
@export var sprint_speed := 7.4
@export var mouse_sensitivity := 0.0018
@export var max_health := 100
@export var magazine_size := 30
@export var reload_seconds := 1.45
@export var fire_interval := 0.105
@export var weapon_damage := 34

var health := 100
var ammo := 30
var reserve_ammo := 120
var gravity := 18.0
var pitch := 0.0
var fire_cooldown := 0.0
var reload_left := 0.0
var is_reloading := false
var camera: Camera3D
var muzzle_flash: OmniLight3D
var flash_mesh: MeshInstance3D
var hit_marker_time := 0.0

func _ready() -> void:
    health = max_health
    ammo = magazine_size
    _build_body()
    _setup_input()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    health_changed.emit(health)
    ammo_changed.emit(ammo, reserve_ammo)

func _mat(color: Color, metallic := 0.0, roughness := 0.65) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metallic
    m.roughness = roughness
    return m

func _box(parent: Node3D, label: String, size: Vector3, pos: Vector3, material: Material, bevel_size := 0.025) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    item.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    item.mesh = mesh
    item.position = pos
    item.material_override = material
    parent.add_child(item)
    return item

func _cylinder(parent: Node3D, label: String, radius: float, height: float, pos: Vector3, material: Material, along_forward := false) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    item.name = label
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 16
    item.mesh = mesh
    item.position = pos
    if along_forward:
        item.rotation.x = deg_to_rad(90.0)
    item.material_override = material
    parent.add_child(item)
    return item

func _build_body() -> void:
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    collider.shape = capsule
    collider.position.y = 0.9
    add_child(collider)

    camera = Camera3D.new()
    camera.position = Vector3(0, 1.58, 0)
    camera.current = true
    camera.fov = 78
    add_child(camera)

    # First-person assault rifle built from separate, recognizable weapon components.
    var gun := Node3D.new()
    gun.name = "EC_ACTION_Assault_Rifle"
    gun.position = Vector3(0.30, -0.29, -0.55)
    camera.add_child(gun)
    var black := _mat(Color(0.045, 0.055, 0.061), 0.78, 0.32)
    var polymer := _mat(Color(0.105, 0.12, 0.105), 0.12, 0.78)
    var steel := _mat(Color(0.22, 0.24, 0.24), 0.88, 0.28)
    var glass := _mat(Color(0.025, 0.09, 0.105), 0.55, 0.18)
    var brass := _mat(Color(0.48, 0.29, 0.10), 0.75, 0.3)

    _box(gun, "Upper_Receiver", Vector3(0.19, 0.19, 0.48), Vector3(0, 0, -0.43), black)
    _box(gun, "Lower_Receiver", Vector3(0.17, 0.17, 0.35), Vector3(0, -0.13, -0.42), steel)
    _box(gun, "Handguard", Vector3(0.17, 0.16, 0.43), Vector3(0, 0.015, -0.83), polymer)
    _box(gun, "Buttstock", Vector3(0.17, 0.19, 0.38), Vector3(0, 0.015, -0.055), polymer)
    _box(gun, "Stock_Rubber_Pad", Vector3(0.18, 0.20, 0.055), Vector3(0, 0.015, 0.145), black)
    _cylinder(gun, "Rifle_Barrel", 0.035, 0.62, Vector3(0, 0.015, -1.30), steel, true)
    _cylinder(gun, "Muzzle_Brake", 0.055, 0.13, Vector3(0, 0.015, -1.66), black, true)
    _box(gun, "Magazine", Vector3(0.13, 0.31, 0.19), Vector3(0, -0.34, -0.55), black)
    _box(gun, "Magazine_Floorplate", Vector3(0.14, 0.035, 0.20), Vector3(0, -0.51, -0.55), steel)
    _box(gun, "Pistol_Grip", Vector3(0.12, 0.25, 0.15), Vector3(0, -0.29, -0.27), polymer)
    _box(gun, "Trigger_Guard", Vector3(0.13, 0.035, 0.14), Vector3(0, -0.23, -0.48), steel)
    _box(gun, "Top_Picatinny_Rail", Vector3(0.08, 0.045, 0.76), Vector3(0, 0.13, -0.75), steel)
    for i in range(7):
        _box(gun, "Rail_Tooth_%02d" % i, Vector3(0.19, 0.025, 0.035), Vector3(0, 0.155, -0.49 - float(i) * 0.085), black)
    _box(gun, "Optic_Base", Vector3(0.13, 0.07, 0.20), Vector3(0, 0.21, -0.48), black)
    _cylinder(gun, "Red_Dot_Optic", 0.075, 0.18, Vector3(0, 0.29, -0.48), glass)
    _box(gun, "Front_Sight", Vector3(0.045, 0.13, 0.06), Vector3(0, 0.15, -1.08), steel)
    _box(gun, "Side_Rail_Left", Vector3(0.035, 0.055, 0.34), Vector3(-0.105, 0.015, -0.86), steel)
    _box(gun, "Side_Rail_Right", Vector3(0.035, 0.055, 0.34), Vector3(0.105, 0.015, -0.86), steel)
    _box(gun, "Selector", Vector3(0.025, 0.06, 0.11), Vector3(0.105, -0.055, -0.38), brass)

    muzzle_flash = OmniLight3D.new()
    muzzle_flash.light_color = Color(1.0, 0.58, 0.19)
    muzzle_flash.light_energy = 0.0
    muzzle_flash.omni_range = 3.0
    muzzle_flash.position = Vector3(0, 0.015, -1.72)
    gun.add_child(muzzle_flash)
    flash_mesh = MeshInstance3D.new()
    var flash := SphereMesh.new()
    flash.radius = 0.10
    flash.height = 0.22
    flash_mesh.mesh = flash
    flash_mesh.position = muzzle_flash.position
    flash_mesh.material_override = _mat(Color(1.0, 0.55, 0.12), 0.0, 0.2)
    flash_mesh.visible = false
    gun.add_child(flash_mesh)

func _setup_input() -> void:
    _bind_key("move_forward", KEY_W)
    _bind_key("move_back", KEY_S)
    _bind_key("move_left", KEY_A)
    _bind_key("move_right", KEY_D)
    _bind_key("jump", KEY_SPACE)
    _bind_key("sprint", KEY_SHIFT)
    _bind_key("reload", KEY_R)
    _bind_key("pause", KEY_ESCAPE)
    if not InputMap.has_action("fire"):
        InputMap.add_action("fire")
    var fire_event := InputEventMouseButton.new()
    fire_event.button_index = MOUSE_BUTTON_LEFT
    if not InputMap.action_has_event("fire", fire_event):
        InputMap.action_add_event("fire", fire_event)

func _bind_key(action: String, key: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventKey.new()
    event.physical_keycode = key
    if not InputMap.action_has_event(action, event):
        InputMap.action_add_event(action, event)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        pitch = clampf(pitch - event.relative.y * mouse_sensitivity, -1.35, 1.35)
        camera.rotation.x = pitch
    if event.is_action_pressed("pause"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
    if event.is_action_pressed("reload"):
        start_reload()

func _physics_process(delta: float) -> void:
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    hit_marker_time = maxf(0.0, hit_marker_time - delta)
    muzzle_flash.light_energy = move_toward(muzzle_flash.light_energy, 0.0, delta * 24.0)
    flash_mesh.visible = muzzle_flash.light_energy > 0.2
    if is_reloading:
        reload_left -= delta
        if reload_left <= 0.0:
            var loaded := mini(magazine_size - ammo, reserve_ammo)
            ammo += loaded
            reserve_ammo -= loaded
            is_reloading = false
            ammo_changed.emit(ammo, reserve_ammo)
    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed
    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = 6.2
    move_and_slide()
    if Input.is_action_pressed("fire"):
        fire()

func fire() -> void:
    if fire_cooldown > 0.0 or is_reloading:
        return
    if ammo <= 0:
        start_reload()
        return
    fire_cooldown = fire_interval
    ammo -= 1
    ammo_changed.emit(ammo, reserve_ammo)
    muzzle_flash.light_energy = 3.2
    flash_mesh.visible = true
    var origin := camera.global_position
    var query := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_basis.z * 120.0)
    query.exclude = [get_rid()]
    query.collide_with_areas = true
    query.collide_with_bodies = true
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var target: Object = hit.get("collider")
        if target is Node and target.has_method("take_damage"):
            target.take_damage(weapon_damage)
            hit_marker_time = 0.16

func start_reload() -> void:
    if is_reloading or ammo == magazine_size or reserve_ammo <= 0:
        return
    is_reloading = true
    reload_left = reload_seconds

func take_damage(amount: int) -> void:
    health = maxi(0, health - amount)
    health_changed.emit(health)
    if health <= 0:
        player_died.emit()
        set_physics_process(false)
