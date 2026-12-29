extends Node
## Universal Open-World AAA Systems Director (خلاص الخارجين عن القانون)
## Includes: Wanted/Heat Police System, Dynamic Weather, Photo Mode, XP/Skills, Auto-Save & Mobile FSR/LOD.

signal wanted_stars_changed(stars: int)
signal weather_changed(weather_id: String)
signal xp_gained(amount: int, total_xp: int, level: int)
signal photo_mode_toggled(active: bool)
signal checkpoint_saved(slot: String)

@export var max_wanted_stars: int = 5
@export var auto_save_interval_sec: float = 120.0
@export var mobile_target_fps: int = 60
@export var enable_fsr_auto_scale: bool = true

var wanted_stars: int = 0
var heat_score: float = 0.0
var weather_id: String = "clear"
var photo_mode_active: bool = false
var player_xp: int = 0
var player_level: int = 1
var skill_points: int = 0
var auto_save_timer: float = 0.0

func _ready() -> void:
	_configure_mobile_performance()

func _process(delta: float) -> void:
	if heat_score > 0.0:
		heat_score = maxf(0.0, heat_score - 1.2 * delta)
		_refresh_stars()
	auto_save_timer += delta
	if auto_save_timer >= auto_save_interval_sec:
		auto_save_timer = 0.0
		checkpoint_saved.emit("autosave")

func report_crime_event(severity: float) -> void:
	heat_score = clampf(heat_score + maxf(5.0, severity), 0.0, 100.0)
	_refresh_stars()

func _refresh_stars() -> void:
	var new_stars: int = mini(max_wanted_stars, int(ceil(heat_score / 20.0)))
	if new_stars != wanted_stars:
		wanted_stars = new_stars
		wanted_stars_changed.emit(wanted_stars)

func set_weather(next_weather: String) -> void:
	if next_weather in ["clear", "rain", "fog", "sandstorm", "snow"]:
		weather_id = next_weather
		weather_changed.emit(weather_id)

func add_xp(amount: int) -> void:
	player_xp += maxi(0, amount)
	var needed: int = player_level * 250
	while player_xp >= needed:
		player_xp -= needed
		player_level += 1
		skill_points += 1
		needed = player_level * 250
	xp_gained.emit(amount, player_xp, player_level)

func toggle_photo_mode() -> void:
	photo_mode_active = not photo_mode_active
	photo_mode_toggled.emit(photo_mode_active)

func _configure_mobile_performance() -> void:
	if enable_fsr_auto_scale:
		var vp := get_viewport()
		if vp != null:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			vp.scaling_3d_scale = 0.85
	Engine.max_fps = mobile_target_fps
