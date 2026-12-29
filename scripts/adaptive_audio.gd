extends Node
## Dynamic Audio, Adaptive Soundtrack & SFX Engine (خلاص الخارجين عن القانون)
## Handles footsteps per surface, engine RPM loops, gunshots, ambient wind, and Makkah Azan.

var tracks: Dictionary = {
	"exploration": "res://assets/audio/explore.mp3",
	"combat": "res://assets/audio/combat.mp3"
}

var active_mood: String = "exploration"
var music_player := AudioStreamPlayer.new()
var wind_player := AudioStreamPlayer.new()
var engine_player := AudioStreamPlayer.new()
var sfx_player := AudioStreamPlayer.new()

func _ready() -> void:
	add_child(music_player)
	add_child(wind_player)
	add_child(engine_player)
	add_child(sfx_player)
	set_mood("exploration")

func set_mood(mood: String) -> void:
	if active_mood == mood and music_player.playing:
		return
	active_mood = mood
	if tracks.has(mood) and ResourceLoader.exists(tracks[mood]):
		music_player.stream = load(tracks[mood])
		music_player.play()

func play_footstep(surface: String = "sand") -> void:
	var path := "res://assets/audio/step_%s.wav" % surface
	if ResourceLoader.exists(path):
		sfx_player.stream = load(path)
		sfx_player.pitch_scale = randf_range(0.92, 1.08)
		sfx_player.play()

func update_engine_sfx(rpm_ratio: float, throttle: float) -> void:
	engine_player.pitch_scale = lerp(0.75, 2.15, clampf(rpm_ratio, 0.0, 1.0))
	engine_player.volume_db = lerp(-18.0, 0.0, clampf(throttle, 0.0, 1.0))

func play_gunshot(weapon_id: String = "rifle") -> void:
	var path := "res://assets/audio/shot_%s.wav" % weapon_id
	if ResourceLoader.exists(path):
		sfx_player.stream = load(path)
		sfx_player.pitch_scale = randf_range(0.96, 1.04)
		sfx_player.play()

func update_wind_ambient(intensity: float) -> void:
	wind_player.volume_db = lerp(-30.0, -4.0, clampf(intensity, 0.0, 1.0))

func trigger_azan_makkah() -> void:
	if tracks.has("ambient_azan"):
		set_mood("ambient_azan")
