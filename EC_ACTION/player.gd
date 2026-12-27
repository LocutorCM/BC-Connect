extends CharacterBody3D

signal health_changed(value: int)
signal ammo_changed(current: int, reserve: int)
signal died

var health := 100
var ammo := 30
var reserve := 120
var camera: Camera3D
var ray: RayCast3D
var move_touch := Vector2.ZERO
var firing := false
var aiming := false
var crouching := false
var look_sensitivity := 1.0
var cooldown := false
var reloading := false
var pitch := 0.0
var weapon_root: Node3D
var muzzle_flash: MeshInstance3D
var muzzle_light: OmniLight3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	collision.shape = capsule
	add_child(collision)
	var pivot := Node3D.new()
	pivot.position.y = 0.62
	add_child(pivot)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 82
	pivot.add_child(camera)
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -85)
	ray.enabled = true
	camera.add_child(ray)
	_build_weapon()
	health_changed.emit(health)
	ammo_changed.emit(ammo, reserve)

func _build_weapon() -> void:
	weapon_root = Node3D.new()
	weapon_root.position = Vector3(0.34, -0.31, -0.58)
	weapon_root.rotation_degrees = Vector3(-2, -7, 0)
	camera.add_child(weapon_root)
	var body_mat := _mat(Color(0.075, 0.095, 0.105), 0.62, 0.65)
	var metal_mat := _mat(Color(0.19, 0.22, 0.23), 0.35, 0.82)
	var grip_mat := _mat(Color(0.045, 0.052, 0.05), 0.9, 0.0)
	_weapon_box(Vector3(0, 0, 0), Vector3(0.18, 0.20, 0.72), body_mat)
	_weapon_box(Vector3(0, 0.13, -0.12), Vector3(0.15, 0.11, 0.42), metal_mat)
	_weapon_box(Vector3(0, 0.16, -0.47), Vector3(0.055, 0.07, 0.55), metal_mat)
	_weapon_box(Vector3(0, 0.03, -0.86), Vector3(0.07, 0.07, 0.42), body_mat)
	_weapon_box(Vector3(0, -0.16, 0.17), Vector3(0.14, 0.30, 0.18), grip_mat)
	_weapon_box(Vector3(0, -0.22, -0.18), Vector3(0.14, 0.28, 0.20), grip_mat)
	_weapon_box(Vector3(0, 0.24, -0.12), Vector3(0.08, 0.06, 0.20), grip_mat)
	_weapon_box(Vector3(0, 0.22, -0.48), Vector3(0.10, 0.04, 0.12), grip_mat)
	_weapon_box(Vector3(0, 0.02, 0.42), Vector3(0.22, 0.10, 0.22), body_mat)
	_weapon_box(Vector3(0, 0.18, -0.72), Vector3(0.12, 0.045, 0.10), grip_mat)
	_weapon_box(Vector3(0, 0.27, -0.12), Vector3(0.035, 0.06, 0.30), metal_mat)
	muzzle_flash = MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.10
	flash_mesh.height = 0.34
	muzzle_flash.mesh = flash_mesh
	var flash_mat := StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.albedo_color = Color(1.0, 0.52, 0.12)
	flash_mat.emission_enabled = true
	flash_mat.emission = Color(1.0, 0.25, 0.035)
	flash_mat.emission_energy_multiplier = 3.0
	muzzle_flash.material_override = flash_mat
	muzzle_flash.position = Vector3(0, 0.02, -1.13)
	muzzle_flash.visible = false
	weapon_root.add_child(muzzle_flash)
	muzzle_light = OmniLight3D.new()
	muzzle_light.position = muzzle_flash.position
	muzzle_light.light_color = Color(1.0, 0.38, 0.10)
	muzzle_light.light_energy = 2.4
	muzzle_light.omni_range = 4.5
	muzzle_light.visible = false
	weapon_root.add_child(muzzle_light)

func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _weapon_box(pos: Vector3, size: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.material_override = material
	part.position = pos
	weapon_root.add_child(part)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative)
	elif event is InputEventScreenDrag and event.position.x > get_viewport().get_visible_rect().size.x * 0.38:
		_look(event.relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _look(value: Vector2) -> void:
	rotate_y(-value.x * 0.0024 * look_sensitivity)
	pitch = clamp(pitch - value.y * 0.0024 * look_sensitivity, -1.28, 1.28)
	camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	var keys := Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"), Input.get_action_strength("move_back") - Input.get_action_strength("move_forward"))
	var axes := move_touch if move_touch.length() > 0.08 else keys
	var direction := (transform.basis * Vector3(axes.x, 0, axes.y)).normalized()
	velocity.x = direction.x * 5.2 if direction.length() > 0.01 else move_toward(velocity.x, 0, 30 * delta)
	velocity.z = direction.z * 5.2 if direction.length() > 0.01 else move_toward(velocity.z, 0, 30 * delta)
	if Input.is_action_just_pressed("jump"):
		jump()
	move_and_slide()
	if (firing or Input.is_action_pressed("fire")) and not cooldown:
		shoot()
	if Input.is_action_just_pressed("reload"):
		reload_weapon()

func set_move(value: Vector2) -> void:
	move_touch = value.limit_length(1)

func set_firing(value: bool) -> void:
	firing = value

func set_aiming(value: bool) -> void:
	aiming = value
	if camera:
		var tween := create_tween()
		tween.tween_property(camera, "fov", 58.0 if aiming else 82.0, 0.12)

func toggle_crouch() -> void:
	crouching = not crouching
	var collision_node := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision_node and collision_node.shape is CapsuleShape3D:
		collision_node.shape.height = 1.15 if crouching else 1.8

func set_look_sensitivity(value: float) -> void:
	look_sensitivity = clampf(value, 0.4, 2.5)

func jump() -> void:
	if is_on_floor():
		velocity.y = 4.7

func shoot() -> void:
	if ammo <= 0 or reloading:
		return
	cooldown = true
	ammo -= 1
	ammo_changed.emit(ammo, reserve)
	if weapon_root:
		_show_muzzle_flash()
		weapon_root.position.z = -0.64
		var tween := create_tween()
		tween.tween_property(weapon_root, "position:z", -0.58, 0.09)
	ray.force_raycast_update()
	if ray.is_colliding():
		var hit := ray.get_collider()
		if hit and hit.has_method("take_damage"):
			hit.take_damage(34)
	await get_tree().create_timer(0.115).timeout
	cooldown = false

func _show_muzzle_flash() -> void:
	if not is_instance_valid(muzzle_flash):
		return
	muzzle_flash.visible = true
	muzzle_light.visible = true
	await get_tree().create_timer(0.055).timeout
	if is_instance_valid(muzzle_flash):
		muzzle_flash.visible = false
		muzzle_light.visible = false

func reload_weapon() -> void:
	if reloading or ammo >= 30 or reserve <= 0:
		return
	reloading = true
	await get_tree().create_timer(1.35).timeout
	var amount: int = mini(30 - ammo, reserve)
	ammo += amount
	reserve -= amount
	ammo_changed.emit(ammo, reserve)
	reloading = false

func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health)
	if health == 0:
		died.emit()
