extends CharacterBody3D
## Player Controller - GDScript 2.0
## SkeletonIK3D foot placement, animation state machine, weapon holstering (back & hip).

enum Posture { IDLE, WALK, SPRINT, CROUCH, PRONE, CLIMB, SWIM, IN_VEHICLE, ABLUTION, PRAYER }

@export var move_speed: float = 4.50
@export var sprint_speed: float = 7.50
@export var jump_velocity: float = 4.6
@export var gravity: float = 9.81
@export var enable_weapons: bool = false
@export var enable_prayer_anims: bool = false

@onready var left_foot_ik: SkeletonIK3D = $VisualRig/Skeleton3D/LeftFootIK
@onready var right_foot_ik: SkeletonIK3D = $VisualRig/Skeleton3D/RightFootIK
@onready var holster_primary: BoneAttachment3D = $VisualRig/Skeleton3D/HolsterPrimaryBack
@onready var holster_secondary: BoneAttachment3D = $VisualRig/Skeleton3D/HolsterSecondaryBack
@onready var holster_hip: BoneAttachment3D = $VisualRig/Skeleton3D/HolsterSidearmHip
@onready var hand_mount: BoneAttachment3D = $VisualRig/Skeleton3D/RightHandWeaponMount
@onready var visual_rig: Node3D = $VisualRig
@onready var body_placeholder: Node3D = get_node_or_null("VisualRig/BodyMesh")

@export var hero_glb_path: String = "res://assets/models/player_hero.glb"

var current_posture: Posture = Posture.IDLE
var active_weapon_slot: int = 0
var recoil_pitch: float = 0.0
var is_scoped: bool = false

func _ready() -> void:
	_mount_real_hero_glb()
	if left_foot_ik:
		left_foot_ik.start()
	if right_foot_ik:
		right_foot_ik.start()
	_update_weapon_holsters()

func _load_scene_res_or_gltf(res_path: String) -> Node3D:
	if res_path.is_empty():
		return null
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed != null:
			return packed.instantiate() as Node3D
	if FileAccess.file_exists(res_path):
		var bytes := FileAccess.get_file_as_bytes(res_path)
		if bytes.size() > 64:
			var gltf := GLTFDocument.new()
			var state := GLTFState.new()
			if gltf.append_from_buffer(bytes, res_path.get_base_dir() + "/", state) == OK:
				var gen := gltf.generate_scene(state)
				if gen is Node3D:
					return gen as Node3D
	return null

func _mount_real_hero_glb() -> void:
	if visual_rig != null and visual_rig.find_children("*", "MeshInstance3D", true, false).size() > 0:
		return
	var candidates := [hero_glb_path, "res://assets/models/player_hero.glb"]
	var session := get_node_or_null("/root/GameSession")
	if session != null:
		var sp := str(session.get("selected_character_path"))
		if not sp.is_empty():
			candidates.push_front(sp)
	for p in candidates:
		var inst := _load_scene_res_or_gltf(p)
		if inst != null:
			visual_rig.add_child(inst)
			if body_placeholder:
				body_placeholder.visible = false
			return

func _physics_process(delta: float) -> void:
	_update_embedded_or_procedural_gait(delta)
	if Input.is_action_just_pressed("enter_exit_vehicle"):
		_toggle_nearest_vehicle()
	if Input.is_action_just_pressed("switch_vehicle"):
		_switch_to_next_vehicle()
	if Input.is_action_just_pressed("camera_switch"):
		_interior_cam_active = not _interior_cam_active
	if Input.is_action_just_pressed("toggle_slowmo"):
		Engine.time_scale = 0.25 if Engine.time_scale > 0.5 else 1.0
	if current_posture == Posture.IN_VEHICLE:
		_follow_chase_camera(delta, true)
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_vec.x, 0, input_vec.y)).normalized()
	var active_speed := sprint_speed if Input.is_action_pressed("sprint") else move_speed

	if direction != Vector3.ZERO:
		velocity.x = direction.x * active_speed
		velocity.z = direction.z * active_speed
		current_posture = Posture.SPRINT if active_speed == sprint_speed else Posture.WALK
	else:
		velocity.x = move_toward(velocity.x, 0.0, active_speed * delta * 6.0)
		velocity.z = move_toward(velocity.z, 0.0, active_speed * delta * 6.0)
		current_posture = Posture.IDLE

	if global_position.y < 0.0:
		global_position.y = 0.0
		velocity.y = 0.0

	if Input.is_action_just_pressed("crouch"):
		current_posture = Posture.CROUCH if current_posture != Posture.CROUCH else Posture.IDLE
	if enable_weapons and Input.is_action_just_pressed("swap_weapon"):
		active_weapon_slot = (active_weapon_slot + 1) % 3
		_update_weapon_holsters()
	if enable_weapons and Input.is_action_just_pressed("shoot"):
		_fire_weapon()

	recoil_pitch = lerpf(recoil_pitch, 0.0, delta * 8.5)
	_align_foot_ik_to_terrain()
	move_and_slide()
	_follow_chase_camera(delta, false)

var _gait_phase: float = 0.0
var _active_vehicle_ref: Node3D = null
var _active_vehicle_idx: int = 0
var _interior_cam_active: bool = false
var _mapped_bones: Dictionary = {}

func _update_embedded_or_procedural_gait(delta: float) -> void:
	var anim_player := find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player != null:
		var chosen := ""
		for a_name in anim_player.get_animation_list():
			var ln := a_name.to_lower()
			var anim := anim_player.get_animation(a_name)
			if anim == null or anim.length < 0.2:
				continue
			if "tpose" in ln or "t-pose" in ln or "apose" in ln or "bind" in ln or "rest" in ln:
				continue
			if current_posture == Posture.SPRINT and ("run" in ln or "sprint" in ln):
				chosen = a_name
				break
			if current_posture == Posture.WALK and "walk" in ln:
				chosen = a_name
				break
			if current_posture == Posture.IDLE and "idle" in ln:
				chosen = a_name
		if not chosen.is_empty():
			if anim_player.current_animation != chosen:
				anim_player.play(chosen)
			return
	_update_procedural_gait(delta)

func _update_procedural_gait(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var is_driving := (current_posture == Posture.IN_VEHICLE)
	var is_airborne := (not is_driving and not is_on_floor())
	var rate := 11.0 if current_posture == Posture.SPRINT else 7.2
	_gait_phase += delta * maxf(1.6, spd) * rate * 0.26
	var skel := find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return
	if _mapped_bones.is_empty():
		var aligner := get_tree().get_first_node_in_group("glb_auto_aligner")
		if aligner != null and aligner.has_method("parse_and_rig_character"):
			_mapped_bones = aligner.parse_and_rig_character(self)
		else:
			for bi in range(skel.get_bone_count()):
				var bl := skel.get_bone_name(bi).to_lower()
				if not _mapped_bones.has("spine") and ("spine" in bl or "hips" in bl or "pelvis" in bl):
					_mapped_bones["spine"] = bi
				elif not _mapped_bones.has("left_leg") and ("left" in bl or "_l" in bl) and ("upleg" in bl or "thigh" in bl):
					_mapped_bones["left_leg"] = bi
				elif not _mapped_bones.has("right_leg") and ("right" in bl or "_r" in bl) and ("upleg" in bl or "thigh" in bl):
					_mapped_bones["right_leg"] = bi
				elif not _mapped_bones.has("left_knee") and ("left" in bl or "_l" in bl) and ("calf" in bl or "shin" in bl or "knee" in bl or bl.ends_with("leftleg")):
					_mapped_bones["left_knee"] = bi
				elif not _mapped_bones.has("right_knee") and ("right" in bl or "_r" in bl) and ("calf" in bl or "shin" in bl or "knee" in bl or bl.ends_with("rightleg")):
					_mapped_bones["right_knee"] = bi
				elif not _mapped_bones.has("left_forearm") and ("left" in bl or "_l" in bl) and ("forearm" in bl or "lowerarm" in bl):
					_mapped_bones["left_forearm"] = bi
				elif not _mapped_bones.has("right_forearm") and ("right" in bl or "_r" in bl) and ("forearm" in bl or "lowerarm" in bl):
					_mapped_bones["right_forearm"] = bi
				elif not _mapped_bones.has("left_arm") and ("left" in bl or "_l" in bl) and ("upperarm" in bl or "arm" in bl):
					_mapped_bones["left_arm"] = bi
				elif not _mapped_bones.has("right_arm") and ("right" in bl or "_r" in bl) and ("upperarm" in bl or "arm" in bl):
					_mapped_bones["right_arm"] = bi
	var swing := sin(_gait_phase) * clampf(spd * 0.12, 0.0, 0.62)
	var breath := sin(_gait_phase * 0.35) * 0.03
	var poses := {
		"left_leg": -1.45 if is_driving else (-0.56 if is_airborne else swing),
		"right_leg": -1.45 if is_driving else (0.36 if is_airborne else -swing),
		"left_knee": 1.52 if is_driving else (0.9 if is_airborne else maxf(0.05, -swing * 0.85)),
		"right_knee": 1.52 if is_driving else (0.62 if is_airborne else maxf(0.05, swing * 0.85)),
		"left_arm": -1.06 if is_driving else (-0.65 if is_airborne else -swing * 0.78),
		"right_arm": -1.06 if is_driving else (-0.65 if is_airborne else swing * 0.78),
		"left_forearm": -0.52 if is_driving else (-0.75 if is_airborne else -0.24 - absf(swing) * 0.25),
		"right_forearm": -0.52 if is_driving else (-0.75 if is_airborne else -0.24 - absf(swing) * 0.25),
		"spine": 0.05 if is_driving else ((0.16 if current_posture == Posture.SPRINT else 0.04) + breath),
	}
	for slot in poses.keys():
		var b_idx: int = int(_mapped_bones.get(slot, -1))
		if b_idx >= 0:
			skel.set_bone_pose_rotation(b_idx, Quaternion.from_euler(Vector3(poses[slot], 0.0, 0.0)))

func _toggle_nearest_vehicle() -> void:
	if current_posture == Posture.IN_VEHICLE:
		current_posture = Posture.IDLE
		_active_vehicle_ref = null
		_interior_cam_active = false
		return
	var vehicles := get_tree().get_nodes_in_group("vehicles")
	var best: Node3D = null
	var best_dist := 7.5
	for v in vehicles:
		if v is Node3D:
			var d := global_position.distance_to(v.global_position)
			if d < best_dist:
				best_dist = d
				best = v
	if best != null:
		_active_vehicle_ref = best
		current_posture = Posture.IN_VEHICLE

func _switch_to_next_vehicle() -> void:
	var vehicles := get_tree().get_nodes_in_group("vehicles")
	if vehicles.is_empty():
		return
	_active_vehicle_idx = (_active_vehicle_idx + 1) % vehicles.size()
	var next_v := vehicles[_active_vehicle_idx] as Node3D
	if next_v != null:
		_active_vehicle_ref = next_v
		current_posture = Posture.IN_VEHICLE

func _follow_chase_camera(delta: float, is_driving: bool) -> void:
	if is_driving and _interior_cam_active and _active_vehicle_ref != null:
		var inner_cam := _active_vehicle_ref.find_child("InteriorCamera", true, false) as Camera3D
		if inner_cam != null:
			inner_cam.current = true
			return
	var cam := get_viewport().get_camera_3d()
	var target: Node3D = _active_vehicle_ref if (is_driving and _active_vehicle_ref != null) else self
	if cam == null or target == null:
		return
	var dist := 7.0 if is_driving else 5.0
	var height := 2.5 if is_driving else 2.0
	var desired := target.global_position + target.global_transform.basis.z * dist + Vector3(0.0, height, 0.0)
	cam.global_position = cam.global_position.lerp(desired, clampf(delta * 8.0, 0.0, 1.0))
	cam.look_at(target.global_position + Vector3(0.0, 1.25, 0.0), Vector3.UP)

func _align_foot_ik_to_terrain() -> void:
	var space_state := get_world_3d().direct_space_state
	for offset_x in [-0.18, 0.18]:
		var from := Vector3(global_position.x + offset_x, 500.0, global_position.z)
		var to := Vector3(global_position.x + offset_x, -500.0, global_position.z)
		var query := PhysicsRayQueryParameters3D.create(from, to)
		query.exclude = [self]
		var hit := space_state.intersect_ray(query)
		var ground_pt: Vector3 = hit.position if hit else Vector3(from.x, 0.0, from.z)
		var marker_path := "IKTargets/LeftFootTarget" if offset_x < 0.0 else "IKTargets/RightFootTarget"
		if has_node(marker_path):
			get_node(marker_path).global_position = ground_pt

func _update_weapon_holsters() -> void:
	if not enable_weapons:
		return
	# Physically mounts unused weapons on back (primary/secondary) or hip (sidearm).
	holster_primary.visible = (active_weapon_slot != 0)
	holster_secondary.visible = (active_weapon_slot != 1)
	holster_hip.visible = (active_weapon_slot != 2)
	hand_mount.visible = true

func _fire_weapon() -> void:
	recoil_pitch += 1.50 * 0.035
	is_scoped = Input.is_action_pressed("scope")

func perform_prayer_sequence() -> void:
	if enable_prayer_anims:
		current_posture = Posture.ABLUTION
		await get_tree().create_timer(3.0).timeout
		current_posture = Posture.PRAYER
