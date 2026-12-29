extends CanvasLayer
## Luxury Mobile Touch HUD Controller (CanvasLayer layer = 10)
## Renders high-contrast touch buttons (Joystick/Steering, Gas/Brake Pedals, Gear +/-, 4WD Diff Lock,
## Winch, Enter/Exit Vehicle, Camera Toggle) directly bound to Godot Input actions.

enum ControlMode { ON_FOOT, IN_VEHICLE, AERIAL, NAVAL }

@export var is_vehicle_game: bool = true
@export var has_weapons: bool = false
@export var on_foot_group: Control
@export var vehicle_group: Control
@export var aerial_group: Control
@export var naval_group: Control

var current_mode: ControlMode = ControlMode.ON_FOOT
var _controls_panel: Control = null

func _ready() -> void:
	layer = 10
	_build_luxury_touch_ui()
	set_control_mode(ControlMode.IN_VEHICLE if is_vehicle_game else ControlMode.ON_FOOT)

func set_control_mode(mode: ControlMode) -> void:
	current_mode = mode
	if on_foot_group:
		on_foot_group.visible = (mode == ControlMode.ON_FOOT)
	if vehicle_group:
		vehicle_group.visible = (mode == ControlMode.IN_VEHICLE)
	if aerial_group:
		aerial_group.visible = (mode == ControlMode.AERIAL)
	if naval_group:
		naval_group.visible = (mode == ControlMode.NAVAL)

func _build_luxury_touch_ui() -> void:
	var safe := get_node_or_null("SafeMargin") as Control
	if safe == null:
		return
	if safe.get_node_or_null("LuxuryTouchLayer") != null:
		return
	_controls_panel = Control.new()
	_controls_panel.name = "LuxuryTouchLayer"
	_controls_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(_controls_panel)

	# Top-right quick utility bar: Camera switch + Enter/Exit vehicle + Gear +/- + 4WD
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_bar.offset_left = -460
	top_bar.offset_top = 18
	top_bar.offset_right = -20
	top_bar.offset_bottom = 66
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 8)
	_controls_panel.add_child(top_bar)

	top_bar.add_child(_make_touch_btn("📷 كاميرا", "camera_switch", Color(0.14, 0.22, 0.34, 0.88), Vector2(104, 46)))
	top_bar.add_child(_make_touch_btn("🚗 ركوب/نزول", "enter_exit_vehicle", Color(0.16, 0.38, 0.58, 0.9), Vector2(120, 46)))
	if is_vehicle_game:
		top_bar.add_child(_make_touch_btn("⚙️ دبل 4WD", "toggle_diff_lock", Color(0.68, 0.42, 0.08, 0.9), Vector2(104, 46)))
		top_bar.add_child(_make_touch_btn("🪝 ونش", "winch_toggle", Color(0.28, 0.32, 0.38, 0.88), Vector2(82, 46)))

	# Bottom-left steering / movement D-pad
	var left_pad := GridContainer.new()
	left_pad.columns = 3
	left_pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left_pad.offset_left = 24
	left_pad.offset_top = -204
	left_pad.offset_right = 276
	left_pad.offset_bottom = -24
	left_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_pad.add_theme_constant_override("h_separation", 8)
	left_pad.add_theme_constant_override("v_separation", 8)
	_controls_panel.add_child(left_pad)

	var steer_l_act := "steer_left" if is_vehicle_game else "move_left"
	var steer_r_act := "steer_right" if is_vehicle_game else "move_right"
	var fwd_act := "accelerate" if is_vehicle_game else "move_forward"
	var back_act := "brake" if is_vehicle_game else "move_back"

	left_pad.add_child(_spacer(76, 54))
	left_pad.add_child(_make_touch_btn("▲", fwd_act, Color(0.15, 0.23, 0.35, 0.86), Vector2(76, 54)))
	left_pad.add_child(_spacer(76, 54))
	left_pad.add_child(_make_touch_btn("◀", steer_l_act, Color(0.15, 0.23, 0.35, 0.9), Vector2(76, 56)))
	left_pad.add_child(_make_touch_btn("▼", back_act, Color(0.15, 0.23, 0.35, 0.86), Vector2(76, 56)))
	left_pad.add_child(_make_touch_btn("▶", steer_r_act, Color(0.15, 0.23, 0.35, 0.9), Vector2(76, 56)))

	# Bottom-right pedals / action cluster
	var right_box := HBoxContainer.new()
	right_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_box.offset_left = -330
	right_box.offset_top = -170
	right_box.offset_right = -24
	right_box.offset_bottom = -24
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.add_theme_constant_override("separation", 12)
	_controls_panel.add_child(right_box)

	if is_vehicle_game:
		var gear_col := VBoxContainer.new()
		gear_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gear_col.add_theme_constant_override("separation", 8)
		gear_col.add_child(_make_touch_btn("جير +", "gear_up", Color(0.18, 0.24, 0.34, 0.9), Vector2(74, 58)))
		gear_col.add_child(_make_touch_btn("جير -", "gear_down", Color(0.18, 0.24, 0.34, 0.9), Vector2(74, 58)))
		right_box.add_child(gear_col)
		right_box.add_child(_make_touch_btn("🛑 فرامل", "brake", Color(0.66, 0.14, 0.18, 0.92), Vector2(96, 124)))
		right_box.add_child(_make_touch_btn("⛽ بنزين", "accelerate", Color(0.08, 0.56, 0.34, 0.94), Vector2(106, 132)))
	else:
		right_box.add_child(_make_touch_btn("قفز", "jump", Color(0.16, 0.44, 0.72, 0.9), Vector2(96, 92)))
		if has_weapons:
			right_box.add_child(_make_touch_btn("🎯 تصويب", "scope", Color(0.28, 0.32, 0.42, 0.88), Vector2(92, 92)))
			right_box.add_child(_make_touch_btn("🔥 إطلاق", "shoot", Color(0.72, 0.18, 0.2, 0.94), Vector2(104, 112)))

func _spacer(w: float, h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _make_touch_btn(label_txt: String, action_name: String, bg_col: Color, sz: Vector2) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.custom_minimum_size = sz
	btn.focus_mode = Control.FOCUS_NONE
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(0.85, 0.92, 1.0, 0.38)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	btn.add_theme_stylebox_override("normal", sb)
	var sb_press := sb.duplicate() as StyleBoxFlat
	sb_press.bg_color = bg_col.lightened(0.22)
	btn.add_theme_stylebox_override("pressed", sb_press)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_color_override("font_color", Color(0.97, 0.99, 1.0, 1.0))
	btn.add_theme_font_size_override("font_size", 15)
	btn.button_down.connect(func() -> void:
		if InputMap.has_action(action_name):
			Input.action_press(action_name)
	)
	btn.button_up.connect(func() -> void:
		if InputMap.has_action(action_name):
			Input.action_release(action_name)
	)
	return btn
