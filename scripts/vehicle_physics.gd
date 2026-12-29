extends VehicleBody3D
## Advanced 4x4 & Vehicle Physics - GDScript 2.0
## Automatic/Manual gearbox (P-R-N-D-4-3-2-L), 2H/4H/4L/Diff Lock, sand sinkage (25% radius),
## tire deflation, front winch, hinged doors (65°), hood, and chassis damage.

enum GearMode { P, R, N, D, G4, G3, G2, L }
enum DriveMode { H2, H4, L4, DIFF_LOCK }

@export var max_engine_force: float = 4200.0
@export var sand_sink_ratio: float = 0.15
@export var asphalt_grip: float = 0.80
@export var sand_grip: float = 0.60
@export var suspension_stiffness: float = 42.0
@export var suspension_travel: float = 0.34

var gear: GearMode = GearMode.D
var drive_mode: DriveMode = DriveMode.H2
var tire_psi: float = 35.0
var is_on_sand: bool = false
var winch_active: bool = false
var doors_open: bool = false
var headlights_on: bool = false
var blinker_timer: float = 0.0
var chassis_health: float = 100.0
var glass_intact: bool = true

@onready var winch_ray: RayCast3D = $WinchRay
@onready var sand_particles: GPUParticles3D = $SandSprayParticles
@onready var door_left: Node3D = $DoorLeftPivot
@onready var door_right: Node3D = $DoorRightPivot
@onready var hood: Node3D = $HoodPivot
@onready var headlight_l: SpotLight3D = get_node_or_null("HeadlightL")
@onready var headlight_r: SpotLight3D = get_node_or_null("HeadlightR")
@onready var brake_lights: OmniLight3D = get_node_or_null("BrakeLights")
@onready var reverse_lights: OmniLight3D = get_node_or_null("ReverseLights")
@onready var blinker_l: OmniLight3D = get_node_or_null("BlinkerL")
@onready var blinker_r: OmniLight3D = get_node_or_null("BlinkerR")
@onready var glb_root: Node3D = $GLBModelRoot
@onready var interior_camera: Camera3D = get_node_or_null("DriverSeatAnchor/InteriorCamera")
@onready var engine_audio: AudioStreamPlayer3D = get_node_or_null("EngineAudio")
@onready var turbo_audio: AudioStreamPlayer3D = get_node_or_null("TurboAudio")
@onready var skid_audio: AudioStreamPlayer3D = get_node_or_null("SkidAudio")
@onready var wheels: Array[VehicleWheel3D] = [$WheelFL, $WheelFR, $WheelRL, $WheelRR]

var parsed_wheels: Array[Node3D] = []
var parsed_front_wheels: Array[Node3D] = []
var parsed_doors: Array[Node3D] = []
var parsed_bumpers: Array[Node3D] = []
var parsed_steering_wheel: Node3D = null
var current_surface: String = "asphalt"
var doors_detached: bool = false
var bumpers_detached: bool = false

func _ready() -> void:
	add_to_group("vehicles")
	if glb_root and glb_root.get_child_count() == 0:
		var expected: String = str(glb_root.get_meta("expected_asset_glb", "res://assets/models/vehicle_hero.glb"))
		var inst: Node3D = null
		if ResourceLoader.exists(expected):
			var packed := load(expected) as PackedScene
			if packed != null:
				inst = packed.instantiate() as Node3D
		elif FileAccess.file_exists(expected):
			var bytes := FileAccess.get_file_as_bytes(expected)
			if bytes.size() > 64:
				var gltf := GLTFDocument.new()
				var state := GLTFState.new()
				if gltf.append_from_buffer(bytes, expected.get_base_dir() + "/", state) == OK:
					var gen := gltf.generate_scene(state)
					if gen is Node3D:
						inst = gen as Node3D
		if inst != null:
			glb_root.add_child(inst)
			_auto_parse_glb_vehicle_parts(inst)
	_snap_tires_to_ground_y_zero()

func _auto_parse_glb_vehicle_parts(root_node: Node3D) -> void:
	for child in root_node.find_children("*", "", true, false):
		if not (child is Node3D):
			continue
		var ln := child.name.to_lower()
		if "steering" in ln or "volante" in ln or "steer_wheel" in ln:
			if parsed_steering_wheel == null:
				parsed_steering_wheel = child
		elif "bumper" in ln or "fender" in ln or "spoiler" in ln:
			parsed_bumpers.append(child)
		elif "door" in ln or "hood" in ln or "bonnet" in ln or "trunk" in ln:
			parsed_doors.append(child)
		elif "wheel" in ln or "tire" in ln or "rim" in ln:
			parsed_wheels.append(child)
			if child.position.z > 0.0 or "front" in ln or "_fl" in ln or "_fr" in ln:
				parsed_front_wheels.append(child)

func _snap_tires_to_ground_y_zero() -> void:
	var space_state := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(global_position.x, 500.0, global_position.z), Vector3(global_position.x, -500.0, global_position.z))
	q.exclude = [self]
	var hit := space_state.intersect_ray(q)
	global_position.y = maxf(0.0, hit.position.y if hit else 0.0)

func _detect_surface_under_wheels() -> String:
	var space_state := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(global_position.x, global_position.y + 2.0, global_position.z), Vector3(global_position.x, global_position.y - 10.0, global_position.z))
	q.exclude = [self]
	var hit := space_state.intersect_ray(q)
	if hit and hit.collider is Node:
		var n := (hit.collider as Node).name.to_lower()
		if "mud" in n or "swamp" in n or "bog" in n:
			return "mud"
		if "sand" in n or "dune" in n or "desert" in n:
			return "sand"
		if "grass" in n or "lawn" in n:
			return "grass"
	if global_position.distance_to(Vector3(-32.0, global_position.y, -34.0)) < 28.0:
		return "mud"
	if global_position.distance_to(Vector3(36.0, global_position.y, -34.0)) < 32.0:
		return "sand"
	return "asphalt"

func _physics_process(delta: float) -> void:
	current_surface = _detect_surface_under_wheels()
	is_on_sand = (current_surface == "mud" or current_surface == "sand" or false)
	var throttle := Input.get_action_strength("accelerate")
	var brake_val := Input.get_action_strength("brake")
	var steer_val := Input.get_axis("steer_right", "steer_left")

	var slope_pitch := -rotation_degrees.x
	var gear_mult := _get_gear_multiplier()
	var mode_mult := 1.45 if drive_mode == DriveMode.L4 or drive_mode == DriveMode.DIFF_LOCK else 1.0
	var psi_grip := clampf(1.24 - (tire_psi - 12.0) * 0.028, 0.42, 1.2) if is_on_sand else 1.0
	var climb_capacity := absf(gear_mult) * mode_mult * psi_grip * 14.5
	var stalled := (gear != GearMode.P and gear != GearMode.N and throttle > 0.15 and slope_pitch > 9.5 and climb_capacity < slope_pitch)
	var traction_scale := 0.15 if stalled else (0.55 if current_surface == "mud" else 1.0)

	engine_force = throttle * max_engine_force * gear_mult * mode_mult * traction_scale
	brake = brake_val * max_engine_force * 0.42
	steering = move_toward(steering, steer_val * 0.52, delta * 2.8)

	# Spin all 4 parsed GLB wheels + steer front wheels + rotate cabin steering wheel
	var spd := linear_velocity.length()
	for w_node in parsed_wheels:
		w_node.rotate_x(spd * delta * 2.2)
	for fw in parsed_front_wheels:
		fw.rotation.y = steering
	if parsed_steering_wheel:
		parsed_steering_wheel.rotation.z = -steering * 2.4

	# Update procedural audio pitch for engine, turbo & tire friction
	if engine_audio:
		engine_audio.pitch_scale = clampf(0.65 + (spd / 32.0) * 1.45 + throttle * 0.3, 0.6, 2.4)
	if turbo_audio:
		turbo_audio.pitch_scale = clampf(1.0 + throttle * 0.9, 1.0, 2.2)
	if skid_audio:
		skid_audio.pitch_scale = 1.35 if current_surface == "asphalt" else 0.72

	_apply_terrain_and_sinkage(throttle)
	_apply_winch_pull()
	_update_vehicle_lights(delta, brake_val, steer_val)

	if Input.is_action_just_pressed("toggle_diff_lock"):
		drive_mode = DriveMode.values()[(drive_mode + 1) % DriveMode.size()]
	if Input.is_action_just_pressed("deflate_tires"):
		tire_psi = 15.0 if tire_psi > 20.0 else 35.0
	if Input.is_action_just_pressed("winch_toggle"):
		winch_active = not winch_active
	if Input.is_action_just_pressed("open_doors"):
		_toggle_doors_and_hood()
	if Input.is_action_just_pressed("toggle_headlights"):
		headlights_on = not headlights_on

func _update_vehicle_lights(delta: float, brake_val: float, steer_val: float) -> void:
	blinker_timer += delta
	var pulse := sin(blinker_timer * TAU * 2.2) > 0.0
	if headlight_l: headlight_l.visible = headlights_on
	if headlight_r: headlight_r.visible = headlights_on
	if brake_lights: brake_lights.visible = brake_val > 0.1 or gear == GearMode.P
	if reverse_lights: reverse_lights.visible = (gear == GearMode.R)
	if blinker_l: blinker_l.visible = steer_val > 0.22 and pulse
	if blinker_r: blinker_r.visible = steer_val < -0.22 and pulse

func _get_gear_multiplier() -> float:
	match gear:
		GearMode.P, GearMode.N: return 0.0
		GearMode.R: return -0.75
		GearMode.L: return 1.65
		GearMode.G2: return 1.35
		GearMode.G3: return 1.12
		GearMode.G4: return 0.96
		_: return 1.0

func _apply_terrain_and_sinkage(throttle: float) -> void:
	var psi_bonus := 1.32 if tire_psi <= 18.0 else 1.0
	var base_grip := (sand_grip * 0.72 if current_surface == "mud" else sand_grip) * psi_bonus if is_on_sand else asphalt_grip
	if drive_mode == DriveMode.DIFF_LOCK:
		base_grip *= 1.25

	for w in wheels:
		w.wheel_friction_slip = base_grip
		w.suspension_stiffness = suspension_stiffness
		var sink_depth := w.wheel_radius * sand_sink_ratio * (0.45 if tire_psi <= 18.0 else 1.0)
		w.wheel_rest_length = max(0.08, suspension_travel - (sink_depth if is_on_sand else 0.0))

	if sand_particles:
		sand_particles.emitting = is_on_sand and throttle > 0.15 and linear_velocity.length() > 1.0
		if sand_particles.process_material is ParticleProcessMaterial:
			var pm := sand_particles.process_material as ParticleProcessMaterial
			pm.color = Color(0.29, 0.2, 0.12, 0.9) if current_surface == "mud" else Color(0.84, 0.69, 0.44, 0.85)

func _apply_winch_pull() -> void:
	if winch_active and winch_ray.is_colliding():
		var anchor := winch_ray.get_collision_point()
		var pull_dir := (anchor - global_position).normalized()
		apply_central_force(pull_dir * mass * 6.5)

func _toggle_doors_and_hood() -> void:
	doors_open = not doors_open
	var target_deg := 65.0 if doors_open else 0.0
	var tween := create_tween().set_parallel(true)
	if door_left: tween.tween_property(door_left, "rotation_degrees:y", -target_deg, 0.45)
	if door_right: tween.tween_property(door_right, "rotation_degrees:y", target_deg, 0.45)
	if hood: tween.tween_property(hood, "rotation_degrees:x", -48.0 if doors_open else 0.0, 0.5)
	for i in range(parsed_doors.size()):
		var d_node := parsed_doors[i]
		if is_instance_valid(d_node):
			tween.tween_property(d_node, "rotation_degrees:y", (-target_deg if i % 2 == 0 else target_deg), 0.45)

func _deform_chassis_vertices(impact_local: Vector3, strength: float) -> void:
	if glb_root == null:
		return
	for mi in glb_root.find_children("*", "MeshInstance3D", true, false):
		if not (mi is MeshInstance3D) or mi.mesh == null:
			continue
		var ln := mi.name.to_lower()
		if "wheel" in ln or "tire" in ln or "glass" in ln:
			continue
		var mdt := MeshDataTool.new()
		if mi.mesh is ArrayMesh and mdt.create_from_surface(mi.mesh, 0) == OK:
			for vi in range(mdt.get_vertex_count()):
				var v := mdt.get_vertex(vi)
				var d := v.distance_to(impact_local)
				if d < 1.65:
					var falloff := (1.0 - d / 1.65)
					var push := (Vector3(0.0, 0.75, 0.0) - v).normalized() * strength * falloff * falloff
					mdt.set_vertex(vi, v + push)
			var arr_mesh := ArrayMesh.new()
			mdt.commit_to_surface(arr_mesh)
			mi.mesh = arr_mesh

func _detach_node_as_debris(part: Node3D) -> void:
	if part == null or not is_instance_valid(part):
		return
	var saved_xform := part.global_transform
	var rb := RigidBody3D.new()
	rb.mass = 18.0
	get_parent().add_child(rb)
	rb.global_transform = saved_xform
	part.reparent(rb, true)
	rb.apply_central_impulse(Vector3(randf_range(-4.0, 4.0), 4.5, randf_range(-4.0, 4.0)))

func apply_impact_damage(force_magnitude: float, impact_local: Vector3 = Vector3(0.0, 0.75, 2.2)) -> void:
	if force_magnitude > 12.0:
		chassis_health = max(0.0, chassis_health - force_magnitude * 0.45)
		_deform_chassis_vertices(impact_local, clampf(force_magnitude * 0.015, 0.05, 0.36))
		if chassis_health < 65.0 and not doors_detached:
			doors_detached = true
			if parsed_doors.size() > 0:
				_detach_node_as_debris(parsed_doors[0])
			if door_left: door_left.rotation_degrees = Vector3(0.0, -82.0, -18.0)
			if door_right: door_right.rotation_degrees = Vector3(0.0, 82.0, 18.0)
		if chassis_health < 52.0 and not bumpers_detached:
			bumpers_detached = true
			if parsed_bumpers.size() > 0:
				_detach_node_as_debris(parsed_bumpers[0])
		if chassis_health < 55.0:
			glass_intact = false
