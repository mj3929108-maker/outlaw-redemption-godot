extends Node
## OmniGame Visual Node Logic Graph — Auto-compiled for خلاص الخارجين عن القانون
## Nodes: 8 | Connections: 6

signal boost_triggered(amount: float)
signal health_changed(new_health: float)
signal explosion_requested(radius_m: float)
signal weather_changed(weather: String)
signal time_changed(time_preset: String)
signal sound_requested(sound_id: String)
signal vfx_requested(vfx_id: String)
signal score_changed(new_score: int)
signal hud_message_requested(text: String)

var speed_kmh: float = 0.0
var health: float = 100.0
var current_gear: String = "D"
var surface_type: String = "asphalt"
var weather_mode: String = "clear"
var time_of_day: String = "day"
var score: int = 0
var lights_enabled: bool = false

func trigger_collision_ev_collision(impact_force: float) -> void:
	if impact_force < 25.0:
		return
	if speed_kmh > 80.0:
		Engine.time_scale = 0.35
		health = maxf(0.0, health - 25.0)
		health_changed.emit(health)
	else:
		vfx_requested.emit("sparks")

func trigger_button_ev_nitro(button_id: String) -> void:
	if button_id != "nitro":
		return
	speed_kmh = minf(420.0, speed_kmh + 55.0)
	boost_triggered.emit(55.0)
	score += 50
	score_changed.emit(score)
