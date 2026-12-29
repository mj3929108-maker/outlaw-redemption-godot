extends RigidBody3D
## Multi-Point Naval Buoyancy, Wave Response & Submarine Dive Controller

@export var water_level_y: float = 0.0
@export var wave_amplitude: float = 0.65
@export var wave_frequency: float = 0.14
@export var buoyancy_strength: float = 24.0
@export var engine_thrust: float = 48.0
@export var is_submarine: bool = false

var _time: float = 0.0
var ballast_depth: float = 0.0

func _get_wave_height(wx: float, wz: float) -> float:
	return water_level_y + sin(wx * wave_frequency + _time * 1.4) * wave_amplitude + cos(wz * wave_frequency * 0.8 + _time * 1.1) * (wave_amplitude * 0.5)

func _physics_process(delta: float) -> void:
	_time += delta
	if is_submarine:
		var dive_in := Input.get_axis("crouch", "jump")
		ballast_depth = clampf(ballast_depth - dive_in * delta * 2.5, 0.0, 60.0)
	var probes := [Vector3(-1.4, 0, -2.5), Vector3(1.4, 0, -2.5), Vector3(-1.4, 0, 2.5), Vector3(1.4, 0, 2.5)]
	for p in probes:
		var wp := to_global(p)
		var target_y := _get_wave_height(wp.x, wp.z) - ballast_depth
		var depth := target_y - wp.y
		if depth > 0.0:
			apply_force(Vector3.UP * depth * buoyancy_strength, wp - global_position)
	var thr := Input.get_axis("move_back", "move_forward")
	var steer := Input.get_axis("move_right", "move_left")
	apply_central_force(-global_transform.basis.z * thr * engine_thrust)
	apply_torque(Vector3.UP * steer * 18.0)
