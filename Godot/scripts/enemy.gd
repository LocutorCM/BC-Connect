extends CharacterBody3D
class_name ECEnemy

signal defeated(enemy: Node)

@export var max_health := 100
@export var move_speed := 2.15
@export var attack_range := 1.65
@export var attack_damage := 9
@export var attack_interval := 1.1

var health := 100
var player: Node3D
var attack_timer := 0.0
var gravity := 18.0
var alive := true

func _ready() -> void:
    health = max_health
    _build_model()

func _build_model() -> void:
    var imported_soldier := load("res://assets/ec_action_art/EC_ACTION_Enemy_Soldier.fbx") as PackedScene
    if imported_soldier != null:
        var soldier_instance := imported_soldier.instantiate()
        soldier_instance.name = "Imported_Soldier_Model"
        add_child(soldier_instance)
        var animation_player := _find_animation_player(soldier_instance)
        if animation_player != null:
            var animations := animation_player.get_animation_list()
            var walk_animation := ""
            for animation_name in animations:
                if "walk" in animation_name.to_lower():
                    walk_animation = animation_name
                    break
            if walk_animation == "" and not animations.is_empty():
                walk_animation = animations[0]
            if walk_animation != "":
                animation_player.play(walk_animation)
        _add_collision()
        return
    var body_mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.38
    capsule.height = 1.65
    body_mesh.mesh = capsule
    body_mesh.position.y = 0.86
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.19, 0.24, 0.22)
    material.roughness = 0.92
    body_mesh.material_override = material
    add_child(body_mesh)
    var collider := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.38
    shape.height = 1.7
    collider.shape = shape
    collider.position.y = 0.85
    add_child(collider)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.44
    head.mesh = head_mesh
    head.position.y = 1.82
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.42, 0.34, 0.28)
    head.material_override = skin
    add_child(head)

func _find_animation_player(root: Node) -> AnimationPlayer:
    if root is AnimationPlayer:
        return root
    for child in root.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null

func _add_collision() -> void:
    var collider := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.38
    shape.height = 1.7
    collider.shape = shape
    collider.position.y = 0.85
    add_child(collider)

func _physics_process(delta: float) -> void:
    if not alive or not is_instance_valid(player):
        return
    attack_timer = maxf(0.0, attack_timer - delta)
    var to_player := player.global_position - global_position
    to_player.y = 0
    var distance := to_player.length()
    if distance > attack_range:
        var direction := to_player.normalized()
        velocity.x = direction.x * move_speed
        velocity.z = direction.z * move_speed
        look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)
    else:
        velocity.x = move_toward(velocity.x, 0.0, move_speed * 5.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, move_speed * 5.0 * delta)
        if attack_timer <= 0.0 and player.has_method("take_damage"):
            player.take_damage(attack_damage)
            attack_timer = attack_interval
    if not is_on_floor():
        velocity.y -= gravity * delta
    move_and_slide()

func take_damage(amount: int) -> void:
    if not alive:
        return
    health -= amount
    if health <= 0:
        alive = false
        defeated.emit(self)
        queue_free()
