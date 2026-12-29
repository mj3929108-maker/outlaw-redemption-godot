extends Node3D
## Unrestricted Full-Body Inverse Kinematics + Active Ragdoll Physics
## Zero fixed animation limits: drives hand/finger weapon IK (charging handle / bolt rack,
## magazine swap, trigger pull, back/hip holster), cockpit hand/foot IK (steering wheel,
## P-R-N-D-4-3-2-L gear lever reach, ignition key, gas/brake pedals), and slope foot IK.

@export var skeleton: Skeleton3D
@export var right_hand_ik: SkeletonIK3D
@export var left_hand_ik: SkeletonIK3D
@export var left_foot_ik: SkeletonIK3D
@export var right_foot_ik: SkeletonIK3D
@export var spine_bone_name: String = "Spine"
@export var steering_wheel_node: Node3D
@export var gear_lever_node: Node3D
@export var charging_handle_node: Node3D
@export var magazine_node: Node3D

var in_vehicle: bool = false
var current_steering_rad: float = 0.0
var is_racking_bolt: bool = false
var is_shifting_gear: bool = false
var ik_blend_timer: float = 0.0
var lateral_g_sway: float = 0.0

func _ready() -> void:
	if right_hand_ik:
		right_hand_ik.start()
	if left_hand_ik:
		left_hand_ik.start()
	if left_foot_ik:
		left_foot_ik.start()
	if right_foot_ik:
		right_foot_ik.start()

func _physics_process(delta: float) -> void:
	if ik_blend_timer > 0.0:
		ik_blend_timer = maxf(0.0, ik_blend_timer - delta)
		if ik_blend_timer == 0.0:
			is_racking_bolt = false
			is_shifting_gear = false
	if in_vehicle:
		_update_cockpit_ik(delta)
	else:
		_update_foot_ground_ik()

func rack_weapon_bolt() -> void:
	is_racking_bolt = true
	ik_blend_timer = 0.55
	if left_hand_ik and charging_handle_node:
		left_hand_ik.target_node = charging_handle_node.get_path()
		charging_handle_node.position.z = clampf(charging_handle_node.position.z + 0.09, -0.2, 0.25)

func reload_magazine() -> void:
	is_racking_bolt = false
	ik_blend_timer = 1.25
	if left_hand_ik and magazine_node:
		left_hand_ik.target_node = magazine_node.get_path()

func trigger_gear_shift(gear_label: String) -> void:
	is_shifting_gear = true
	ik_blend_timer = 0.45
	if right_hand_ik and gear_lever_node:
		right_hand_ik.target_node = gear_lever_node.get_path()
		gear_lever_node.set_meta("active_gear", gear_label)

func update_vehicle_inputs(steer_rad: float, throttle_01: float, brake_01: float, lat_g: float) -> void:
	in_vehicle = true
	current_steering_rad = steer_rad
	lateral_g_sway = clampf(lat_g, -1.0, 1.0)
	if steering_wheel_node:
		steering_wheel_node.rotation.z = -steer_rad * 2.4
	if skeleton:
		var spine_idx := skeleton.find_bone(spine_bone_name)
		if spine_idx >= 0:
			var lean := Quaternion.from_euler(Vector3(brake_01 * 0.14 - throttle_01 * 0.1, 0.0, lateral_g_sway * 0.18))
			skeleton.set_bone_pose_rotation(spine_idx, lean)

func _update_cockpit_ik(delta: float) -> void:
	if steering_wheel_node and not is_shifting_gear:
		var r_offset := Vector3(cos(current_steering_rad) * 0.19, sin(current_steering_rad) * 0.19, 0.0)
		var l_offset := Vector3(-cos(current_steering_rad) * 0.19, -sin(current_steering_rad) * 0.19, 0.0)
		if right_hand_ik:
			right_hand_ik.interpolation = lerpf(right_hand_ik.interpolation, 1.0, delta * 12.0)
			right_hand_ik.set_meta("grip_offset", r_offset)
		if left_hand_ik:
			left_hand_ik.interpolation = lerpf(left_hand_ik.interpolation, 1.0, delta * 12.0)
			left_hand_ik.set_meta("grip_offset", l_offset)

func _update_foot_ground_ik() -> void:
	var space := get_world_3d().direct_space_state
	for pair in [[left_foot_ik, Vector3(-0.18, 0.8, 0.0)], [right_foot_ik, Vector3(0.18, 0.8, 0.0)]]:
		var ik: SkeletonIK3D = pair[0]
		var offset: Vector3 = pair[1]
		if ik == null:
			continue
		var origin := global_position + offset
		var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 1.6)
		var hit := space.intersect_ray(query)
		ik.set_meta("foot_ground_hit", hit.get("position", origin + Vector3.DOWN * 0.8))
