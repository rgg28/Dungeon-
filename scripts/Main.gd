extends Node2D

const TILE_SIZE := 64
const MAP_W := 11
const MAP_H := 17
const MAP_SIZE := Vector2(MAP_W * TILE_SIZE, MAP_H * TILE_SIZE)

# Introduce aquí la URL REAL de tu servidor WebSocket.
# Ejemplo de formato: wss://tu-servidor.example/ws
const CLOUD_RELAY_URL := ""

var ws := WebSocketPeer.new()
var connected_to_cloud := false
var join_sent := false

var room_code := "MAZMORRA-101"
var my_player_id := ""

var local_player: Node2D
var sword_sprite: Sprite2D
var camera: Camera2D

var remote_players: Dictionary = {}
var enemies: Array[Sprite2D] = []
var chests: Array[Sprite2D] = []

var gold := 0
var weapon_level := 1
var floor_number := 1

var ui_layer: CanvasLayer
var ui_root: Control
var stats_label: Label
var status_label: Label
var room_input: LineEdit
var connect_button: Button
var next_floor_button: Button


func _ready() -> void:
	randomize()
	my_player_id = str(randi_range(10000, 99999))

	_create_ui()
	_create_camera()
	generate_dungeon()
	spawn_local_player()

	# Node2D no dispone de NOTIFICATION_RESIZED.
	# El tamaño del viewport notifica los cambios de orientación/resolución.
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_on_viewport_size_changed()


# ---------------------------------------------------------
# INTERFAZ ADAPTABLE
# ---------------------------------------------------------

func _create_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_PASS
	ui_layer.add_child(ui_root)

	stats_label = Label.new()
	stats_label.position = Vector2(18, 14)
	stats_label.add_theme_font_size_override("font_size", 22)
	stats_label.add_theme_color_override("font_color", Color.WHITE)
	ui_root.add_child(stats_label)

	status_label = Label.new()
	status_label.position = Vector2(18, 48)
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	ui_root.add_child(status_label)

	room_input = LineEdit.new()
	room_input.placeholder_text = "Código de sala"
	room_input.text = room_code
	room_input.add_theme_font_size_override("font_size", 17)
	ui_root.add_child(room_input)

	connect_button = Button.new()
	connect_button.text = "Conectar sala"
	connect_button.add_theme_font_size_override("font_size", 17)
	connect_button.pressed.connect(_on_connect_cloud_pressed)
	ui_root.add_child(connect_button)

	next_floor_button = Button.new()
	next_floor_button.text = "Siguiente piso"
	next_floor_button.add_theme_font_size_override("font_size", 18)
	next_floor_button.pressed.connect(_on_next_floor_pressed)
	ui_root.add_child(next_floor_button)

	_layout_ui()
	_update_stats()


func _on_viewport_size_changed() -> void:
	_layout_ui()
	_update_camera()


func _layout_ui() -> void:
	if not is_instance_valid(ui_root):
		return
	if not is_instance_valid(room_input):
		return
	if not is_instance_valid(connect_button):
		return
	if not is_instance_valid(next_floor_button):
		return

	var screen := get_viewport_rect().size
	if screen.x <= 0.0 or screen.y <= 0.0:
		return

	var margin := 16.0
	var bottom_height := 54.0
	var gap := 8.0
	var input_width := screen.x * 0.43
	var button_width := screen.x - input_width - margin * 2.0 - gap

	room_input.position = Vector2(margin, screen.y - 2.0 * bottom_height - gap - margin)
	room_input.size = Vector2(input_width, bottom_height)

	connect_button.position = Vector2(
		margin + input_width + gap,
		room_input.position.y
	)
	connect_button.size = Vector2(button_width, bottom_height)

	next_floor_button.position = Vector2(
		margin,
		screen.y - bottom_height - margin
	)
	next_floor_button.size = Vector2(screen.x - margin * 2.0, bottom_height)

	# Mantiene los controles visibles en pantallas pequeñas.
	var font_size := 18
	if screen.x < 500.0:
		font_size = 14

	room_input.add_theme_font_size_override("font_size", font_size)
	connect_button.add_theme_font_size_override("font_size", font_size)
	next_floor_button.add_theme_font_size_override("font_size", font_size)


func _update_stats() -> void:
	if is_instance_valid(stats_label):
		stats_label.text = "Oro: %d | Espada Nv.%d | Piso %d" % [
			gold,
			weapon_level,
			floor_number
		]


# ---------------------------------------------------------
# CÁMARA
# ---------------------------------------------------------

func _create_camera() -> void:
	camera = Camera2D.new()
	camera.position = MAP_SIZE / 2.0
	camera.enabled = true
	add_child(camera)
	camera.make_current()


func _update_camera() -> void:
	if not is_instance_valid(camera):
		return

	var screen := get_viewport_rect().size
	if screen.x <= 0.0 or screen.y <= 0.0:
		return

	var scale_x := screen.x / MAP_SIZE.x
	var scale_y := screen.y / MAP_SIZE.y
	var fit_scale := minf(scale_x, scale_y)

	camera.position = MAP_SIZE / 2.0
	camera.zoom = Vector2(fit_scale, fit_scale)


# ---------------------------------------------------------
# RECURSOS Y TEXTURAS DE RESPALDO
# ---------------------------------------------------------

func _load_texture(path: String, fallback_color: Color) -> Texture2D:
	if ResourceLoader.exists(path):
		var resource := load(path)
		if resource is Texture2D:
			return resource

	return _create_fallback_texture(fallback_color)


func _create_fallback_texture(base_color: Color) -> Texture2D:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(base_color)

	# Borde visual para distinguir los recursos de reemplazo.
	for x in range(64):
		image.set_pixel(x, 0, base_color.darkened(0.35))
		image.set_pixel(x, 63, base_color.darkened(0.35))

	for y in range(64):
		image.set_pixel(0, y, base_color.darkened(0.35))
		image.set_pixel(63, y, base_color.darkened(0.35))

	return ImageTexture.create_from_image(image)


func _get_assets() -> Dictionary:
	return {
		"floor": _load_texture("res://assets/floor.png", Color(0.28, 0.27, 0.31)),
		"wall": _load_texture("res://assets/wall.png", Color(0.17, 0.16, 0.20)),
		"skeleton": _load_texture("res://assets/enemy_skeleton.png", Color(0.85, 0.85, 0.78)),
		"slime": _load_texture("res://assets/enemy_slime.png", Color(0.20, 0.75, 0.35)),
		"chest": _load_texture("res://assets/chest.png", Color(0.75, 0.48, 0.12)),
		"player": _load_texture("res://assets/player_local.png", Color(0.15, 0.45, 0.95)),
		"ally": _load_texture("res://assets/player_coop.png", Color(0.15, 0.85, 0.85)),
		"sword": _load_texture("res://assets/sword.png", Color(0.85, 0.85, 0.90))
	}


# ---------------------------------------------------------
# MAZMORRA
# ---------------------------------------------------------

func _is_pillar(x: int, y: int) -> bool:
	return (
		x % 3 == 0
		and y % 3 == 0
		and y > 2
		and y < MAP_H - 3
	)


func _is_border(x: int, y: int) -> bool:
	return (
		x == 0
		or x == MAP_W - 1
		or y <= 1
		or y == MAP_H - 1
	)


func _is_walkable(x: int, y: int) -> bool:
	if x < 1 or x >= MAP_W - 1:
		return false

	if y < 2 or y >= MAP_H - 1:
		return false

	if _is_pillar(x, y):
		return false

	return true


func generate_dungeon() -> void:
	# Elimina los objetos del piso anterior, sin borrar la interfaz,
	# el jugador local, la cámara ni los jugadores remotos.
	for child in get_children():
		if child == ui_layer or child == local_player or child == camera:
			continue

		var is_remote_player := false
		for remote_node in remote_players.values():
			if child == remote_node:
				is_remote_player = true
				break

		if not is_remote_player:
			child.queue_free()

	enemies.clear()
	chests.clear()

	var assets := _get_assets()

	for x in range(MAP_W):
		for y in range(MAP_H):
			var tile := Sprite2D.new()
			tile.position = Vector2(
				x * TILE_SIZE + TILE_SIZE / 2.0,
				y * TILE_SIZE + TILE_SIZE / 2.0
			)

			if _is_border(x, y) or _is_pillar(x, y):
				tile.texture = assets["wall"]
			else:
				tile.texture = assets["floor"]

			add_child(tile)

	var enemy_positions := [
		Vector2i(3, 5),
		Vector2i(7, 5),
		Vector2i(2, 9),
		Vector2i(8, 10),
		Vector2i(5, 7)
	]

	for i in range(enemy_positions.size()):
		var grid_pos: Vector2i = enemy_positions[i]
		var enemy := Sprite2D.new()

		enemy.texture = assets["skeleton"] if i % 2 == 0 else assets["slime"]
		enemy.position = _grid_to_world(grid_pos.x, grid_pos.y)
		enemy.set_meta("hp", 2 if i % 2 == 0 else 1)

		add_child(enemy)
		enemies.append(enemy)

	var chest_positions := [
		Vector2i(2, 3),
		Vector2i(8, 3)
	]

	for grid_pos in chest_positions:
		var chest := Sprite2D.new()
		chest.texture = assets["chest"]
		chest.position = _grid_to_world(grid_pos.x, grid_pos.y)

		add_child(chest)
		chests.append(chest)


func _grid_to_world(x: int, y: int) -> Vector2:
	return Vector2(
		x * TILE_SIZE + TILE_SIZE / 2.0,
		y * TILE_SIZE + TILE_SIZE / 2.0
	)


# ---------------------------------------------------------
# JUGADOR LOCAL
# ---------------------------------------------------------

func spawn_local_player() -> void:
	local_player = Node2D.new()
	local_player.position = _grid_to_world(5, 14)

	var assets := _get_assets()

	var body := Sprite2D.new()
	body.texture = assets["player"]
	local_player.add_child(body)

	sword_sprite = Sprite2D.new()
	sword_sprite.texture = assets["sword"]
	sword_sprite.position = Vector2(28, -8)
	local_player.add_child(sword_sprite)

	add_child(local_player)


# ---------------------------------------------------------
# MOVIMIENTO TÁCTIL Y ESCRITORIO
# ---------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	var screen_position := Vector2.ZERO
	var pressed := false

	if event is InputEventScreenTouch:
		pressed = event.pressed
		screen_position = event.position
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			pressed = event.pressed
			screen_position = event.position

	if not pressed:
		return

	# Evita que los controles de la interfaz provoquen movimiento.
	var screen := get_viewport_rect().size
	if screen_position.y < 90.0:
		return
	if screen_position.y > screen.y - 135.0:
		return

	var world_position := get_canvas_transform().affine_inverse() * screen_position
	move_and_act(world_position)


func move_and_act(target_pos: Vector2) -> void:
	if not is_instance_valid(local_player):
		return

	var gx := clampi(int(target_pos.x / TILE_SIZE), 1, MAP_W - 2)
	var gy := clampi(int(target_pos.y / TILE_SIZE), 2, MAP_H - 2)

	if not _is_walkable(gx, gy):
		return

	var snapped_pos := _grid_to_world(gx, gy)

	local_player.position = snapped_pos
	swing_sword()
	check_interactions(snapped_pos)
	send_cloud_state("move", snapped_pos)


func swing_sword() -> void:
	if not is_instance_valid(sword_sprite):
		return

	var tween := create_tween()
	tween.tween_property(sword_sprite, "rotation_degrees", 95.0, 0.08)
	tween.tween_property(sword_sprite, "rotation_degrees", 0.0, 0.12)


# ---------------------------------------------------------
# COMBATE, COFRES Y RECOMPENSAS
# ---------------------------------------------------------

func check_interactions(pos: Vector2) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]

		if not is_instance_valid(enemy):
			enemies.remove_at(i)
			continue

		if enemy.position.distance_to(pos) <= TILE_SIZE * 1.5:
			var hp: int = int(enemy.get_meta("hp")) - weapon_level

			if hp <= 0:
				enemy.queue_free()
				enemies.remove_at(i)
				gold += 15
			else:
				enemy.set_meta("hp", hp)
				enemy.modulate = Color(1.0, 0.4, 0.4)

	for i in range(chests.size() - 1, -1, -1):
		var chest := chests[i]

		if not is_instance_valid(chest):
			chests.remove_at(i)
			continue

		if chest.position.distance_to(pos) <= TILE_SIZE * 1.2:
			chest.queue_free()
			chests.remove_at(i)
			gold += 50
			weapon_level += 1

	_update_stats()


func _on_next_floor_pressed() -> void:
	floor_number += 1
	generate_dungeon()

	if is_instance_valid(local_player):
		local_player.position = _grid_to_world(5, 14)
		send_cloud_state("move", local_player.position)

	_update_stats()


# ---------------------------------------------------------
# CONEXIÓN COOPERATIVA WEBSOCKET
# ---------------------------------------------------------

func _on_connect_cloud_pressed() -> void:
	room_code = room_input.text.strip_edges()

	if room_code.is_empty():
		room_code = "MAZMORRA-101"
		room_input.text = room_code

	if CLOUD_RELAY_URL.is_empty():
		status_label.text = "Configura la URL del servidor WebSocket"
		return

	if not CLOUD_RELAY_URL.begins_with("wss://") and not CLOUD_RELAY_URL.begins_with("ws://"):
		status_label.text = "La dirección WebSocket no es válida"
		return

	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.close()

	ws = WebSocketPeer.new()
	connected_to_cloud = false
	join_sent = false

	var error := ws.connect_to_url(CLOUD_RELAY_URL)

	if error == OK:
		status_label.text = "Conectando a la sala: " + room_code
	else:
		status_label.text = "No se pudo iniciar la conexión: " + str(error)


func send_cloud_state(action: String, pos: Vector2) -> void:
	if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return

	var payload := {
		"room": room_code,
		"id": my_player_id,
		"action": action,
		"x": pos.x,
		"y": pos.y
	}

	var error := ws.send_text(JSON.stringify(payload))

	if error != OK:
		status_label.text = "Error enviando datos de la sala"


func _process(_delta: float) -> void:
	ws.poll()

	var state := ws.get_ready_state()

	if state == WebSocketPeer.STATE_CLOSED:
		if connected_to_cloud:
			_on_cloud_disconnected()
		return

	if state == WebSocketPeer.STATE_OPEN:
		if not connected_to_cloud:
			connected_to_cloud = true
			status_label.text = "Conectado | Sala: " + room_code

		if not join_sent and is_instance_valid(local_player):
			join_sent = true
			send_cloud_state("join", local_player.position)

		while ws.get_available_packet_count() > 0:
			var raw := ws.get_packet().get_string_from_utf8()
			var data = JSON.parse_string(raw)

			if typeof(data) != TYPE_DICTIONARY:
				continue

			if str(data.get("room", "")) != room_code:
				continue

			var sender_id := str(data.get("id", ""))

			if sender_id.is_empty() or sender_id == my_player_id:
				continue

			if str(data.get("action", "")) == "leave":
				_remove_remote_player(sender_id)
				continue

			var remote_pos := Vector2(
				float(data.get("x", 320.0)),
				float(data.get("y", 800.0))
			)

			update_remote_player(sender_id, remote_pos)

	elif state == WebSocketPeer.STATE_CONNECTING:
		status_label.text = "Conectando..."


func _on_cloud_disconnected() -> void:
	connected_to_cloud = false
	join_sent = false
	status_label.text = "Desconectado de la sala"

	for player_id in remote_players.keys():
		_remove_remote_player(str(player_id))


# ---------------------------------------------------------
# JUGADORES REMOTOS
# ---------------------------------------------------------

func update_remote_player(id: String, pos: Vector2) -> void:
	if not remote_players.has(id) or not is_instance_valid(remote_players[id]):
		var ally := Node2D.new()
		var assets := _get_assets()

		var body := Sprite2D.new()
		body.texture = assets["ally"]
		ally.add_child(body)

		var ally_sword := Sprite2D.new()
		ally_sword.texture = assets["sword"]
		ally_sword.position = Vector2(28, -8)
		ally.add_child(ally_sword)

		add_child(ally)
		remote_players[id] = ally

	var ally_node: Node2D = remote_players[id]

	if is_instance_valid(ally_node):
		ally_node.position = pos


func _remove_remote_player(id: String) -> void:
	if not remote_players.has(id):
		return

	var ally = remote_players[id]

	if is_instance_valid(ally):
		ally.queue_free()

	remote_players.erase(id)
