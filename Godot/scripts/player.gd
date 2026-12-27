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
@export var reload_seconds := 1.65
@export var fire_interval := 0.105
@export var weapon_damage := 34
const RIFLE_SCENE := "res://assets/external/EC_ACTION_Assault_Rifle.glb"
var health := 100
var ammo := 30
var reserve_ammo := 120
var gravity := 18.0
var pitch := 0.0
var fire_cooldown := 0.0
var reload_left := 0.0
var is_reloading := false
var is_aiming := false
var camera: Camera3D
var weapon_root: Node3D
var weapon_animation: AnimationPlayer
var muzzle_flash: OmniLight3D
var flash_mesh: MeshInstance3D
var hit_marker_time := 0.0
var recoil := 0.0
var bob_time := 0.0
var base_weapon_position := Vector3(0.34, -0.31, -0.58)

func _ready() -> void:
    health = max_health
    ammo = magazine_size
    _build_body()
    _setup_input()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    health_changed.emit(health)
    ammo_changed.emit(ammo, reserve_ammo)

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
    camera.fov = 78.0
    camera.near = 0.05
    add_child(camera)
    weapon_root = Node3D.new()
    weapon_root.name = "FirstPersonWeapon"
    weapon_root.position = base_weapon_position
    camera.add_child(weapon_root)
    var rifle_resource := load(RIFLE_SCENE)
    if rifle_resource is PackedScene:
        var rifle := rifle_resource.instantiate() as Node3D
        rifle.name = "CC0_GameReady_Assault_Rifle"
        rifle.rotation.y = PI
        weapon_root.add_child(rifle)
        weapon_animation = rifle.find_child("AnimationPlayer", true, false) as AnimationPlayer
        if weapon_animation == null:
            weapon_animation = weapon_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
    else:
        push_error("No se encontró el modelo de rifle CC0: " + RIFLE_SCENE)
    muzzle_flash = OmniLight3D.new()
    muzzle_flash.light_color = Color(1.0, 0.58, 0.19)
    muzzle_flash.light_energy = 0.0
    muzzle_flash.omni_range = 2.8
    muzzle_flash.position = Vector3(0.0, 0.04, -0.94)
    weapon_root.add_child(muzzle_flash)
    flash_mesh = MeshInstance3D.new()
    var flash := SphereMesh.new()
    flash.radius = 0.075
    flash.height = 0.16
    flash_mesh.mesh = flash
    flash_mesh.position = muzzle_flash.position
    var flash_material := StandardMaterial3D.new()
    flash_material.albedo_color = Color(1.0, 0.48, 0.09)
    flash_material.emission_enabled = true
    flash_material.emission = Color(1.0, 0.3, 0.035)
    flash_material.emission_energy_multiplier = 4.0
    flash_mesh.material_override = flash_material
    flash_mesh.visible = false
    weapon_root.add_child(flash_mesh)

func _setup_input() -> void:
    _bind_key("move_forward", KEY_W)
    _bind_key("move_back", KEY_S)
    _bind_key("move_left", KEY_A)
    _bind_key("move_right", KEY_D)
    _bind_key("jump", KEY_SPACE)
    _bind_key("sprint", KEY_SHIFT)
    _bind_key("reload", KEY_R)
    _bind_key("pause", KEY_ESCAPE)
    _bind_mouse("fire", MOUSE_BUTTON_LEFT)
    _bind_mouse("aim", MOUSE_BUTTON_RIGHT)

func _bind_key(action: String, key: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventKey.new()
    event.physical_keycode = key
    if not InputMap.action_has_event(action, event):
        InputMap.action_add_event(action, event)

func _bind_mouse(action: String, button: MouseButton) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventMouseButton.new()
    event.button_index = button
    if not InputMap.action_has_event(action, event):
        InputMap.action_add_event(action, event)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        pitch = clampf(pitch - event.relative.y * mouse_sensitivity, -1.30, 1.30)
        camera.rotation.x = pitch
    if event.is_action_pressed("pause"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
    if event.is_action_pressed("reload"):
        start_reload()
    if event.is_action_pressed("aim"):
        is_aiming = true
    if event.is_action_released("aim"):
        is_aiming = false

func _physics_process(delta: float) -> void:
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    hit_marker_time = maxf(0.0, hit_marker_time - delta)
    muzzle_flash.light_energy = move_toward(muzzle_flash.light_energy, 0.0, delta * 30.0)
    flash_mesh.visible = muzzle_flash.light_energy > 0.2
    if is_reloading:
        reload_left -= delta
        if reload_left <= 0.0:
            var loaded := mini(magazine_size - ammo, reserve_ammo)
            ammo += loaded
            reserve_ammo -= loaded
            is_reloading = false
            _play_weapon_animation("magazine-close")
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
    var moving := Vector2(velocity.x, velocity.z).length() > 0.35
    if moving and is_on_floor() and not is_aiming:
        bob_time += delta * (12.0 if Input.is_action_pressed("sprint") else 8.0)
    else:
        bob_time = move_toward(bob_time, 0.0, delta * 5.0)
    recoil = move_toward(recoil, 0.0, delta * 2.8)
    camera.fov = lerpf(camera.fov, 57.0 if is_aiming else 78.0, 1.0 - exp(-delta * 10.0))
    var target_pos := Vector3(0.0, -0.245, -0.50) if is_aiming else base_weapon_position
    target_pos.y += sin(bob_time) * (0.008 if moving else 0.0) - recoil * 0.055
    target_pos.x += cos(bob_time * 0.5) * (0.006 if moving else 0.0)
    weapon_root.position = weapon_root.position.lerp(target_pos, 1.0 - exp(-delta * 12.0))
    weapon_root.rotation.x = lerpf(weapon_root.rotation.x, recoil * 0.12, 1.0 - exp(-delta * 15.0))

func fire() -> void:
    if fire_cooldown > 0.0 or is_reloading:
        return
    if ammo <= 0:
        start_reload()
        return
    fire_cooldown = fire_interval
    ammo -= 1
    ammo_changed.emit(ammo, reserve_ammo)
    recoil = 1.0 if is_aiming else 1.45
    muzzle_flash.light_energy = 3.0
    flash_mesh.visible = true
    var origin := camera.global_position
    var spread := 0.0 if is_aiming else 0.0035
    var local_offset := Vector3(randf_range(-spread, spread), randf_range(-spread, spread), 0.0)
    var direction := -camera.global_basis.z + camera.global_basis.x * local_offset.x + camera.global_basis.y * local_offset.y
    var query := PhysicsRayQueryParameters3D.create(origin, origin + direction.normalized() * 150.0)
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
    _play_weapon_animation("magazine-open")

func _play_weapon_animation(fragment: String) -> void:
    if weapon_animation == null:
        return
    for animation_name in weapon_animation.get_animation_list():
        if fragment in animation_name.to_lower():
            weapon_animation.play(animation_name)
            return

func take_damage(amount: int) -> void:
    health = maxi(0, health - amount)
    health_changed.emit(health)
    if health <= 0:
        player_died.emit()
        set_physics_process(false)
