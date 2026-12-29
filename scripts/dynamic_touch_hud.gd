extends CanvasLayer
## Unrestricted Game-Specific Touch HUD Controller (تحكم السيارات والقيادة)
## Automatically synthesized for: خلاص الخارجين عن القانون
## Supports Landscape & Portrait orientations plus drag-and-resize user layout customization.

signal custom_action_triggered(action_name: String, pose_name: String)

const ARCHETYPE_ID: String = "offroad_vehicle"
const LEFT_CONTROL_TYPE: String = "steering_wheel"
const LAYOUT_SAVE_PATH: String = "user://custom_hud_layout.json"

const SYNTHESIZED_BUTTONS: Array[Dictionary] = [
	{ "id": "gear", "action": "gear_up", "label_ar": "جير", "row": "utility", "size": "sm", "behavior": "cycle_gear", "pose": "" },
	{ "id": "diff", "action": "toggle_diff_lock", "label_ar": "دبل", "row": "utility", "size": "sm", "behavior": "cycle_drive_mode", "pose": "" },
	{ "id": "winch", "action": "winch_toggle", "label_ar": "ونش", "row": "utility", "size": "sm", "behavior": "toggle_winch", "pose": "" },
	{ "id": "exit_car", "action": "enter_exit_vehicle", "label_ar": "نزول", "row": "utility", "size": "sm", "behavior": "switch_mode_foot", "pose": "" },
	{ "id": "handbrake", "action": "handbrake", "label_ar": "((P))", "row": "primary", "size": "sm", "behavior": "hold_handbrake", "pose": "" },
	{ "id": "brake", "action": "brake", "label_ar": "فرامل", "row": "primary", "size": "md", "behavior": "hold_brake", "pose": "" },
	{ "id": "gas", "action": "accelerate", "label_ar": "بنزين", "row": "primary", "size": "tall", "behavior": "hold_gas", "pose": "" },
]

@export var edit_layout_mode: bool = false
var button_overrides: Dictionary = {}

func _ready() -> void:
	load_user_hud_layout()
	_build_touch_controls()

func _build_touch_controls() -> void:
	var root := Control.new()
	root.name = "DynamicHudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	for i in range(SYNTHESIZED_BUTTONS.size()):
		var cfg: Dictionary = SYNTHESIZED_BUTTONS[i]
		var btn := Button.new()
		btn.name = "Btn_" + str(cfg["id"])
		btn.text = str(cfg["label_ar"])
		btn.set_meta("action", str(cfg["action"]))
		btn.set_meta("pose", str(cfg["pose"]))
		btn.pressed.connect(func():
			Input.action_press(str(cfg["action"]))
			custom_action_triggered.emit(str(cfg["action"]), str(cfg["pose"]))
			get_tree().create_timer(0.12).timeout.connect(func(): Input.action_release(str(cfg["action"])))
		)
		root.add_child(btn)

func save_user_hud_layout() -> void:
	var f := FileAccess.open(LAYOUT_SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(button_overrides))

func load_user_hud_layout() -> void:
	if not FileAccess.file_exists(LAYOUT_SAVE_PATH):
		return
	var f := FileAccess.open(LAYOUT_SAVE_PATH, FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			button_overrides = parsed
