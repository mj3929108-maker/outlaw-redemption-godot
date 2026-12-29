extends Node3D
## Visual Studio Synchronized SkeletonIK3D & Weapon Holster Controller (خلاص الخارجين عن القانون)
## Auto-generated from OmniGame Visual SkeletonIK3D & Pose Studio.

@export var ik_enabled: bool = true
@export_range(0.0, 1.0) var ik_interpolation: float = 0.92
@export var max_iterations: int = 4
@export var use_magnet: bool = true
@export_range(0.0, 1.0) var head_look_weight: float = 0.78
@export var spine_bend_deg: float = 0.0
@export var crouch_height_offset: float = 0.00
@export var default_animation: String = "aim_rifle"
@export var playback_speed: float = 1.00

@onready var left_foot_ik: SkeletonIK3D = get_node_or_null("../VisualRig/Skeleton3D/LeftFootIK")
@onready var right_foot_ik: SkeletonIK3D = get_node_or_null("../VisualRig/Skeleton3D/RightFootIK")
@onready var holster_primary: BoneAttachment3D = get_node_or_null("../VisualRig/Skeleton3D/HolsterPrimaryBack")
@onready var holster_secondary: BoneAttachment3D = get_node_or_null("../VisualRig/Skeleton3D/HolsterSecondaryBack")
@onready var holster_hip: BoneAttachment3D = get_node_or_null("../VisualRig/Skeleton3D/HolsterSidearmHip")
@onready var hand_mount: BoneAttachment3D = get_node_or_null("../VisualRig/Skeleton3D/RightHandWeaponMount")

func _ready() -> void:
	apply_ik_and_weapon_offsets()

func apply_ik_and_weapon_offsets() -> void:
	for ik in [left_foot_ik, right_foot_ik]:
		if ik != null:
			ik.interpolation = ik_interpolation if ik_enabled else 0.0
			ik.max_iterations = max_iterations
			ik.use_magnet = use_magnet
			if ik_enabled:
				ik.start()
			else:
				ik.stop()

	_apply_slot_transform(holster_primary, Vector3(-0.080, 0.240, 0.210), Vector3(0.000, 0.000, -34.000), 1.00)
	_apply_slot_transform(holster_secondary, Vector3(0.110, 0.220, 0.210), Vector3(0.000, 0.000, 32.000), 0.95)
	_apply_slot_transform(holster_hip, Vector3(0.240, -0.060, 0.040), Vector3(-18.000, 0.000, 0.000), 0.88)
	_apply_slot_transform(hand_mount, Vector3(0.020, -0.030, -0.220), Vector3(6.000, 0.000, 0.000), 1.00)

func _apply_slot_transform(node: Node3D, pos: Vector3, rot_deg: Vector3, scl: float) -> void:
	if node == null:
		return
	node.position = pos
	node.rotation_degrees = rot_deg
	node.scale = Vector3.ONE * scl
