extends Node3D

const PLAYER = preload("res://player.gd")
const ENEMY = preload("res://enemy.gd")
const JOYSTICK = preload("res://joystick.gd")
const LAN = preload("res://lan.gd")

var player: CharacterBody3D
var lan: Node
var wave := 0
var alive := 0
var score := 0
var finished := false
var hud: CanvasLayer
var labels := {}
var banner: Label
var materials := {}

func _ready() -> void:
	_world()
	player = CharacterBody3D.new()
	player.set_script(PLAYER)
	player.position = Vector3(0, 1, 10)
	add_child(player)
	player.health_changed.connect(func(value): labels.health.text = "SALUD %03d" % value)
	player.ammo_changed.connect(func(current, reserve): labels.ammo.text = "%02d / %03d" % [current, reserve])
	player.died.connect(_dead)
	lan = LAN.new()
	add_child(lan)
	lan.set_local_player(player)
	lan.status_changed.connect(func(message): banner.text = message)
	_ui()
	_menu()

func _surface_texture(seed_value: int, base: Color, contrast: float) -> Texture2D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.055
	noise.fractal_octaves = 3
	for y in range(128):
		for x in range(128):
			var n := noise.get_noise_2d(float(x), float(y))
			var grain := sin(float(x) * 1.73 + float(y) * 0.41) * 0.025
			var value := clampf(1.0 + n * contrast + grain, 0.55, 1.35)
			var pixel := Color(
				clampf(base.r * value, 0.0, 1.0),
				clampf(base.g * value, 0.0, 1.0),
				clampf(base.b * value, 0.0, 1.0),
				1.0
			)
			img.set_pixel(x, y, pixel)
	return ImageTexture.create_from_image(img)

func _textured_material(key: String, color: Color, seed_value: int, contrast: float, roughness := 0.9, metallic := 0.0) -> StandardMaterial3D:
	var m := _material(key, color, roughness, metallic)
	m.albedo_texture = _surface_texture(seed_value, color, contrast)
	m.uv1_scale = Vector3(2.5, 2.5, 1.0)
	return m

func _material(key: String, color: Color, roughness := 0.9, metallic := 0.0) -> StandardMaterial3D:
	if materials.has(key):
		return materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	materials[key] = m
	return m

func _mesh_box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, collision := false) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = pos
	parent.add_child(mesh_instance)
	if collision:
		var body := StaticBody3D.new()
		body.position = pos
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
		parent.add_child(body)
	return mesh_instance

func _world() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.012, 0.025, 0.052)
	sky_material.sky_horizon_color = Color(0.30, 0.32, 0.31)
	sky_material.ground_bottom_color = Color(0.035, 0.039, 0.041)
	sky_material.ground_horizon_color = Color(0.20, 0.19, 0.17)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.34, 0.34, 0.32)
	environment.fog_density = 0.009
	environment.glow_enabled = true
	environment.glow_intensity = 0.32
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -28, 0)
	sun.light_color = Color(1.0, 0.79, 0.62)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 48.0
	add_child(sun)

	var ground := StaticBody3D.new()
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100, 100)
	ground_mesh.mesh = plane
	ground_mesh.material_override = _textured_material("asphalt", Color(0.105, 0.115, 0.12), 31, 0.38, 1.0)
	ground.add_child(ground_mesh)
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(100, 0.3, 100)
	ground_shape.shape = ground_box
	ground_shape.position.y = -0.16
	ground.add_child(ground_shape)
	add_child(ground)

	_build_city_block()
	_build_street_props()
	_build_rubble()
	_build_lighting()
	_build_distant_skyline()

func _build_city_block() -> void:
	var concrete := _textured_material("concrete", Color(0.25, 0.265, 0.26), 72, 0.30)
	var dark_concrete := _textured_material("dark_concrete", Color(0.105, 0.12, 0.125), 73, 0.42)
	var glass := _material("glass", Color(0.055, 0.12, 0.16), 0.22, 0.55)
	var window_lit := _material("window_lit", Color(0.62, 0.38, 0.20), 0.3, 0.15)
	var trim := _textured_material("building_trim", Color(0.16, 0.17, 0.16), 74, 0.24)
	var damaged := _textured_material("damaged_plaster", Color(0.34, 0.31, 0.26), 75, 0.52)
	var building_data := [
		[Vector3(-25, 7, -25), Vector3(18, 14, 13)],
		[Vector3(25, 9, -28), Vector3(17, 18, 15)],
		[Vector3(-29, 6, 5), Vector3(13, 12, 18)],
		[Vector3(29, 8, 9), Vector3(15, 16, 17)],
		[Vector3(-22, 5, 28), Vector3(18, 10, 12)],
		[Vector3(24, 6, 29), Vector3(19, 12, 12)]
	]
	for entry in building_data:
		var center: Vector3 = entry[0]
		var size: Vector3 = entry[1]
		_mesh_box(self, center, size, concrete)
		var floors := int(size.y / 2.7)
		var columns := int(size.x / 3.0)
		for floor_index in range(floors):
			for col in range(columns):
				var wx := center.x - size.x * 0.5 + 1.6 + float(col) * 3.0
				var wy := center.y - size.y * 0.5 + 1.8 + float(floor_index) * 2.7
				var front_z := center.z - size.z * 0.5 - 0.035
				var window_material: Material = window_lit if (col + floor_index) % 5 == 0 else glass
				_mesh_box(self, Vector3(wx, wy, front_z), Vector3(1.55, 1.45, 0.08), window_material)
		_mesh_box(self, center + Vector3(0, size.y * 0.5 + 0.15, 0), Vector3(size.x * 1.04, 0.3, size.z * 1.04), dark_concrete)
		_mesh_box(self, center + Vector3(0, -size.y * 0.5 + 0.22, -size.z * 0.5 - 0.06), Vector3(size.x * 0.96, 0.24, 0.12), trim)
		_mesh_box(self, center + Vector3(-size.x * 0.32, size.y * 0.12, -size.z * 0.5 - 0.07), Vector3(size.x * 0.22, size.y * 0.18, 0.10), damaged)
	# Ruined facade and exposed concrete at street level.
	_mesh_box(self, Vector3(-19, 2.1, -17.8), Vector3(7, 4.2, 0.7), dark_concrete)
	_mesh_box(self, Vector3(18, 1.4, -20.1), Vector3(5, 2.8, 0.6), dark_concrete)
	_mesh_box(self, Vector3(0, 0.08, -31), Vector3(100, 0.16, 1.0), dark_concrete)

func _build_street_props() -> void:
	var yellow := _material("roadpaint", Color(0.72, 0.48, 0.12), 0.95)
	var steel := _textured_material("steel", Color(0.12, 0.16, 0.18), 81, 0.22, 0.42, 0.72)
	var barrier := _material("barrier", Color(0.31, 0.22, 0.15))
	var road_light := _material("roadlight", Color(0.22, 0.72, 0.92), 0.28, 0.3)
	for x in [-1.5, 1.5]:
		_mesh_box(self, Vector3(x, 0.012, 0), Vector3(0.10, 0.025, 48), yellow)
	for z in [-20, -10, 0, 10, 20]:
		_mesh_box(self, Vector3(0, 0.018, z), Vector3(0.12, 0.025, 2.2), yellow)
	for p in [Vector3(-7, 0, -3), Vector3(8, 0, -13), Vector3(-10, 0, 13), Vector3(11, 0, 8)]:
		var barrier_body := StaticBody3D.new()
		barrier_body.position = p + Vector3(0, 0.75, 0)
		_mesh_box(barrier_body, Vector3.ZERO, Vector3(3.8, 1.5, 0.65), barrier, true)
		_mesh_box(barrier_body, Vector3(0, 0.18, -0.34), Vector3(3.2, 0.22, 0.04), yellow)
		add_child(barrier_body)
	for p in [Vector3(-13, 0, -7), Vector3(14, 0, -4), Vector3(-14, 0, 17), Vector3(15, 0, 19)]:
		_mesh_box(self, p + Vector3(0, 0.8, 0), Vector3(1.5, 1.6, 1.5), steel, true)
		_mesh_box(self, p + Vector3(0, 1.62, 0), Vector3(1.55, 0.08, 1.55), road_light)

func _build_rubble() -> void:
	var rubble_material := _textured_material("rubble", Color(0.22, 0.22, 0.20), 92, 0.48)
	var brick_material := _textured_material("brick", Color(0.28, 0.16, 0.12), 93, 0.35)
	var rng := RandomNumberGenerator.new()
	rng.seed = 74291
	for i in range(68):
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * rng.randf_range(7.0, 25.0), rng.randf_range(0.12, 0.42), rng.randf_range(-28.0, 30.0))
		var size := Vector3(rng.randf_range(0.35, 1.4), rng.randf_range(0.2, 0.75), rng.randf_range(0.35, 1.3))
		var piece := _mesh_box(self, p, size, brick_material if i % 3 == 0 else rubble_material)
		piece.rotation_degrees = Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 180), rng.randf_range(-15, 15))
	for p in [Vector3(-5, 0.55, -17), Vector3(6, 0.45, 18), Vector3(-17, 0.5, 3)]:
		var wreck := _mesh_box(self, p, Vector3(3.6, 1.0, 1.8), _material("wreck", Color(0.075, 0.09, 0.095), 0.55, 0.65))
		wreck.rotation_degrees.y = 24

func _build_distant_skyline() -> void:
	var silhouette := _material("distant_silhouette", Color(0.075, 0.09, 0.105))
	var rng := RandomNumberGenerator.new()
	rng.seed = 408
	for side in [-1.0, 1.0]:
		for i in range(8):
			var height := rng.randf_range(12.0, 25.0)
			var width := rng.randf_range(7.0, 13.0)
			var depth := rng.randf_range(7.0, 12.0)
			var x: float = float(side) * rng.randf_range(35.0, 57.0)
			var z := -36.0 - float(i) * 8.0
			_mesh_box(self, Vector3(x, height * 0.5, z), Vector3(width, height, depth), silhouette)

func _build_lighting() -> void:
	for p in [Vector3(-12, 4, -12), Vector3(12, 4, 13), Vector3(-24, 5, 10)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.light_color = Color(0.20, 0.58, 0.82)
		lamp.light_energy = 1.1
		lamp.omni_range = 10
		add_child(lamp)
	for p in [Vector3(-8, 3, -18), Vector3(9, 3, 20)]:
		var fire := OmniLight3D.new()
		fire.position = p
		fire.light_color = Color(1.0, 0.30, 0.08)
		fire.light_energy = 1.7
		fire.omni_range = 8
		add_child(fire)

func _ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	labels.wave = _label(root, "OLEADA 00", Vector2(24, 18), 23)
	labels.score = _label(root, "PUNTOS 0000", Vector2(24, 50), 17)
	labels.health = _label(root, "SALUD 100", Vector2(24, 78), 17)
	labels.ammo = _label(root, "30 / 120", Vector2(-170, -55), 22)
	labels.ammo.anchor_left = 1
	labels.ammo.anchor_right = 1
	labels.ammo.anchor_top = 1
	labels.ammo.anchor_bottom = 1
	banner = _label(root, "EC ACTION", Vector2(0, 18), 18)
	banner.anchor_left = 0.5
	banner.anchor_right = 0.5
	banner.position.x = -72
	var crosshair := _label(root, "⊕", Vector2.ZERO, 30)
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-11, -21)
	var stick := Control.new()
	stick.set_script(JOYSTICK)
	stick.anchor_top = 1
	stick.anchor_bottom = 1
	stick.position = Vector2(25, -182)
	root.add_child(stick)
	stick.changed.connect(player.set_move)
	_hold(root, "DISPARAR", Vector2(-158, -108), Vector2(138, 76), player.set_firing)
	_button(root, "RECARGAR", Vector2(-300, -84), Vector2(120, 54), player.reload_weapon)
	_button(root, "SALTAR", Vector2(-164, -198), Vector2(105, 54), player.jump)

func _label(parent: Control, value: String, position: Vector2, size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.position = position
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.88, 0.95, 1))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(label)
	return label

func _button(parent: Control, value: String, position: Vector2, button_size: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = button_size
	button.anchor_left = 1
	button.anchor_right = 1
	button.anchor_top = 1
	button.anchor_bottom = 1
	button.position = position
	parent.add_child(button)
	button.pressed.connect(callback)
	return button

func _hold(parent: Control, value: String, position: Vector2, button_size: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = button_size
	button.anchor_left = 1
	button.anchor_right = 1
	button.anchor_top = 1
	button.anchor_bottom = 1
	button.position = position
	parent.add_child(button)
	button.button_down.connect(func(): callback.call(true))
	button.button_up.connect(func(): callback.call(false))

func _menu() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-225, -190)
	panel.custom_minimum_size = Vector2(450, 380)
	hud.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var title := Label.new()
	title.text = "EC ACTION"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "TACTICAL SURVIVAL  •  FPS"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)
	var offline := Button.new()
	offline.text = "JUGAR — MODO SIN INTERNET"
	offline.custom_minimum_size.y = 48
	column.add_child(offline)
	offline.pressed.connect(func():
		panel.queue_free()
		_wave()
	)
	var host := Button.new()
	host.text = "CREAR PARTIDA COOPERATIVA LAN"
	column.add_child(host)
	host.pressed.connect(func():
		if lan.host_game() == OK:
			panel.queue_free()
	)
	var address := LineEdit.new()
	address.placeholder_text = "IP local del anfitrión"
	address.text = "192.168.1.20"
	column.add_child(address)
	var join := Button.new()
	join.text = "UNIRSE A PARTIDA LAN"
	column.add_child(join)
	join.pressed.connect(func():
		if lan.join_game(address.text) == OK:
			panel.queue_free()
	)
	var note := Label.new()
	note.text = "LAN: hasta 4 jugadores en la misma Wi-Fi.\nInternet público y combate cooperativo sincronizado: pendiente."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)

func _wave() -> void:
	if finished:
		return
	wave += 1
	alive = 4 + wave * 2
	labels.wave.text = "OLEADA %02d" % wave
	banner.text = "¡SOBREVIVE!"
	for index in range(alive):
		var enemy := CharacterBody3D.new()
		enemy.set_script(ENEMY)
		var angle := TAU * float(index) / float(alive)
		enemy.position = Vector3(cos(angle) * 17, 1, sin(angle) * 17)
		enemy.target = player
		enemy.eliminated.connect(_killed)
		add_child(enemy)

func _killed() -> void:
	alive -= 1
	score += 100
	labels.score.text = "PUNTOS %04d" % score
	if alive <= 0 and not finished:
		banner.text = "OLEADA COMPLETADA"
		await get_tree().create_timer(2.0).timeout
		_wave()

func _dead() -> void:
	finished = true
	banner.text = "FIN DE PARTIDA  •  %d PUNTOS" % score
	var retry := Button.new()
	retry.text = "REINTENTAR"
	retry.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	retry.position = Vector2(-80, 115)
	hud.add_child(retry)
	retry.pressed.connect(func(): get_tree().reload_current_scene())
