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
var visual_root: Node3D

func _ready() -> void:
    health = max_health
    _build_model()

func _mat(color: Color, metallic := 0.0, roughness := 0.8) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metallic
    m.roughness = roughness
    return m

func _box(label: String, size: Vector3, pos: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    item.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    item.mesh = mesh
    item.position = pos
    item.material_override = material
    if parent == null:
        visual_root.add_child(item)
    else:
        parent.add_child(item)
    return item

func _sphere(label: String, radius: float, pos: Vector3, material: Material, scale := Vector3.ONE) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    item.name = label
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = 20
    mesh.rings = 12
    item.mesh = mesh
    item.position = pos
    item.scale = scale
    item.material_override = material
    visual_root.add_child(item)
    return item

func _limb(label: String, start: Vector3, finish: Vector3, radius: float, material: Material) -> void:
    var direction := finish - start
    var item := MeshInstance3D.new()
    item.name = label
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = direction.length() + radius * 2.0
    mesh.radial_segments = 12
    mesh.rings = 6
    item.mesh = mesh
    item.position = (start + finish) * 0.5
    item.quaternion = Quaternion(Vector3.UP, direction.normalized())
    item.material_override = material
    visual_root.add_child(item)

func _build_model() -> void:
    var collider := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.34
    shape.height = 1.85
    collider.shape = shape
    collider.position.y = 0.93
    add_child(collider)

    visual_root = Node3D.new()
    visual_root.name = "Detailed_Military_Enemy"
    add_child(visual_root)

    var uniform := _mat(Color(0.105, 0.145, 0.105), 0.02, 0.94)
    var armor := _mat(Color(0.075, 0.095, 0.075), 0.18, 0.72)
    var helmet_mat := _mat(Color(0.16, 0.19, 0.13), 0.12, 0.68)
    var skin := _mat(Color(0.36, 0.25, 0.19), 0.0, 0.88)
    var black := _mat(Color(0.025, 0.03, 0.028), 0.12, 0.82)
    var pouch_mat := _mat(Color(0.22, 0.20, 0.13), 0.04, 0.92)
    var lens := _mat(Color(0.035, 0.075, 0.07), 0.4, 0.22)

    # Torso, tactical plate carrier, shoulder pads and backpack.
    var torso := MeshInstance3D.new()
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.28
    torso_mesh.height = 0.92
    torso.mesh = torso_mesh
    torso.position = Vector3(0, 1.25, 0)
    torso.material_override = uniform
    visual_root.add_child(torso)
    _box("Plate_Carrier", Vector3(0.62, 0.62, 0.34), Vector3(0, 1.35, -0.035), armor)
    _box("Chest_Armor_Plate", Vector3(0.43, 0.32, 0.055), Vector3(0, 1.48, -0.22), helmet_mat)
    _box("Backpack", Vector3(0.42, 0.58, 0.22), Vector3(0, 1.36, 0.25), uniform)
    for side in [-1.0, 1.0]:
        _box("Shoulder_Armor", Vector3(0.27, 0.20, 0.34), Vector3(side * 0.39, 1.62, 0), helmet_mat)
        _limb("Upper_Arm", Vector3(side * 0.40, 1.58, 0), Vector3(side * 0.48, 1.18, -0.02), 0.115, uniform)
        _limb("Forearm", Vector3(side * 0.48, 1.18, -0.02), Vector3(side * 0.38, 0.91, -0.16), 0.095, uniform)
        _sphere("Tactical_Glove", 0.105, Vector3(side * 0.38, 0.88, -0.18), black, Vector3(0.9, 1.0, 1.15))
        _limb("Combat_Trousers_Thigh", Vector3(side * 0.16, 0.92, 0), Vector3(side * 0.18, 0.49, 0.015), 0.14, uniform)
        _limb("Combat_Trousers_Lower_Leg", Vector3(side * 0.18, 0.49, 0.015), Vector3(side * 0.18, 0.13, -0.035), 0.105, uniform)
        _box("Combat_Boot", Vector3(0.24, 0.16, 0.39), Vector3(side * 0.18, 0.09, -0.10), black)
        _box("Knee_Pad", Vector3(0.22, 0.18, 0.08), Vector3(side * 0.18, 0.52, -0.12), armor)
        _box("Magazine_Pouch", Vector3(0.13, 0.19, 0.11), Vector3(side * 0.20, 1.20, -0.235), pouch_mat)

    # Neck, face, helmet, eye protection and headset.
    _sphere("Neck", 0.105, Vector3(0, 1.79, 0), skin, Vector3(1.0, 1.15, 1.0))
    _sphere("Human_Head", 0.205, Vector3(0, 1.99, -0.015), skin, Vector3(0.90, 1.12, 0.88))
    _sphere("Military_Helmet", 0.235, Vector3(0, 2.12, 0.015), helmet_mat, Vector3(1.12, 0.72, 1.08))
    _box("Helmet_Visor", Vector3(0.36, 0.045, 0.20), Vector3(0, 2.08, -0.17), black)
    _box("Eye_Protection", Vector3(0.29, 0.075, 0.035), Vector3(0, 2.00, -0.195), lens)
    _box("Face_Cover", Vector3(0.26, 0.14, 0.06), Vector3(0, 1.88, -0.18), uniform)
    _sphere("Radio", 0.075, Vector3(-0.31, 1.57, 0.04), black, Vector3(0.8, 1.4, 0.8))
    _box("Chest_Radio", Vector3(0.12, 0.18, 0.06), Vector3(-0.19, 1.56, -0.23), black)

    # Distinct chest rig straps and buckles.
    _box("Vertical_Webbing_Left", Vector3(0.055, 0.55, 0.025), Vector3(-0.19, 1.37, -0.255), pouch_mat)
    _box("Vertical_Webbing_Right", Vector3(0.055, 0.55, 0.025), Vector3(0.19, 1.37, -0.255), pouch_mat)
    _box("Belt", Vector3(0.54, 0.10, 0.31), Vector3(0, 1.00, 0), black)
    _box("Belt_Buckle", Vector3(0.10, 0.08, 0.035), Vector3(0, 1.00, -0.17), pouch_mat)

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
