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

func _ready() -> void:
    health = max_health
    ammo = magazine_size
    _build_body()
    _setup_input()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    health_changed.emit(health)
    ammo_changed.emit(ammo, reserve_ammo)

func _build_body() -> void:
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    var collider := CollisionShape3D.new()
    collider.shape = capsule
    collider.position.y = 0.9
    add_child(collider)
    camera = Camera3D.new()
    camera.position = Vector3(0, 1.58, 0)
    camera.current = true
    camera.fov = 78
    add_child(camera)
    var imported_rifle := load("res://assets/ec_action_art/EC_ACTION_Rifle.fbx") as PackedScene
    if imported_rifle != null:
        var rifle_instance := imported_rifle.instantiate()
        rifle_instance.name = "EC_ACTION_Rifle"
        rifle_instance.position = Vector3(0.28, -0.28, -0.55)
        rifle_instance.rotation.x = deg_to_rad(-90.0)
        rifle_instance.scale = Vector3.ONE * 0.52
        camera.add_child(rifle_instance)
    else:
        var gun := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = Vector3(0.16, 0.17, 0.62)
        gun.mesh = box
        gun.position = Vector3(0.28, -0.24, -0.48)
        var metal := StandardMaterial3D.new()
        metal.albedo_color = Color(0.075, 0.09, 0.105)
        metal.metallic = 0.82
        metal.roughness = 0.34
        gun.material_override = metal
        camera.add_child(gun)
    muzzle_flash = OmniLight3D.new()
    muzzle_flash.light_color = Color(1.0, 0.63, 0.22)
    muzzle_flash.light_energy = 0.0
    muzzle_flash.omni_range = 3.0
    muzzle_flash.position = Vector3(0.28, -0.2, -0.82)
    camera.add_child(muzzle_flash)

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
        InputMap.action_add_event("fire", fire_event)

func _bind_key(action: String, key: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
        var event := InputEventKey.new()
        event.physical_keycode = key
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
    muzzle_flash.light_energy = move_toward(muzzle_flash.light_energy, 0.0, delta * 24.0)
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
    muzzle_flash.light_energy = 2.6
    var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_basis.z * 100.0)
    query.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var target: Object = hit.collider
        if target and target.has_method("take_damage"):
            target.take_damage(weapon_damage)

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
