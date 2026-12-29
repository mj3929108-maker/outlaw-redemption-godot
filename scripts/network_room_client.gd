extends Node
class_name NetworkRoomClient
## OmniGame Studio Online Room & Matchmaking Client (Godot 4.3 WebSocketMultiplayerPeer)

signal room_connected(room_code: String)
signal room_error(message: String)
signal player_list_updated(players: Array)

@export var room_code: String = "OPEN01"
@export var region: String = "MENA"
@export var max_players: int = 16
@export var relay_url: String = "wss://relay.omnigame.studio/ws"

var peer: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
var connected_players: Array = []

func host_or_join(target_code: String = "", custom_url: String = "") -> Error:
	if target_code != "":
		room_code = target_code.to_upper().strip_edges()
	if custom_url != "":
		relay_url = custom_url
	var url := "%s?room=%s&region=%s" % [relay_url, room_code, region]
	var err := peer.create_client(url)
	if err != OK:
		emit_signal("room_error", "Failed to initialize WebSocketMultiplayerPeer: %s" % err)
		return err
	multiplayer.multiplayer_peer = peer
	if not multiplayer.connected_to_server.is_connected(_on_connected):
		multiplayer.connected_to_server.connect(_on_connected)
	emit_signal("room_connected", room_code)
	return OK

func _on_connected() -> void:
	connected_players.append(multiplayer.get_unique_id())
	emit_signal("player_list_updated", connected_players)

func leave_room() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	connected_players.clear()
