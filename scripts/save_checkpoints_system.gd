extends Node
## Auto-Save Checkpoints System (خلاص الخارجين عن القانون)
## Offline-first by default; optional ENet multiplayer state sync when enabled.

signal checkpoint_saved(slot_name: String)
signal checkpoint_loaded(slot_name: String, data: Dictionary)

const SAVE_DIR: String = "user://checkpoints/"
const MULTIPLAYER_ENABLED: bool = false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)

func save_checkpoint(slot_name: String, payload: Dictionary) -> bool:
	var safe := slot_name.validate_filename()
	var path := SAVE_DIR + safe + ".json"
	payload["saved_at_unix"] = Time.get_unix_time_from_system()
	payload["offline_mode"] = not MULTIPLAYER_ENABLED
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	checkpoint_saved.emit(safe)
	return true

func load_checkpoint(slot_name: String) -> Dictionary:
	var safe := slot_name.validate_filename()
	var path := SAVE_DIR + safe + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		checkpoint_loaded.emit(safe, parsed)
		return parsed
	return {}
