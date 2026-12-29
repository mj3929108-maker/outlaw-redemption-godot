extends CharacterBody3D

class_name HorseAdvancedLocomotion

@export_group("Movement Settings")
@export var walk_speed: float = 4.0
@export var trot_speed: float = 8.0
@export var gallop_speed: float = 16.0
@export var acceleration: float = 5.0
@export var turn_speed: float = 3.5
@export var jump_force: float = 7.0

@export_group("IK & Terrain")
@export var step_height: float = 0.5
@export var max_slope_angle: float = 45.0

var current_gait: float = 0.0
var target_speed: float = 0.0
var is_swimming: bool = false
var alignment_rotation: Quaternion = Quaternion.IDENTITY

@onready var anim_tree: AnimationTree = $AnimationTree
@onready var raycast_front: RayCast3D = $RayCastFront
@onready var raycast_back: RayCast3D = $RayCastBack

func _physics_process(delta: float) -> void:
	apply_gravity(delta)
	handle_input(delta)
	align_with_terrain(delta)
	move_and_slide()
	update_animations(delta)

func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * delta

func handle_input(delta: float) -> void:
	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction = (transform.basis * Vector3(0, 0, input_dir.y)).normalized()
	
	if Input.is_action_pressed("sprint"):
		target_speed = gallop_speed
	elif input_dir.y != 0:
		target_speed = trot_speed
	else:
		target_speed = 0.0
	
	velocity.x = lerp(velocity.x, direction.x * target_speed, acceleration * delta)
	velocity.z = lerp(velocity.z, direction.z * target_speed, acceleration * delta)
	
	if input_dir.x != 0:
		rotate_y(-input_dir.x * turn_speed * delta)
	
	if is_on_floor() and Input.is_action_just_pressed("ui_accept"):
		velocity.y = jump_force

func align_with_terrain(delta: float) -> void:
	if raycast_front.is_colliding() and raycast_back.is_colliding():
		var p1 = raycast_front.get_collision_point()
		var p2 = raycast_back.get_collision_point()
		var normal = (p1 - p2).cross(transform.basis.x).normalized()
		
		var target_basis = Basis()
		target_basis.y = normal
		target_basis.x = transform.basis.z.cross(normal).normalized()
		target_basis.z = target_basis.x.cross(normal).normalized()
		
		global_transform.basis = global_transform.basis.slerp(target_basis, 10.0 * delta)

func update_animations(delta: float) -> void:
	current_gait = lerp(current_gait, velocity.length(), delta * 2.0)
	anim_tree.set("parameters/gait_speed/blend_amount", current_gait / gallop_speed)
	anim_tree.set("parameters/is_jumping/transition_request", "true" if not is_on_floor() else "false")