extends Node
signal status_changed(message: String)
const PORT := 2456
const MAX_CLIENTS := 4
var local_player: CharacterBody3D
var avatars: Dictionary = {}
var avatar_targets: Dictionary = {}
var send_timer := 0.0
var peer: ENetMultiplayerPeer
func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
func set_local_player(value: CharacterBody3D) -> void:
	local_player = value
func host_game() -> Error:
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_server(PORT, MAX_CLIENTS)
	if result != OK:
		status_changed.emit("No se pudo crear la partida LAN (%s)." % error_string(result))
		return result
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Partida LAN creada. Puerto %d. Comparte tu IP local." % PORT)
	return OK
func join_game(address: String) -> Error:
	var clean_address := address.strip_edges()
	if clean_address.is_empty():
		status_changed.emit("Escribe la IP local del anfitrión.")
		return ERR_INVALID_PARAMETER
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_client(clean_address, PORT)
	if result != OK:
		status_changed.emit("No se pudo iniciar la conexión (%s)." % error_string(result))
		return result
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Conectando con %s:%d..." % [clean_address, PORT])
	return OK
func leave_game() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	for id in avatars.keys():
		_remove_avatar(int(id))
	status_changed.emit("Desconectado de la partida LAN.")
func _process(delta: float) -> void:
	for id in avatar_targets.keys():
		var avatar: Node3D = avatars.get(id)
		if is_instance_valid(avatar):
			var target: Dictionary = avatar_targets[id]
			avatar.position = avatar.position.lerp(target.position, min(delta * 12.0, 1.0))
			avatar.rotation.y = lerp_angle(avatar.rotation.y, target.yaw, min(delta * 12.0, 1.0))
	if local_player == null or multiplayer.multiplayer_peer == null:
		return
	send_timer += delta
	if send_timer < 0.05:
		return
	send_timer = 0.0
	if multiplayer.is_server():
		rpc("apply_player_state", multiplayer.get_unique_id(), local_player.global_position, local_player.rotation.y)
	else:
		rpc_id(1, "submit_player_state", local_player.global_position, local_player.rotation.y)
func _on_peer_connected(id: int) -> void:
	if not multiplayer.is_server():
		return
	rpc("register_player", id)
	rpc_id(id, "register_player", 1)
	for existing_id in avatars.keys():
		rpc_id(id, "register_player", int(existing_id))
	status_changed.emit("Jugador %d conectado. Jugadores LAN: %d." % [id, multiplayer.get_peers().size() + 1])
func _on_peer_disconnected(id: int) -> void:
	rpc("remove_player", id)
	status_changed.emit("Jugador %d salió de la partida." % id)
func _on_connected() -> void:
	status_changed.emit("Conectado a la partida LAN. Movimiento cooperativo activo.")
func _on_connection_failed() -> void:
	multiplayer.multiplayer_peer = null
	status_changed.emit("No se pudo conectar. Comprueba la IP y que ambos estén en la misma red Wi-Fi.")
func _on_server_disconnected() -> void:
	leave_game()
	status_changed.emit("El anfitrión cerró la partida.")
@rpc("authority", "call_local", "reliable")
func register_player(id: int) -> void:
	if id == multiplayer.get_unique_id() or avatars.has(id):
		return
	var avatar := Node3D.new()
	avatar.name = "LAN_Player_%d" % id
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	body.mesh = capsule
	body.position.y = 0.9
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.08, 0.55, 0.82)
	material.roughness = 0.65
	body.material_override = material
	avatar.add_child(body)
	get_tree().current_scene.add_child(avatar)
	avatars[id] = avatar
	avatar_targets[id] = {"position": Vector3.ZERO, "yaw": 0.0}
@rpc("authority", "call_local", "reliable")
func remove_player(id: int) -> void:
	_remove_avatar(id)
func _remove_avatar(id: int) -> void:
	if avatars.has(id):
		var avatar: Node = avatars[id]
		if is_instance_valid(avatar):
			avatar.queue_free()
	avatars.erase(id)
	avatar_targets.erase(id)
@rpc("any_peer", "unreliable")
func submit_player_state(position: Vector3, yaw: float) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	rpc("apply_player_state", sender, position, yaw)
@rpc("authority", "call_local", "unreliable")
func apply_player_state(id: int, position: Vector3, yaw: float) -> void:
	if id == multiplayer.get_unique_id():
		return
	if not avatars.has(id):
		register_player(id)
	avatar_targets[id] = {"position": position, "yaw": yaw}
