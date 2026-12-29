extends Node3D
## Living World, Separated Traffic Lanes & Interactive Props Physics (خلاص الخارجين عن القانون)
## Drives hinged 65° doors, wind-swaying vegetation uniforms, ocean wave buoyancy,
## separated two-way traffic lanes (right lane +X -> +Z, left lane -X -> -Z) with RayCast3D
## forward obstacle stop sensor, and breakable explosive debris physics.

@export var wind_strength: float = 0.65
@export var door_open_angle_deg: float = 65.0
@export var wave_amplitude_m: float = 1.35
@export var right_lane_x: float = 4.0
@export var left_lane_x: float = -4.0
@export var traffic_speed_mps: float = 11.5
@export var traffic_sensor_distance_m: float = 14.0

var hinged_doors: Dictionary = {}
var wind_time: float = 0.0
var traffic_agents: Array[Dictionary] = []

func _process(delta: float) -> void:
	wind_time += delta * (0.8 + wind_strength)
	RenderingServer.global_shader_parameter_set("omni_wind_time", wind_time)
	RenderingServer.global_shader_parameter_set("omni_wind_strength", wind_strength)
	_step_traffic_lanes(delta)

func register_traffic_vehicle(car: Node3D, go_forward_plus_z: bool) -> void:
	if car == null:
		return
	var lane_x := right_lane_x if go_forward_plus_z else left_lane_x
	car.position.x = lane_x
	car.rotation.y = PI if go_forward_plus_z else 0.0
	var sensor := RayCast3D.new()
	sensor.name = "ForwardStopSensor"
	sensor.position = Vector3(0.0, 0.9, 2.2)
	sensor.target_position = Vector3(0.0, 0.0, traffic_sensor_distance_m)
	sensor.enabled = true
	car.add_child(sensor)
	traffic_agents.append({
		"node": car,
		"dir": 1.0 if go_forward_plus_z else -1.0,
		"lane_x": lane_x,
		"speed": traffic_speed_mps,
		"sensor": sensor,
	})

func _step_traffic_lanes(delta: float) -> void:
	for agent in traffic_agents:
		var car: Node3D = agent.get("node")
		if car == null or not is_instance_valid(car):
			continue
		var dir: float = float(agent.get("dir", 1.0))
		var lane_x: float = float(agent.get("lane_x", right_lane_x))
		var sensor: RayCast3D = agent.get("sensor")
		var blocked := false
		if sensor != null and is_instance_valid(sensor):
			sensor.force_raycast_update()
			if sensor.is_colliding():
				blocked = true
		var target_spd := 0.0 if blocked else traffic_speed_mps
		var cur_spd: float = lerpf(float(agent.get("speed", 0.0)), target_spd, clampf(delta * 8.0, 0.0, 1.0))
		agent["speed"] = cur_spd
		car.position.x = lane_x
		car.rotation.y = PI if dir > 0.0 else 0.0
		car.position.z += dir * cur_spd * delta
		if car.position.z > 220.0:
			car.position.z = -220.0
		elif car.position.z < -220.0:
			car.position.z = 220.0

func toggle_hinged_door(door_pivot: Node3D) -> bool:
	if door_pivot == null:
		return false
	var is_open: bool = bool(hinged_doors.get(door_pivot.get_instance_id(), false))
	var next_open := not is_open
	hinged_doors[door_pivot.get_instance_id()] = next_open
	var tween := create_tween()
	tween.tween_property(door_pivot, "rotation_degrees:y", door_open_angle_deg if next_open else 0.0, 0.38).set_trans(Tween.TRANS_SINE)
	return next_open

func sample_ocean_wave_height(x: float, z: float) -> float:
	return sin(x * 0.08 + wind_time * 1.4) * wave_amplitude_m + cos(z * 0.06 + wind_time * 1.1) * (wave_amplitude_m * 0.6)

func shatter_destructible_prop(prop_root: Node3D, impulse_origin: Vector3, force: float = 14.0) -> void:
	if prop_root == null:
		return
	for child in prop_root.get_children():
		if child is RigidBody3D:
			var dir: Vector3 = (child.global_position - impulse_origin).normalized()
			child.freeze = false
			child.apply_central_impulse(dir * force + Vector3.UP * (force * 0.35))
