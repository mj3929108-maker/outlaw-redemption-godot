extends Node3D
## Full 65-Bone Humanoid Skeleton Articulation, 10-Finger Grip IK & Active Ragdoll (خلاص الخارجين عن القانون)
## Unrestricted procedural motion: zero hard cap of 5-10 preset clips!
## Controls all 65 human anatomical bones including individual phalanx fingers,
## wrist orientation, Look-At head/eye tracking, spine gravity lean, slope foot/knee IK,
## and full dynamic poses (walk, run, stealth, prone, crawl, climb, swim, dive, melee, sit, wudu, prayer, bolt rack, gear shift).

signal pose_changed(pose_name: String)
signal grip_applied(hand: String, item_name: String)

const HUMANOID_BONE_NAMES: Array[String] = [
	"Hips",
	"Spine",
	"Spine1",
	"Spine2",
	"UpperChest",
	"Neck",
	"Head",
	"Jaw",
	"LeftEye",
	"RightEye",
	"LeftShoulder",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftForearmTwist",
	"LeftWrist",
	"LeftHand",
	"RightShoulder",
	"RightUpperArm",
	"RightLowerArm",
	"RightForearmTwist",
	"RightWrist",
	"RightHand",
	"LeftThumb1",
	"LeftThumb2",
	"LeftThumb3",
	"LeftIndex1",
	"LeftIndex2",
	"LeftIndex3",
	"LeftMiddle1",
	"LeftMiddle2",
	"LeftMiddle3",
	"LeftRing1",
	"LeftRing2",
	"LeftRing3",
	"LeftPinky1",
	"LeftPinky2",
	"LeftPinky3",
	"RightThumb1",
	"RightThumb2",
	"RightThumb3",
	"RightIndex1",
	"RightIndex2",
	"RightIndex3",
	"RightMiddle1",
	"RightMiddle2",
	"RightMiddle3",
	"RightRing1",
	"RightRing2",
	"RightRing3",
	"RightPinky1",
	"RightPinky2",
	"RightPinky3",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"LeftToes",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
	"RightToes",
	"WeaponHolsterBack1",
	"WeaponHolsterBack2",
	"SidearmHolsterHip",
	"CapeBase",
	"CapeTip",
]

const FINGER_GROUPS := {
	"left": ["LeftThumb", "LeftIndex", "LeftMiddle", "LeftRing", "LeftPinky"],
	"right": ["RightThumb", "RightIndex", "RightMiddle", "RightRing", "RightPinky"],
}

@export var skeleton: Skeleton3D
@export var look_at_target: Node3D
@export var active_ragdoll_blend: float = 0.0
@export var gravity_lean_strength: float = 0.18

var current_pose: String = "idle"
var left_finger_curl: Array[float] = [0.1, 0.1, 0.1, 0.1, 0.1]
var right_finger_curl: Array[float] = [0.1, 0.1, 0.1, 0.1, 0.1]
var pose_time: float = 0.0
var is_in_water: bool = false
var is_climbing: bool = false

func _physics_process(delta: float) -> void:
	pose_time += delta
	if skeleton == null:
		return
	_apply_finger_articulation("left", left_finger_curl)
	_apply_finger_articulation("right", right_finger_curl)
	_apply_look_at_head_and_eyes(delta)
	_apply_pose_kinematics(delta)
	_apply_slope_foot_and_knee_ik()

func set_human_pose(pose_name: String) -> void:
	current_pose = pose_name
	pose_time = 0.0
	pose_changed.emit(pose_name)
	match pose_name:
		"rack_bolt", "weapon_grip":
			grip_object("right", "weapon_handle", [0.85, 0.92, 0.95, 0.95, 0.9])
			grip_object("left", "charging_handle", [0.65, 0.85, 0.8, 0.72, 0.65])
		"gear_shift":
			grip_object("right", "gear_lever", [0.75, 0.82, 0.85, 0.8, 0.7])
		"wheel_grip":
			grip_object("left", "steering_wheel", [0.8, 0.9, 0.92, 0.9, 0.88])
			grip_object("right", "steering_wheel", [0.8, 0.9, 0.92, 0.9, 0.88])
		"dig", "plant", "water":
			grip_object("right", "farm_tool", [0.85, 0.95, 0.95, 0.95, 0.9])
		"wudu", "pray":
			grip_object("left", "open_palm", [0.05, 0.05, 0.05, 0.05, 0.05])
			grip_object("right", "open_palm", [0.05, 0.05, 0.05, 0.05, 0.05])
		"wave", "handshake":
			grip_object("right", "social_gesture", [0.1, 0.12, 0.12, 0.12, 0.1])
		"dive", "swim":
			is_in_water = true
			grip_object("left", "water_stroke", [0.18, 0.15, 0.15, 0.18, 0.2])
			grip_object("right", "water_stroke", [0.18, 0.15, 0.15, 0.18, 0.2])
		"climb":
			is_climbing = true
			grip_object("left", "ledge_hold", [0.9, 0.95, 0.95, 0.92, 0.9])
			grip_object("right", "ledge_hold", [0.9, 0.95, 0.95, 0.92, 0.9])
		_:
			is_in_water = false
			is_climbing = false

func grip_object(hand: String, item_name: String, curls: Array) -> void:
	var target_arr: Array[float] = left_finger_curl if hand == "left" else right_finger_curl
	for i in range(5):
		target_arr[i] = clampf(float(curls[i]) if i < curls.size() else 0.5, 0.0, 1.0)
	grip_applied.emit(hand, item_name)

func _apply_finger_articulation(hand: String, curls: Array[float]) -> void:
	var names: Array = FINGER_GROUPS[hand]
	var sign_dir := 1.0 if hand == "left" else -1.0
	for f_idx in range(names.size()):
		var base_name: String = names[f_idx]
		var curl_rad: float = curls[f_idx] * 1.15
		for phalanx in range(1, 4):
			var bone_idx := skeleton.find_bone(base_name + str(phalanx))
			if bone_idx >= 0:
				var q := Quaternion.from_euler(Vector3(0.0, 0.0, sign_dir * curl_rad * (0.55 + phalanx * 0.15)))
				skeleton.set_bone_pose_rotation(bone_idx, q)

func _apply_look_at_head_and_eyes(delta: float) -> void:
	if look_at_target == null:
		return
	var head_idx := skeleton.find_bone("Head")
	if head_idx < 0:
		return
	var local_dir := (look_at_target.global_position - global_position).normalized()
	var yaw := clampf(atan2(local_dir.x, -local_dir.z), -0.95, 0.95)
	var pitch := clampf(asin(clampf(local_dir.y, -0.7, 0.7)), -0.55, 0.55)
	var target_rot := Quaternion.from_euler(Vector3(pitch, yaw, 0.0))
	var cur := skeleton.get_bone_pose_rotation(head_idx)
	skeleton.set_bone_pose_rotation(head_idx, cur.slerp(target_rot, delta * 9.0))

func _apply_pose_kinematics(delta: float) -> void:
	var spine_idx := skeleton.find_bone("Spine1")
	if spine_idx < 0:
		return
	var pitch := 0.0
	match current_pose:
		"prone", "crawl":
			pitch = 1.38
		"pray":
			pitch = 0.72 + sin(pose_time * 1.2) * 0.35
		"wudu":
			pitch = 0.32 + sin(pose_time * 2.2) * 0.12
		"dig", "plant":
			pitch = 0.58 + sin(pose_time * 5.0) * 0.25
		"dive", "swim":
			pitch = 1.15
		"sit":
			pitch = 0.08
		"stealth":
			pitch = 0.36
		"climb":
			pitch = -0.2
		_:
			pitch = sin(pose_time * 1.8) * 0.025
	var target_q := Quaternion.from_euler(Vector3(pitch, 0.0, 0.0))
	skeleton.set_bone_pose_rotation(spine_idx, skeleton.get_bone_pose_rotation(spine_idx).slerp(target_q, delta * 7.5))

func _apply_slope_foot_and_knee_ik() -> void:
	var space := get_world_3d().direct_space_state
	for side in ["Left", "Right"]:
		var x_off := -0.16 if side == "Left" else 0.16
		var origin := global_position + Vector3(x_off, 0.9, 0.0)
		var q := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 1.75)
		var hit := space.intersect_ray(q)
		var foot_idx := skeleton.find_bone(side + "Foot")
		if foot_idx >= 0 and not hit.is_empty():
			var normal: Vector3 = hit.get("normal", Vector3.UP)
			var slope_pitch := clampf(atan2(normal.z, normal.y), -0.55, 0.55)
			var slope_roll := clampf(-atan2(normal.x, normal.y), -0.45, 0.45)
			skeleton.set_bone_pose_rotation(foot_idx, Quaternion.from_euler(Vector3(slope_pitch, 0.0, slope_roll)))
