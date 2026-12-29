extends CharacterBody3D
## RDR2-Class Quadruped / Horse & Animal Rigging Controller
## Procedural walk/trot/gallop gaits, jump arc, neck/head balance & tail sway.

enum Gait { IDLE, WALK, TROT, GALLOP, JUMP }

@export var walk_speed: float = 2.6
@export var trot_speed: float = 6.2
@export var gallop_speed: float = 13.5
@export var jump_velocity: float = 7.2
@export var turn_speed: float = 2.8

var gait: Gait = Gait.IDLE
var phase: float = 0.0
var leg_bones: Dictionary = {}
var neck_bone: int = -1
var tail_bone: int = -1
var _skel: Skeleton3D = null

func _ready() -> void:
	_skel = find_child("Skeleton3D", true, false) as Skeleton3D
	if _skel != null:
		for i in range(_skel.get_bone_count()):
			var n := _skel.get_bone_name(i).to_lower()
			if "neck" in n and neck_bone < 0:
				neck_bone = i
			elif "tail" in n and tail_bone < 0:
				tail_bone = i
			elif "leg" in n or "thigh" in n or "hoof" in n:
				leg_bones[n] = i

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	var fwd := Input.get_axis("move_back", "move_forward")
	var steer := Input.get_axis("move_right", "move_left")
	rotation.y += steer * turn_speed * delta
	var target_spd := 0.0
	if absf(fwd) > 0.05:
		if Input.is_action_pressed("sprint"):
			gait = Gait.GALLOP
			target_spd = gallop_speed
		elif absf(fwd) > 0.65:
			gait = Gait.TROT
			target_spd = trot_speed
		else:
			gait = Gait.WALK
			target_spd = walk_speed
	else:
		gait = Gait.IDLE
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		gait = Gait.JUMP
	var dir := -global_transform.basis.z * fwd
	velocity.x = lerpf(velocity.x, dir.x * target_spd, delta * 6.0)
	velocity.z = lerpf(velocity.z, dir.z * target_spd, delta * 6.0)
	move_and_slide()
	_animate_quadruped(delta, target_spd)

func _animate_quadruped(delta: float, spd: float) -> void:
	var rate := 2.0 if gait == Gait.IDLE else (5.0 if gait == Gait.WALK else (8.5 if gait == Gait.TROT else 13.0))
	phase += delta * rate
	if _skel == null:
		return
	var amp := 0.0 if gait == Gait.IDLE else clampf(spd * 0.045, 0.15, 0.72)
	var idx := 0
	for k in leg_bones.keys():
		var bi: int = leg_bones[k]
		var offset := float(idx) * (PI * 0.5 if gait == Gait.WALK else PI)
		_skel.set_bone_pose_rotation(bi, Quaternion.from_euler(Vector3(sin(phase + offset) * amp, 0.0, 0.0)))
		idx += 1
	if neck_bone >= 0:
		_skel.set_bone_pose_rotation(neck_bone, Quaternion.from_euler(Vector3(sin(phase) * amp * 0.28, 0.0, 0.0)))
	if tail_bone >= 0:
		_skel.set_bone_pose_rotation(tail_bone, Quaternion.from_euler(Vector3(0.0, sin(phase * 0.9) * 0.28, 0.0)))
