extends Node
## Universal Save/Load State System (Checkpoints, Weapons, Currency, Vehicles)

const SAVE_PATH := "user://omnigame_save.json"

var state: Dictionary = {
	"checkpoint_id": "start",
	"player_pos": [0.0, 0.0, 4.0],
	"currency": 0,
	"unlocked_weapons": [],
	"active_vehicle": "",
	"completed_missions": [],
	"timestamp": 0,
}

func _ready() -> void:
	load_game()

func save_checkpoint(checkpoint_id: String, pos: Vector3) -> void:
	state["checkpoint_id"] = checkpoint_id
	state["player_pos"] = [pos.x, pos.y, pos.z]
	state["timestamp"] = Time.get_unix_time_from_system()
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(state))
		file.close()

func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return state
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		var parsed = JSON.parse_string(file.get_as_text())
		file.close()
		if typeof(parsed) == TYPE_DICTIONARY:
			state = parsed
	return state
