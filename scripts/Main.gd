extends Node2D

const TILE_SIZE = 64
const MAP_W = 11
const MAP_H = 17
const CLOUD_RELAY_URL = "wss://https://socketsbay.com"

var ws = WebSocketPeer.new()
var connected_to_cloud = false
var room_code = "MAZMORRA-101"
var my_player_id = str(randi() % 90000 + 10000)

var local_player: Node2D
var sword_sprite: Sprite2D
var remote_players = {}
var enemies = []
var chests = []
var gold = 0
var weapon_level = 1

@onready var ui_layer = CanvasLayer.new()
@onready var status_label = Label.new()
@onready var stats_label = Label.new()
@onready var room_input = LineEdit.new()

func _ready():
	randomize()
	add_child(ui_layer)
	generate_dungeon()
	spawn_local_player()
	setup_ui()

func setup_ui():
	stats_label.text = "Oro: 0 | Espada Nv.1"
	stats_label.position = Vector2(24, 24)
	stats_label.add_theme_font_size_override("font_size", 28)
	ui_layer.add_child(stats_label)

	status_label.text = "Modo Offline (Toca para mover y atacar)"
	status_label.position = Vector2(24, 64)
	status_label.add_theme_font_size_override("font_size", 22)
	ui_layer.add_child(status_label)

	room_input.text = room_code
	room_input.placeholder_text = "Código de Sala"
	room_input.position = Vector2(24, 1110)
	room_input.size = Vector2(320, 75)
	room_input.add_theme_font_size_override("font_size", 26)
	ui_layer.add_child(room_input)

	var btn_cloud = Button.new()
	btn_cloud.text = "Conectar Sala Nube"
	btn_cloud.position = Vector2(364, 1110)
	btn_cloud.size = Vector2(332, 75)
	btn_cloud.add_theme_font_size_override("font_size", 26)
	btn_cloud.pressed.connect(_on_connect_cloud_pressed)
	ui_layer.add_child(btn_cloud)

	var btn_new_floor = Button.new()
	btn_new_floor.text = "Siguiente Piso"
	btn_new_floor.position = Vector2(24, 1195)
	btn_new_floor.size = Vector2(672, 65)
	btn_new_floor.add_theme_font_size_override("font_size", 24)
	btn_new_floor.pressed.connect(_on_next_floor_pressed)
	ui_layer.add_child(btn_new_floor)

func generate_dungeon():
	for child in get_children():
		if child != ui_layer and child != local_player:
			child.queue_free()
	enemies.clear()
	chests.clear()

	var tex_floor = load("res://assets/floor.png")
	var tex_wall = load("res://assets/wall.png")
	var tex_skel = load("res://assets/enemy_skeleton.png")
	var tex_slime = load("res://assets/enemy_slime.png")
	var tex_chest = load("res://assets/chest.png")

	for x in range(MAP_W):
		for y in range(MAP_H):
			var tile = Sprite2D.new()
			tile.position = Vector2(x * TILE_SIZE + 32, y * TILE_SIZE + 32)
			var is_border = (x == 0 or x == MAP_W - 1 or y <= 1 or y == MAP_H - 1)
			var is_pillar = (x % 3 == 0 and y % 3 == 0 and y > 2 and y < MAP_H - 3)
			tile.texture = tex_wall if (is_border or is_pillar) else tex_floor
			add_child(tile)

	var enemy_positions = [Vector2(3, 5), Vector2(7, 5), Vector2(2, 9), Vector2(8, 10), Vector2(5, 7)]
	for i in range(enemy_positions.size()):
		var ep = enemy_positions[i]
		var enemy = Sprite2D.new()
		enemy.texture = tex_skel if i % 2 == 0 else tex_slime
		enemy.position = Vector2(ep.x * TILE_SIZE + 32, ep.y * TILE_SIZE + 32)
		enemy.set_meta("hp", 2 if i % 2 == 0 else 1)
		add_child(enemy)
		enemies.append(enemy)

	var chest_positions = [Vector2(2, 3), Vector2(8, 3)]
	for cp in chest_positions:
		var chest = Sprite2D.new()
		chest.texture = tex_chest
		chest.position = Vector2(cp.x * TILE_SIZE + 32, cp.y * TILE_SIZE + 32)
		add_child(chest)
		chests.append(chest)

func spawn_local_player():
	local_player = Node2D.new()
	local_player.position = Vector2(5 * TILE_SIZE + 32, 14 * TILE_SIZE + 32)

	var body = Sprite2D.new()
	body.texture = load("res://assets/player_local.png")
	local_player.add_child(body)

	sword_sprite = Sprite2D.new()
	sword_sprite.texture = load("res://assets/sword.png")
	sword_sprite.position = Vector2(28, -8)
	local_player.add_child(sword_sprite)

	add_child(local_player)

func _input(event):
	if event is InputEventScreenTouch and event.pressed:
		if event.position.y > 110 and event.position.y < 1080:
			move_and_act(event.position)

func move_and_act(target_pos: Vector2):
	var gx = clamp(int(target_pos.x / TILE_SIZE), 1, MAP_W - 2)
	var gy = clamp(int(target_pos.y / TILE_SIZE), 2, MAP_H - 2)
	var snapped_pos = Vector2(gx * TILE_SIZE + 32, gy * TILE_SIZE + 32)

	local_player.position = snapped_pos
	swing_sword()
	check_interactions(snapped_pos)
	send_cloud_state("move", snapped_pos)

func swing_sword():
	var tween = create_tween()
	tween.tween_property(sword_sprite, "rotation_degrees", 95.0, 0.08)
	tween.tween_property(sword_sprite, "rotation_degrees", 0.0, 0.12)

func check_interactions(pos: Vector2):
	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		if is_instance_valid(e) and e.position.distance_to(pos) <= TILE_SIZE * 1.5:
			var hp = e.get_meta("hp") - weapon_level
			if hp <= 0:
				e.queue_free()
				enemies.remove_at(i)
				gold += 15
			else:
				e.set_meta("hp", hp)
				e.modulate = Color(1, 0.4, 0.4)

	for i in range(chests.size() - 1, -1, -1):
		var c = chests[i]
		if is_instance_valid(c) and c.position.distance_to(pos) <= TILE_SIZE * 1.2:
			c.queue_free()
			chests.remove_at(i)
			gold += 50
			weapon_level += 1

	stats_label.text = "Oro: %d | Espada Nv.%d" % [gold, weapon_level]

func _on_connect_cloud_pressed():
	room_code = room_input.text.strip_edges()
	if room_code == "":
		room_code = "MAZMORRA-101"
	ws.close()
	var err = ws.connect_to_url(CLOUD_RELAY_URL)
	if err == OK:
		status_label.text = "Conectando a Sala Nube: " + room_code
	else:
		status_label.text = "Error de conexión a la nube"

func _on_next_floor_pressed():
	generate_dungeon()
	local_player.position = Vector2(5 * TILE_SIZE + 32, 14 * TILE_SIZE + 32)
	send_cloud_state("move", local_player.position)

func send_cloud_state(action: String, pos: Vector2):
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		var payload = {
			"room": room_code,
			"id": my_player_id,
			"action": action,
			"x": pos.x,
			"y": pos.y
		}
		ws.send_text(JSON.stringify(payload))

func _process(_delta):
	ws.poll()
	var state = ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not connected_to_cloud:
			connected_to_cloud = true
			status_label.text = "En línea | Sala: " + room_code
			send_cloud_state("join", local_player.position)

		while ws.get_available_packet_count() > 0:
			var raw = ws.get_packet().get_string_from_utf8()
			var data = JSON.parse_string(raw)
			if typeof(data) == TYPE_DICTIONARY and data.get("room") == room_code:
				var sender_id = str(data.get("id", ""))
				if sender_id != "" and sender_id != my_player_id:
					update_remote_player(sender_id, Vector2(data.get("x", 320), data.get("y", 800)))
	elif state == WebSocketPeer.STATE_CLOSED and connected_to_cloud:
		connected_to_cloud = false
		status_label.text = "Desconectado de la nube"

func update_remote_player(id: String, pos: Vector2):
	if not remote_players.has(id):
		var ally = Node2D.new()
		var body = Sprite2D.new()
		body.texture = load("res://assets/player_coop.png")
		ally.add_child(body)

		var ally_sword = Sprite2D.new()
		ally_sword.texture = load("res://assets/sword.png")
		ally_sword.position = Vector2(28, -8)
		ally.add_child(ally_sword)

		add_child(ally)
		remote_players[id] = ally
	remote_players[id].position = pos
