extends Node

# System: Ragdoll Skeletal Blending
# Purpose: Handles smooth transition between AnimationPlayer states and Physical Skeleton simulation
# for realistic falls from horses in Outlaw Redemption.

@export_group("Configuration")
@export var skeleton: Skeleton3D
@export var physical_bone_simulator: PhysicalSkeleton3D
@export var blend_speed: float = 5.0
@export var hit_impulse_force: float = 12.0

var is_ragdoll_active: bool = false
var blend_weight: float = 0.0

func _ready() -> void:
	if not skeleton or not physical_bone_simulator:
		push_error("RagdollSystem: Missing Skeleton or PhysicalSkeleton3D references.")
		return
	
	physical_bone_simulator.active = false
	set_process(true)

func _process(delta: float) -> void:
	if is_ragdoll_active:
		blend_weight = lerp(blend_weight, 1.0, delta * blend_speed)
	else:
		blend_weight = lerp(blend_weight, 0.0, delta * blend_speed)
	
	_apply_skeletal_blending()

func enable_ragdoll(impulse_direction: Vector3 = Vector3.ZERO) -> void:
	if is_ragdoll_active: return
	
	is_ragdoll_active = true
	physical_bone_simulator.active = true
	physical_bone_simulator.physical_bones_start_simulation()
	
	if impulse_direction != Vector3.ZERO:
		# Apply initial physics push to the pelvis or root bone
		var root_bone = physical_bone_simulator.get_child(0) as PhysicalBone3D
		if root_bone:
			root_bone.apply_central_impulse(impulse_direction * hit_impulse_force)

func disable_ragdoll() -> void:
	if not is_ragdoll_active: return
	
	is_ragdoll_active = false
	physical_bone_simulator.physical_bones_stop_simulation()
	physical_bone_simulator.active = false
	
	# Reset bone poses to animation poses smoothly
	for i in range(skeleton.get_bone_count()):
		skeleton.set_bone_pose_position(i, Vector3.ZERO)
		skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)

func _apply_skeletal_blending() -> void:
	if blend_weight <= 0.01 and not is_ragdoll_active:
		return

	for i in range(skeleton.get_bone_count()):
		var bone_name = skeleton.get_bone_name(i)
		var physical_bone = physical_bone_simulator.get_node_or_null(bone_name)
		
		if physical_bone and physical_bone is PhysicalBone3D:
			var target_transform = physical_bone.get_transform()
			var current_pose = skeleton.get_bone_global_pose(i)
			
			# Slerp the global pose to match the physics bone
			var blended_transform = current_pose.interpolate_with(target_transform, blend_weight)
			skeleton.set_bone_global_pose_override(i, blended_transform, 1.0, true)

func apply_explosion_force(origin: Vector3, force: float) -> void:
	enable_ragdoll()
	for child in physical_bone_simulator.get_children():
		if child is PhysicalBone3D:
			var dir = (child.global_position - origin).normalized()
			child.apply_impulse(dir * force)
