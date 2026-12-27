extends CharacterBody3D
signal eliminated
var hp := 100
var target: Node3D
var attack_cooldown := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	collision.shape = capsule
	add_child(collision)
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.38
	mesh.height = 1.8
	body.mesh = mesh
	body.position.y = 0.9
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.38, 0.12, 0.1)
	material.roughness = 0.82
	body.material_override = material
	add_child(body)
func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	var direction := target.global_position - global_position
	direction.y = 0.0
	if direction.length() > 1.4:
		var move_direction := direction.normalized()
		velocity.x = move_direction.x * 1.8
		velocity.z = move_direction.z * 1.8
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z))
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		attack_cooldown -= delta
		if attack_cooldown <= 0.0:
			target.take_damage(9)
			attack_cooldown = 0.9
	move_and_slide()
func take_damage(amount: int) -> void:
	hp -= amount
	if hp <= 0:
		eliminated.emit()
		queue_free()
