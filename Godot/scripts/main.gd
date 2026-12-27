extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")

var player: ECPlayer
var wave := 0
var enemies_remaining := 0
var spawn_timer := 0.0
var game_over := false
var hud: CanvasLayer
var status_label: Label
var health_label: Label
var ammo_label: Label
var wave_label: Label
var enemy_container: Node3D

func _ready() -> void:
    _build_world()
    _build_hud()
    _spawn_player()
    _start_next_wave()

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.13, 0.2, 0.28)
    sky_mat.sky_horizon_color = Color(0.65, 0.55, 0.43)
    sky_mat.ground_bottom_color = Color(0.09, 0.1, 0.1)
    sky_mat.ground_horizon_color = Color(0.36, 0.32, 0.27)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.48, 0.52, 0.57)
    env.ambient_light_energy = 0.55
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = env
    add_child(world_env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-42, -28, 0)
    sun.light_energy = 1.05
    sun.shadow_enabled = true
    add_child(sun)
    var imported_environment := load("res://assets/ec_action_art/EC_ACTION_Coastal_Ruins_Environment.fbx") as PackedScene
    if imported_environment != null:
        var environment_instance := imported_environment.instantiate()
        environment_instance.name = "EC_ACTION_Coastal_Ruins_Environment"
        add_child(environment_instance)
        _add_environment_collisions(environment_instance)
    else:
        _build_greybox_environment()
    enemy_container = Node3D.new()
    enemy_container.name = "EnemyPool"
    add_child(enemy_container)

func _add_environment_collisions(root: Node) -> void:
    if root is MeshInstance3D and root.mesh != null:
        root.create_trimesh_collision()
    for child in root.get_children():
        _add_environment_collisions(child)

func _build_greybox_environment() -> void:
    _add_box("Coastal asphalt", Vector3(0, -0.25, 0), Vector3(62, 0.5, 62), Color.WHITE, _pbr_material("PBR_Cracked_Asphalt", Color(0.78, 0.8, 0.82), Vector3(12, 12, 12)))
    _add_box("Sea wall", Vector3(0, 1.2, -27), Vector3(62, 2.4, 1.2), Color.WHITE, _pbr_material("PBR_Weathered_Concrete", Color(0.82, 0.8, 0.75), Vector3(4, 2, 2)))
    _add_box("Warehouse A", Vector3(-17, 4, -12), Vector3(12, 8, 10), Color.WHITE, _pbr_material("PBR_Weathered_Concrete", Color(0.76, 0.73, 0.67), Vector3(3, 3, 3)))
    _add_box("Warehouse B", Vector3(18, 3.2, -17), Vector3(10, 6.4, 12), Color.WHITE, _pbr_material("PBR_Weathered_Concrete", Color(0.68, 0.72, 0.73), Vector3(3, 3, 3)))
    _add_box("Ruined block", Vector3(-21, 2.8, 15), Vector3(9, 5.6, 9), Color.WHITE, _pbr_material("PBR_Weathered_Concrete", Color(0.82, 0.76, 0.65), Vector3(3, 3, 3)))
    _add_box("Container rust", Vector3(13, 1.3, 5), Vector3(9, 2.6, 3), Color.WHITE, _pbr_material("PBR_Rusted_Metal", Color(0.9, 0.82, 0.76), Vector3(4, 2, 2)))
    _add_box("Container olive", Vector3(-8, 1.3, -4), Vector3(8, 2.6, 3), Color.WHITE, _pbr_material("PBR_Faded_Military_Paint", Color(0.82, 0.88, 0.78), Vector3(4, 2, 2)))
    _add_box("Concrete barrier 1", Vector3(4, 0.65, -9), Vector3(5, 1.3, 0.8), Color.WHITE, _pbr_material("PBR_Weathered_Concrete", Color(0.85, 0.82, 0.75), Vector3(2, 2, 2)))
    _add_box("Concrete barrier 2", Vector3(-4, 0.65, 10), Vector3(5, 1.3, 0.8), Color.WHITE, _pbr_material("PBR_Weathered_Concrete", Color(0.85, 0.82, 0.75), Vector3(2, 2, 2)))

func _pbr_material(prefix: String, tint: Color = Color.WHITE, tiling: Vector3 = Vector3(4, 4, 4)) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.albedo_texture = load("res://assets/ec_action_art/%s_BaseColor.png" % prefix) as Texture2D
    material.normal_enabled = true
    material.normal_texture = load("res://assets/ec_action_art/%s_Normal.png" % prefix) as Texture2D
    material.roughness = 0.92
    material.roughness_texture = load("res://assets/ec_action_art/%s_Roughness.png" % prefix) as Texture2D
    material.uv1_scale = tiling
    return material

func _add_box(label: String, position: Vector3, size: Vector3, color: Color, surface: StandardMaterial3D = null) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.position = position
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    if surface != null:
        mesh_instance.material_override = surface
    else:
        var material := StandardMaterial3D.new()
        material.albedo_color = color
        material.roughness = 0.94
        mesh_instance.material_override = material
    body.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _spawn_player() -> void:
    player = PLAYER_SCRIPT.new()
    player.name = "Player"
    player.position = Vector3(0, 0.2, 20)
    add_child(player)
    player.health_changed.connect(_on_health_changed)
    player.ammo_changed.connect(_on_ammo_changed)
    player.player_died.connect(_on_player_died)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := ColorRect.new()
    panel.color = Color(0.015, 0.025, 0.035, 0.58)
    panel.position = Vector2(18, 16)
    panel.size = Vector2(290, 92)
    hud.add_child(panel)
    health_label = _make_label("SALUD 100", Vector2(34, 24), 20, Color(0.55, 0.91, 0.75))
    ammo_label = _make_label("30 / 120", Vector2(34, 54), 19, Color(0.96, 0.88, 0.65))
    wave_label = _make_label("OLEADA 1", Vector2(0, 20), 22, Color(0.92, 0.94, 0.97))
    wave_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
    wave_label.position.x = -80
    wave_label.size = Vector2(220, 32)
    status_label = _make_label("ELIMINA A LOS ENEMIGOS", Vector2(0, 58), 14, Color(0.8, 0.85, 0.88))
    status_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
    status_label.position.x = -130
    status_label.size = Vector2(320, 28)
    var crosshair := _make_label("+", Vector2.ZERO, 30, Color(0.9, 0.94, 0.95))
    crosshair.set_anchors_preset(Control.PRESET_CENTER)
    crosshair.position = Vector2(-7, -20)
    var controls := _make_label("WASD MOVER  •  RATÓN APUNTAR  •  CLIC DISPARAR  •  R RECARGAR  •  ESPACIO SALTAR  •  SHIFT CORRER  •  ESC MENÚ", Vector2(18, -32), 12, Color(0.76, 0.8, 0.82))
    controls.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    controls.size = Vector2(1240, 24)

func _make_label(value: String, pos: Vector2, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.position = pos
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(label)
    return label

func _start_next_wave() -> void:
    if game_over:
        return
    wave += 1
    var count := mini(3 + wave * 2, 18)
    enemies_remaining = count
    wave_label.text = "OLEADA %02d" % wave
    status_label.text = "%d HOSTILES DETECTADOS" % count
    for i in range(count):
        var enemy: ECEnemy = ENEMY_SCRIPT.new()
        enemy.name = "Hostile_%02d" % i
        var angle := TAU * float(i) / float(count)
        var radius := 19.0 + float(i % 3) * 2.0
        enemy.position = Vector3(cos(angle) * radius, 0.1, sin(angle) * radius)
        enemy.player = player
        enemy.defeated.connect(_on_enemy_defeated)
        enemy_container.add_child(enemy)

func _on_enemy_defeated(_enemy: Node) -> void:
    enemies_remaining -= 1
    status_label.text = "%d HOSTILES RESTANTES" % maxi(0, enemies_remaining)
    if enemies_remaining <= 0:
        status_label.text = "ZONA ASEGURADA — PREPÁRATE"
        spawn_timer = 4.0

func _process(delta: float) -> void:
    if game_over:
        return
    if spawn_timer > 0.0:
        spawn_timer -= delta
        if spawn_timer <= 0.0:
            _start_next_wave()

func _on_health_changed(value: int) -> void:
    health_label.text = "SALUD %03d" % value

func _on_ammo_changed(current: int, reserve: int) -> void:
    ammo_label.text = "%02d / %03d" % [current, reserve]

func _on_player_died() -> void:
    game_over = true
    status_label.text = "HAS CAÍDO — EC ACTION"
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
