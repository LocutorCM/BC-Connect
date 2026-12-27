extends CharacterBody3D
class_name ECEnemy
signal defeated(enemy: Node)
@export var max_health := 100
@export var move_speed := 2.15
@export var attack_range := 1.65
@export var attack_damage := 9
@export var attack_interval := 1.1
const SOLDIER_SCENE := "res://assets/external/EC_ACTION_Special_Forces_Soldier.glb"
var health := 100
var player: Node3D
var attack_timer := 0.0
var gravity := 18.0
var alive := true
var soldier_visual: Node3D
var soldier_animation: AnimationPlayer
var walk_phase := 0.0
var base_visual_position := Vector3.ZERO

func _ready() -> void:
    health = max_health
    _build_model()

func _build_model() -> void:
    var collider := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.34
    shape.height = 1.85
    collider.shape = shape
    collider.position.y = 0.93
    add_child(collider)
    var soldier_resource := load(SOLDIER_SCENE)
    if soldier_resource is PackedScene:
        soldier_visual = soldier_resource.instantiate() as Node3D
        soldier_visual.name = "CC0_Tactical_Soldier"
        soldier_visual.scale = Vector3.ONE
        soldier_visual.rotation.y = PI
        add_child(soldier_visual)
        soldier_animation = soldier_visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
        base_visual_position = soldier_visual.position
        _play_locomotion(false)
    else:
        push_error("No se encontró el modelo 3D del soldado: " + SOLDIER_SCENE)
        var missing := Label3D.new()
        missing.text = "SOLDIER ASSET MISSING"
        missing.position.y = 2.1
        add_child(missing)

func _physics_process(delta: float) -> void:
    if not alive or not is_instance_valid(player):
        return
    attack_timer = maxf(0.0, attack_timer - delta)
    var to_player := player.global_position - global_position
    to_player.y = 0.0
    var distance := to_player.length()
    var moving := distance > attack_range
    if moving:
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
    if soldier_animation != null:
        _play_locomotion(moving)
    elif soldier_visual != null:
        if moving:
            walk_phase += delta * 9.0
            soldier_visual.position.y = base_visual_position.y + absf(sin(walk_phase)) * 0.035
        else:
            soldier_visual.position.y = move_toward(soldier_visual.position.y, base_visual_position.y, delta * 0.08)

func _play_locomotion(moving: bool) -> void:
    if soldier_animation == null:
        return
    var wanted := ["run", "walk", "jog"] if moving else ["idle", "standing"]
    for fragment in wanted:
        for animation_name in soldier_animation.get_animation_list():
            if fragment in animation_name.to_lower():
                if soldier_animation.current_animation != animation_name:
                    soldier_animation.play(animation_name)
                return

func take_damage(amount: int) -> void:
    if not alive:
        return
    health -= amount
    if health <= 0:
        alive = false
        defeated.emit(self)
        queue_free()
