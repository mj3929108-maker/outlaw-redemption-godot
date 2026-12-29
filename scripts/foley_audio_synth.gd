extends Node
## Procedural Foley Audio Synthesizer (Zero External Audio Files Required)

var _player: AudioStreamPlayer = null
var _generator: AudioStreamGenerator = null
var _playback: AudioStreamGeneratorPlayback = null

func _ready() -> void:
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = 22050.0
	_generator.buffer_length = 0.12
	_player = AudioStreamPlayer.new()
	_player.stream = _generator
	add_child(_player)

func play_impact_burst(intensity: float = 0.8) -> void:
	if _player == null:
		return
	if not _player.playing:
		_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if _playback == null:
		return
	var frames := mini(_playback.get_frames_available(), 2200)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(frames):
		var env := pow(1.0 - float(i) / maxf(1.0, float(frames)), 2.2)
		var sample := rng.randf_range(-1.0, 1.0) * env * clampf(intensity, 0.1, 1.0) * 0.45
		_playback.push_frame(Vector2(sample, sample))
