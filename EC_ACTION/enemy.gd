extends CharacterBody3D

signal eliminated

var hp := 100
var target: Node3D
var attack_cooldown := 0.0
var walk_phase := 0.0
var torso: MeshInstance3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	if _load_soldier_model():
		return
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.82
	collision.shape = capsule
	add_child(collision)
	var skin := _mat(Color(0.30, 0.34, 0.27))
	var clothes := _mat(Color(0.13, 0.17, 0.15))
	var torn := _mat(Color(0.22, 0.12, 0.10))
	var dark := _mat(Color(0.055, 0.065, 0.06))
	var leather := _mat(Color(0.075, 0.065, 0.048))
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.95, 0.22, 0.035)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.8, 0.08, 0.01)
	eye_mat.emission_energy_multiplier = 1.8
	_part(Vector3(0, 1.28, 0), Vector3(0.66, 0.78, 0.34), clothes, Vector3.ZERO)
	_part(Vector3(0, 1.30, -0.19), Vector3(0.43, 0.50, 0.09), leather, Vector3.ZERO)
	_part(Vector3(0, 1.52, -0.245), Vector3(0.12, 0.48, 0.035), torn, Vector3(0, 0, -0.12))
	_part(Vector3(0, 1.23, 0.20), Vector3(0.34, 0.48, 0.22), dark, Vector3.ZERO)
	_part(Vector3(-0.36, 1.55, 0), Vector3(0.22, 0.22, 0.38), leather, Vector3.ZERO)
	_part(Vector3(0.36, 1.55, 0), Vector3(0.22, 0.22, 0.38), leather, Vector3.ZERO)
	_part(Vector3(0, 0.91, 0), Vector3(0.42, 0.34, 0.3), torn, Vector3.ZERO)
	_sphere(Vector3(0, 1.91, 0), 0.205, skin)
	_part(Vector3(0, 1.98, -0.18), Vector3(0.27, 0.075, 0.045), dark, Vector3.ZERO)
	_sphere(Vector3(-0.085, 1.94, -0.186), 0.025, eye_mat)
	_sphere(Vector3(0.085, 1.94, -0.186), 0.025, eye_mat)
	_part(Vector3(0, 1.77, -0.17), Vector3(0.17, 0.045, 0.05), dark, Vector3.ZERO)
	_part(Vector3(0, 1.68, 0), Vector3(0.20, 0.18, 0.20), skin, Vector3.ZERO)
	left_arm = _limb(Vector3(-0.48, 1.42, 0), 0.68, clothes, skin)
	right_arm = _limb(Vector3(0.48, 1.42, 0), 0.68, clothes, skin)
	left_leg = _limb(Vector3(-0.19, 0.55, 0), 0.72, dark, torn)
	right_leg = _limb(Vector3(0.19, 0.55, 0), 0.72, dark, torn)
	_part(Vector3(-0.16, 1.31, -0.19), Vector3(0.10, 0.20, 0.04), torn, Vector3(0, 0, -0.3))
	_part(Vector3(0.20, 1.12, -0.19), Vector3(0.08, 0.24, 0.04), torn, Vector3(0, 0, 0.2))

func _load_soldier_model() -> bool:
	# Soldier.glb se descarga en CI y se importa como recurso de Godot.
	if not ResourceLoader.exists("res://Soldier.glb"):
		return false
	var packed := load("res://Soldier.glb") as PackedScene
	if packed == null:
		push_warning("No se pudo cargar Soldier.glb; se usará el personaje provisional.")
		return false
	var visual := packed.instantiate() as Node3D
	if visual == null:
		return false
	add_child(visual)
	visual.name = "SoldierVisual"
	visual.position = Vector3.ZERO
	visual.scale = Vector3.ONE
	_prepare_soldier_visual(visual)
	var animator := _find_animation_player(visual)
	if animator:
		var preferred := ["Run", "run", "Walking", "Walk", "walking", "Idle", "idle"]
		for animation_name in preferred:
			if animator.has_animation(animation_name):
				animator.play(animation_name)
				break
	return true

func _prepare_soldier_visual(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mesh_node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if mesh_node.mesh:
			for surface_index in range(mesh_node.mesh.get_surface_count()):
				var material := mesh_node.get_active_material(surface_index)
				if material is StandardMaterial3D:
					var tuned := (material as StandardMaterial3D).duplicate() as StandardMaterial3D
					tuned.roughness = 0.75
					tuned.metallic = 0.08
					tuned.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					mesh_node.set_surface_override_material(surface_index, tuned)
	for child in node.get_children():
		_prepare_soldier_visual(child)

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null

func _sphere(pos: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	add_child(node)
	return node

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.92
	return m

func _part(pos: Vector3, size: Vector3, material: Material, rotation: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = rotation
	add_child(node)
	return node

func _limb(pos: Vector3, length: float, material: Material, end_material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	add_child(pivot)
	var upper := MeshInstance3D.new()
	var upper_mesh := CapsuleMesh.new()
	upper_mesh.radius = 0.145
	upper_mesh.height = length * 0.72
	upper.mesh = upper_mesh
	upper.material_override = material
	upper.position.y = -length * 0.22
	pivot.add_child(upper)
	var lower := MeshInstance3D.new()
	var lower_mesh := CapsuleMesh.new()
	lower_mesh.radius = 0.12
	lower_mesh.height = length * 0.62
	lower.mesh = lower_mesh
	lower.material_override = end_material
	lower.position = Vector3(0, -length * 0.66, -0.015)
	pivot.add_child(lower)
	return pivot

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	var direction := target.global_position - global_position
	direction.y = 0.0
	var distance := direction.length()
	if distance > 1.45:
		var move_direction := direction.normalized()
		velocity.x = move_direction.x * 1.75
		velocity.z = move_direction.z * 1.75
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z))
		walk_phase += delta * 7.0
		if is_instance_valid(left_leg):
			left_leg.rotation.x = sin(walk_phase) * 0.55
			right_leg.rotation.x = -sin(walk_phase) * 0.55
			left_arm.rotation.x = -sin(walk_phase) * 0.42 - 0.35
			right_arm.rotation.x = sin(walk_phase) * 0.42 - 0.35
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		attack_cooldown -= delta
		if attack_cooldown <= 0.0:
			target.take_damage(9)
			attack_cooldown = 0.9
	move_and_slide()

func take_damage(amount: int) -> void:
	if hp <= 0:
		return
	hp -= amount
	if hp <= 0:
		eliminated.emit()
		queue_free()
