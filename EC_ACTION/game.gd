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
func _ready() -> void:
	_world()
	player = CharacterBody3D.new()
	player.set_script(PLAYER)
	player.position = Vector3(0, 1, 9)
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
func _world() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.025, 0.045, 0.075)
	sky_material.sky_horizon_color = Color(0.24, 0.29, 0.32)
	sky_material.ground_bottom_color = Color(0.035, 0.04, 0.045)
	sky_material.ground_horizon_color = Color(0.18, 0.2, 0.21)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.28, 0.32, 0.35)
	environment.fog_density = 0.012
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var floor := StaticBody3D.new()
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(56, 56)
	floor_mesh.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.12, 0.14, 0.145)
	ground_material.roughness = 1.0
	floor_mesh.material_override = ground_material
	floor.add_child(floor_mesh)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(56, 0.25, 56)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.13
	floor.add_child(floor_collision)
	add_child(floor)
	for position in [Vector3(5, 0, -5), Vector3(-6, 0, -7), Vector3(7, 0, 6), Vector3(-7, 0, 5), Vector3(0, 0, -12), Vector3(12, 0, 0), Vector3(-12, 0, 0)]:
		_cover(position)
	for position in [Vector3(-9, 5, -10), Vector3(10, 5, 9)]:
		var lamp := OmniLight3D.new()
		lamp.position = position
		lamp.light_color = Color(0.28, 0.62, 0.82)
		lamp.light_energy = 1.8
		lamp.omni_range = 11
		add_child(lamp)
func _cover(position: Vector3) -> void:
	var obstacle := StaticBody3D.new()
	obstacle.position = position + Vector3(0, 1, 0)
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3.2, 2, 2.2)
	mesh_instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.19, 0.22, 0.23)
	material.metallic = 0.28
	material.roughness = 0.82
	mesh_instance.material_override = material
	obstacle.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	collision.shape = shape
	obstacle.add_child(collision)
	add_child(obstacle)
func _ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	labels.wave = _label(root, "OLEADA 00", Vector2(22, 18), 23)
	labels.score = _label(root, "PUNTOS 0000", Vector2(22, 50), 17)
	labels.health = _label(root, "SALUD 100", Vector2(22, 78), 17)
	labels.ammo = _label(root, "30 / 120", Vector2(-170, -55), 22)
	labels.ammo.anchor_left = 1
	labels.ammo.anchor_right = 1
	labels.ammo.anchor_top = 1
	labels.ammo.anchor_bottom = 1
	banner = _label(root, "EC ACTION", Vector2(0, 18), 18)
	banner.anchor_left = 0.5
	banner.anchor_right = 0.5
	banner.position.x = -72
	var crosshair := _label(root, "+", Vector2.ZERO, 34)
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-8, -22)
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
	panel.position = Vector2(-215, -180)
	panel.custom_minimum_size = Vector2(430, 360)
	hud.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	panel.add_child(column)
	var title := Label.new()
	title.text = "EC ACTION"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "FPS  •  SUPERVIVENCIA POR OLEADAS"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)
	var offline := Button.new()
	offline.text = "JUGAR — MODO SIN INTERNET"
	offline.custom_minimum_size.y = 46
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
	address.placeholder_text = "IP local del anfitrión (ej. 192.168.1.20)"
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
	note.text = "LAN: hasta 4 jugadores en la misma red Wi-Fi.\nInternet público y oleadas cooperativas sincronizadas: fase pendiente."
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
