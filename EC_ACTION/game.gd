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
var control_scale := 1.0
var control_alpha := 0.88
var controls_config := ConfigFile.new()
var controls_file := "user://ec_action_controls.cfg"
var editable_controls := false
var dragging_hud_control: Control
var drag_finger := -1
var hud_buttons: Array[Control] = []

func _input(event: InputEvent) -> void:
	if not editable_controls:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for control in hud_buttons:
				if control.get_global_rect().has_point(event.position):
					dragging_hud_control = control
					drag_finger = event.index
					break
		elif event.index == drag_finger:
			dragging_hud_control = null
			drag_finger = -1
	elif event is InputEventScreenDrag and event.index == drag_finger and is_instance_valid(dragging_hud_control):
		dragging_hud_control.position += event.relative
		controls_config.set_value("positions", dragging_hud_control.name, dragging_hud_control.position)
		controls_config.save(controls_file)

func _ready() -> void:
	controls_config.load(controls_file)
	control_scale = float(controls_config.get_value("hud", "scale", 1.0))
	control_alpha = float(controls_config.get_value("hud", "alpha", 0.88))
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
	sky_material.sky_top_color = Color(0.20, 0.34, 0.46)
	sky_material.sky_horizon_color = Color(0.62, 0.69, 0.72)
	sky_material.ground_bottom_color = Color(0.12, 0.15, 0.16)
	sky_material.ground_horizon_color = Color(0.39, 0.42, 0.41)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.9
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.56, 0.63, 0.66)
	environment.fog_density = 0.0038
	environment.glow_enabled = true
	environment.glow_intensity = 0.18
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_color = Color(1.0, 0.91, 0.78)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

	_build_port_world()

func _make_surface_texture(seed_value: int, base: Color, contrast: float, scale: float, detail := 0.0) -> Texture2D:
	var image := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.035 * scale
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.58
	var fine := FastNoiseLite.new()
	fine.seed = seed_value + 917
	fine.frequency = 0.19 * scale
	for y in range(512):
		for x in range(512):
			var broad := noise.get_noise_2d(float(x), float(y))
			var grain := fine.get_noise_2d(float(x), float(y))
			var micro := sin(float(x) * 1.71 + sin(float(y) * 0.13) * 2.0) * 0.018
			var value := clampf(1.0 + broad * contrast + grain * detail + micro, 0.48, 1.42)
			var color := Color(
				clampf(base.r * value, 0.0, 1.0),
				clampf(base.g * value, 0.0, 1.0),
				clampf(base.b * value, 0.0, 1.0),
				1.0
			)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func _port_material(key: String, base: Color, seed_value: int, contrast: float, roughness := 0.88, metallic := 0.0, detail := 0.12) -> StandardMaterial3D:
	if materials.has(key):
		return materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.albedo_texture = _make_surface_texture(seed_value, base, contrast, 1.0, detail)
	material.roughness = roughness
	material.metallic = metallic
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.uv1_triplanar = true
	material.uv1_triplanar_sharpness = 8.0
	materials[key] = material
	return material

func _port_box(parent: Node3D, position: Vector3, size: Vector3, material: Material, collision := false, rotation_y := 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	instance.rotation.y = rotation_y
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(instance)
	if collision:
		var body := StaticBody3D.new()
		body.position = position
		body.rotation.y = rotation_y
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
		parent.add_child(body)
	return instance

func _build_port_world() -> void:
	var asphalt := _port_material("port_asphalt", Color(0.105, 0.12, 0.135), 301, 0.62, 0.97, 0.0, 0.25)
	var concrete := _port_material("port_concrete", Color(0.43, 0.46, 0.47), 302, 0.38, 0.94, 0.0, 0.20)
	var damaged := _port_material("port_damaged", Color(0.34, 0.35, 0.34), 303, 0.62, 0.98, 0.0, 0.26)
	var rust := _port_material("port_rust", Color(0.27, 0.17, 0.105), 304, 0.72, 0.83, 0.28, 0.24)
	var steel := _port_material("port_steel", Color(0.12, 0.17, 0.20), 305, 0.32, 0.48, 0.72, 0.12)
	var sand := _port_material("port_sand", Color(0.48, 0.42, 0.31), 306, 0.48, 1.0, 0.0, 0.18)
	var dark_glass := _material("port_dark_glass", Color(0.045, 0.095, 0.12), 0.19, 0.52)
	var yellow := _material("port_safety_yellow", Color(0.86, 0.56, 0.10), 0.78, 0.05)

	# Gran explanada de hormigón, carretera desgastada y muelle.
	var ground := StaticBody3D.new()
	var ground_mesh := MeshInstance3D.new()
	var ground_plane := PlaneMesh.new()
	ground_plane.size = Vector2(150, 245)
	ground_mesh.mesh = ground_plane
	ground_mesh.material_override = concrete
	ground_mesh.rotation.x = -PI / 2.0
	ground_mesh.position = Vector3(0, -0.03, -35)
	ground.add_child(ground_mesh)
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(150, 0.3, 245)
	ground_shape.shape = ground_box
	ground_shape.position = Vector3(0, -0.18, -35)
	ground.add_child(ground_shape)
	add_child(ground)
	var road := MeshInstance3D.new()
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(17, 235)
	road.mesh = road_mesh
	road.material_override = asphalt
	road.rotation.x = -PI / 2.0
	road.position = Vector3(0, 0.015, -35)
	add_child(road)
	for x in [-1.5, 1.5]:
		_port_box(self, Vector3(x, 0.025, -35), Vector3(0.12, 0.025, 235), yellow)
	for z in range(-145, 60, 12):
		_port_box(self, Vector3(0, 0.026, float(z)), Vector3(0.12, 0.025, 3.8), yellow)

	# Agua del puerto: superficie amplia, azul petróleo y ligeramente reflectante.
	var water := MeshInstance3D.new()
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(150, 100)
	water.mesh = water_mesh
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.055, 0.19, 0.24, 0.92)
	water_material.metallic = 0.28
	water_material.roughness = 0.20
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	water.material_override = water_material
	water.rotation.x = -PI / 2.0
	water.position = Vector3(0, -0.32, -122)
	add_child(water)

	# Almacenes dañados, fachadas con huecos y estructuras de hormigón.
	var building_positions := [
		Vector3(-28, 11, 27), Vector3(29, 13, 22), Vector3(-31, 17, -12),
		Vector3(31, 15, -24), Vector3(-27, 12, -54), Vector3(29, 18, -62),
		Vector3(-37, 10, -91), Vector3(38, 12, -88)
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 712904
	for i in range(building_positions.size()):
		var center: Vector3 = building_positions[i]
		var height := rng.randf_range(13.0, 27.0)
		var width := rng.randf_range(13.0, 19.0)
		var depth := rng.randf_range(12.0, 17.0)
		var building_center := Vector3(center.x, height * 0.5, center.z)
		_port_box(self, building_center, Vector3(width, height, depth), damaged, true, rng.randf_range(-0.045, 0.045))
		for floor_index in range(int(height / 3.0)):
			for column in range(int(width / 3.2)):
				var wx := center.x - width * 0.5 + 1.8 + float(column) * 3.2
				var wy := 2.0 + float(floor_index) * 3.0
				if rng.randf() > 0.26:
					_port_box(self, Vector3(wx, wy, center.z - depth * 0.5 - 0.06), Vector3(1.8, 1.65, 0.09), dark_glass if rng.randf() > 0.38 else steel)
				else:
					_port_box(self, Vector3(wx, wy, center.z - depth * 0.5 - 0.10), Vector3(2.0, 1.9, 0.12), rust)
		_port_box(self, building_center + Vector3(0, height * 0.5 + 0.18, 0), Vector3(width * 1.05, 0.36, depth * 1.05), concrete)

	# Contenedores marítimos con nervaduras, pintura envejecida y marcas de carga.
	var container_colors := [
		Color(0.055, 0.24, 0.31), Color(0.43, 0.12, 0.065),
		Color(0.24, 0.31, 0.12), Color(0.48, 0.29, 0.09),
		Color(0.13, 0.19, 0.27), Color(0.34, 0.075, 0.065)
	]
	var container_materials: Array[StandardMaterial3D] = []
	for material_index in range(container_colors.size()):
		container_materials.append(_port_material("container_shared_%d" % material_index, container_colors[material_index], 410 + material_index, 0.35, 0.68, 0.42, 0.12))
	for i in range(34):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(13.0, 23.0)
		var z := 38.0 - float(i) * 5.1 + rng.randf_range(-1.8, 1.8)
		var level := 1.0 if rng.randf() > 0.78 else 0.0
		var container_material: StandardMaterial3D = container_materials[i % container_materials.size()]
		var center := Vector3(x, 1.35 + level * 2.72, z)
		var yaw := rng.randf_range(-0.10, 0.10)
		_port_box(self, center, Vector3(6.1, 2.65, 2.55), container_material, true, yaw)
		for rib in range(11):
			var rx := -2.78 + float(rib) * 0.556
			_port_box(self, center + Vector3(rx, 0, -1.29), Vector3(0.075, 2.48, 0.08), steel, false, yaw)
		_port_box(self, center + Vector3(0, 1.34, 0), Vector3(6.12, 0.10, 2.58), steel, false, yaw)
		_port_box(self, center + Vector3(0, -1.34, 0), Vector3(6.12, 0.10, 2.58), steel, false, yaw)

	# Bloques de hormigón, sacos, rocas y escombros.
	for i in range(38):
		var x := rng.randf_range(-11.0, 11.0)
		if absf(x) < 2.8:
			x = signf(x) * 3.0
		var z := rng.randf_range(-112.0, 45.0)
		if i % 3 == 0:
			var block := _port_box(self, Vector3(x, 0.58, z), Vector3(2.8, 1.16, 0.62), concrete, true, rng.randf_range(-0.8, 0.8))
			_port_box(self, block.position + Vector3(0, 0.36, -0.33), Vector3(2.55, 0.16, 0.05), yellow)
		elif i % 3 == 1:
			for bag_index in range(4):
				_port_box(self, Vector3(x + float(bag_index % 2) * 0.62, 0.30 + float(bag_index / 2) * 0.48, z), Vector3(0.78, 0.52, 0.52), sand, false, rng.randf_range(-0.2, 0.2))
		else:
			var rock := _port_box(self, Vector3(x, 0.28, z), Vector3(rng.randf_range(0.4, 1.4), rng.randf_range(0.25, 0.65), rng.randf_range(0.4, 1.2)), damaged, false, rng.randf_range(0, 3.0))
			rock.rotation_degrees.z = rng.randf_range(-18, 18)

	# Vehículos quemados, con cabina oscura, ruedas y metal oxidado.
	for car_position in [Vector3(-4.8, 0, 12), Vector3(5.4, 0, -18), Vector3(-5.6, 0, -48), Vector3(4.8, 0, -76)]:
		_build_burned_vehicle(car_position, rust, steel, dark_glass)

	# Grúas portuarias de gran escala.
	_build_port_crane(Vector3(-25, 0, -92), rust, steel, container_colors[0])
	_build_port_crane(Vector3(26, 0, -105), rust, steel, container_colors[2])

	# Puente al fondo, sobre el canal.
	_port_box(self, Vector3(0, 13, -132), Vector3(105, 1.2, 10), concrete)
	for x in [-34.0, 34.0]:
		_port_box(self, Vector3(x, 17, -132), Vector3(2.2, 34, 2.2), concrete)
	for i in range(-10, 11):
		if i == 0:
			continue
		var cable := MeshInstance3D.new()
		var cable_mesh := CylinderMesh.new()
		cable_mesh.top_radius = 0.045
		cable_mesh.bottom_radius = 0.045
		cable_mesh.height = 25.0
		cable.mesh = cable_mesh
		cable.material_override = steel
		cable.position = Vector3(float(i) * 4.6, 20, -132)
		cable.rotation.z = -0.72 if i > 0 else 0.72
		add_child(cable)

	_build_port_helicopter(Vector3(-24, 25, -72), steel, dark_glass)
	_build_port_smoke(rng)
	_build_port_lights()

func _build_burned_vehicle(position: Vector3, rust: Material, steel: Material, glass: Material) -> void:
	var root := Node3D.new()
	root.position = position
	root.rotation.y = randf_range(-0.8, 0.8)
	add_child(root)
	_port_box(root, Vector3(0, 0.72, 0), Vector3(2.0, 0.72, 4.5), rust)
	_port_box(root, Vector3(0, 1.35, -0.15), Vector3(1.75, 0.68, 2.1), glass)
	for wheel_pos in [Vector3(-0.92, 0.42, 1.45), Vector3(0.92, 0.42, 1.45), Vector3(-0.92, 0.42, -1.45), Vector3(0.92, 0.42, -1.45)]:
		var wheel := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.42
		cylinder.bottom_radius = 0.42
		cylinder.height = 0.28
		wheel.mesh = cylinder
		wheel.material_override = _material("burned_tire", Color(0.025, 0.029, 0.031), 0.98)
		wheel.position = wheel_pos
		wheel.rotation.z = PI / 2.0
		root.add_child(wheel)
	_port_box(root, Vector3(0, 1.82, 0.9), Vector3(1.8, 0.12, 0.25), steel)

func _build_port_crane(position: Vector3, rust: Material, steel: Material, load_color: Color) -> void:
	var root := Node3D.new()
	root.position = position
	add_child(root)
	for x in [-4.0, 4.0]:
		_port_box(root, Vector3(x, 12.5, 0), Vector3(0.72, 25, 0.72), rust)
		_port_box(root, Vector3(x, 5, 0), Vector3(2.2, 0.7, 2.2), steel)
	_port_box(root, Vector3(0, 25, 0), Vector3(22, 0.85, 0.85), rust)
	_port_box(root, Vector3(0, 23.8, 0), Vector3(18, 0.16, 0.18), steel)
	var cable := MeshInstance3D.new()
	var cable_mesh := CylinderMesh.new()
	cable_mesh.top_radius = 0.045
	cable_mesh.bottom_radius = 0.045
	cable_mesh.height = 13
	cable.mesh = cable_mesh
	cable.material_override = steel
	cable.position = Vector3(6, 18.5, 0)
	root.add_child(cable)
	_port_box(root, Vector3(6, 10.6, 0), Vector3(6, 2.6, 2.5), _port_material("crane_load_%s" % str(position.x), load_color, 520, 0.3, 0.72, 0.35, 0.1))

func _build_port_helicopter(position: Vector3, steel: Material, glass: Material) -> void:
	var heli := Node3D.new()
	heli.position = position
	add_child(heli)
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 1.25
	body_mesh.height = 5.9
	body.mesh = body_mesh
	body.material_override = _material("heli_body", Color(0.12, 0.17, 0.13), 0.44, 0.58)
	body.rotation.z = PI / 2.0
	heli.add_child(body)
	var cockpit := MeshInstance3D.new()
	var cockpit_mesh := SphereMesh.new()
	cockpit_mesh.radius = 1.05
	cockpit.mesh = cockpit_mesh
	cockpit.material_override = glass
	cockpit.position = Vector3(2.25, 0.18, 0)
	heli.add_child(cockpit)
	_port_box(heli, Vector3(-4.2, 0.25, 0), Vector3(5.6, 0.42, 0.42), steel)
	var rotor := Node3D.new()
	rotor.position.y = 1.65
	heli.add_child(rotor)
	for i in range(4):
		var blade := _port_box(rotor, Vector3.ZERO, Vector3(11, 0.07, 0.42), steel)
		blade.rotation.y = float(i) * PI / 4.0
	var tail_rotor := _port_box(heli, Vector3(-6.9, 0.45, 0.35), Vector3(0.08, 2.3, 0.28), steel)
	tail_rotor.rotation.x = 0.4
	heli.set_meta("rotor", rotor)

func _build_port_smoke(rng: RandomNumberGenerator) -> void:
	var smoke_material := StandardMaterial3D.new()
	smoke_material.albedo_color = Color(0.12, 0.14, 0.15, 0.38)
	smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_material.roughness = 1.0
	for i in range(7):
		var x := rng.randf_range(-24.0, 24.0)
		var z := rng.randf_range(-100.0, -12.0)
		for j in range(5):
			var puff := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 1.2 + float(j) * 0.42
			puff.mesh = sphere
			puff.material_override = smoke_material
			puff.position = Vector3(x + float(j) * 0.42, 4.0 + float(j) * 2.0, z)
			add_child(puff)
		var fire := OmniLight3D.new()
		fire.position = Vector3(x, 1.4, z)
		fire.light_color = Color(1.0, 0.25, 0.06)
		fire.light_energy = 2.0
		fire.omni_range = 10
		add_child(fire)

func _build_port_lights() -> void:
	for p in [Vector3(-12, 4, -12), Vector3(12, 4, 13), Vector3(-24, 5, 10)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.light_color = Color(0.42, 0.66, 0.82)
		lamp.light_energy = 0.7
		lamp.omni_range = 12
		add_child(lamp)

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
	hud_buttons.append(stick)
	_hold(root, "DISPARAR", Vector2(-158, -108), Vector2(138, 76), player.set_firing)
	_button(root, "RECARGAR", Vector2(-300, -84), Vector2(120, 54), player.reload_weapon)
	_button(root, "SALTAR", Vector2(-164, -198), Vector2(105, 54), player.jump)
	_hold(root, "APUNTAR", Vector2(-300, -166), Vector2(112, 54), player.set_aiming)
	_button(root, "AGACHAR", Vector2(-430, -84), Vector2(112, 54), player.toggle_crouch)
	for hud_control in hud_buttons:
		hud_control.scale = Vector2.ONE * control_scale
		hud_control.modulate.a = control_alpha
		if controls_config.has_section_key("positions", hud_control.name):
			hud_control.position = controls_config.get_value("positions", hud_control.name)
	_button(root, "CONFIG", Vector2(-118, -210), Vector2(100, 48), _open_controls_settings)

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
	button.name = value
	button.custom_minimum_size = button_size
	button.anchor_left = 1
	button.anchor_right = 1
	button.anchor_top = 1
	button.anchor_bottom = 1
	button.position = position
	parent.add_child(button)
	button.pressed.connect(callback)
	hud_buttons.append(button)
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
	hud_buttons.append(button)


func _open_controls_settings() -> void:
	var old_panel := hud.get_node_or_null("ControlsSettings")
	if old_panel:
		old_panel.queue_free()
		return
	var panel := PanelContainer.new()
	panel.name = "ControlsSettings"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-220, -220)
	panel.custom_minimum_size = Vector2(440, 440)
	hud.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "CONTROLES — PERSONALIZACIÓN"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var size_text := Label.new()
	size_text.text = "Tamaño de botones"
	column.add_child(size_text)
	var size_slider := HSlider.new()
	size_slider.min_value = 0.7
	size_slider.max_value = 1.5
	size_slider.step = 0.05
	size_slider.value = control_scale
	column.add_child(size_slider)
	size_slider.value_changed.connect(func(v):
		control_scale = v
		controls_config.set_value("hud", "scale", v)
		controls_config.save(controls_file)
		for c in hud_buttons:
			c.scale = Vector2.ONE * v
	)
	var alpha_text := Label.new()
	alpha_text.text = "Transparencia"
	column.add_child(alpha_text)
	var alpha_slider := HSlider.new()
	alpha_slider.min_value = 0.35
	alpha_slider.max_value = 1.0
	alpha_slider.step = 0.05
	alpha_slider.value = control_alpha
	column.add_child(alpha_slider)
	alpha_slider.value_changed.connect(func(v):
		control_alpha = v
		controls_config.set_value("hud", "alpha", v)
		controls_config.save(controls_file)
		for c in hud_buttons:
			c.modulate.a = v
	)
	var layout := Button.new()
	layout.text = "Editar posiciones (arrastrar controles)"
	column.add_child(layout)
	layout.pressed.connect(func():
		editable_controls = not editable_controls
		layout.text = "Edición de posiciones: " + ("ACTIVA" if editable_controls else "INACTIVA")
	)
	var close := Button.new()
	close.text = "CERRAR"
	column.add_child(close)
	close.pressed.connect(func(): panel.queue_free())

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
