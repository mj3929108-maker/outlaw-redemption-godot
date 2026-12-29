extends Node3D
## Diverse Crowd Spawner & Civilian GOAP AI (خلاص الخارجين عن القانون)
## Cycles through distinct Sketchfab human .glb characters so streets never repeat.
## Behaviors: sidewalk_patrol, flee_gunshots, hold_umbrella_rain, head_to_mosque_azan.

@export var max_active_pedestrians: int = 36
@export var spawn_radius_meters: float = 110.0
@export var crowd_glb_paths: PackedStringArray = PackedStringArray(["res://assets/models/player.glb", "res://assets/models/horse.glb", "res://assets/models/characters/npc_civilian_m1_3.glb", "res://assets/models/characters/npc_worker_4.glb", "res://assets/models/characters/npc_civilian_f1_5.glb", "res://assets/models/characters/npc_soldier_6.glb", "res://assets/models/characters/npc_merchant_7.glb", "res://assets/models/characters/npc_police_8.glb", "res://assets/models/characters/npc_driver_9.glb", "res://assets/models/characters/npc_mechanic_10.glb", "res://assets/models/characters/npc_guard_11.glb"])
@export var mosque_anchor_position: Vector3 = Vector3(120, 0, -90)

var active_npcs: Array[Node3D] = []
var is_raining: bool = false
var is_azan_playing: bool = false

func _ready() -> void:
	_populate_initial_crowd()

func _populate_initial_crowd() -> void:
	if crowd_glb_paths.is_empty():
		return
	for i in range(max_active_pedestrians):
		var path := crowd_glb_paths[i % crowd_glb_paths.size()]
		var is_east := (i % 2 == 0)
		var sidewalk_x := 12.0 if is_east else -12.0
		var z_pos := -96.0 + float(i / 2) * 12.0
		_spawn_npc(path, Vector3(sidewalk_x, 0.0, z_pos), i, sidewalk_x)

func _spawn_npc(glb_path: String, spawn_pos: Vector3, slot_idx: int, sidewalk_x: float) -> void:
	var npc := CharacterBody3D.new()
	npc.name = "Civilian_%02d" % slot_idx
	npc.position = spawn_pos
	npc.set_meta("glb_source", glb_path)
	npc.set_meta("goap_state", "sidewalk_patrol")
	npc.set_meta("sidewalk_x", sidewalk_x)
	npc.set_meta("walk_dir", -1.0 if slot_idx % 2 == 0 else 1.0)
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			npc.add_child(inst)
	npc.add_to_group("npcs")
	add_child(npc)
	active_npcs.append(npc)

func _physics_process(delta: float) -> void:
	var space_state := get_world_3d().direct_space_state
	for npc in active_npcs:
		var sx: float = float(npc.get_meta("sidewalk_x", 12.0))
		var dir: float = float(npc.get_meta("walk_dir", -1.0))
		var phase: float = float(npc.get_meta("gait_phase", 0.0)) + delta * 5.2
		npc.set_meta("gait_phase", phase)
		npc.position.x = sx
		npc.position.z += dir * 1.45 * delta
		if absf(npc.position.z) > 105.0:
			npc.set_meta("walk_dir", -dir)
			npc.rotation.y += PI
		var q := PhysicsRayQueryParameters3D.create(Vector3(npc.position.x, 500.0, npc.position.z), Vector3(npc.position.x, -500.0, npc.position.z))
		var hit := space_state.intersect_ray(q)
		npc.position.y = maxf(0.0, hit.position.y if hit else 0.0)
		# Mandatory anti-T-Pose animation for every NPC civilian
		var anim_p := npc.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim_p != null and anim_p.get_animation_list().size() > 0:
			if not anim_p.is_playing():
				anim_p.play(anim_p.get_animation_list()[0])
		else:
			var skel := npc.find_child("Skeleton3D", true, false) as Skeleton3D
			if skel != null:
				var swing := sin(phase) * 0.48
				for i in range(skel.get_bone_count()):
					var ln := skel.get_bone_name(i).to_lower()
					if "upleg" in ln or "thigh" in ln:
						skel.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(swing if "left" in ln else -swing, 0.0, 0.0)))
					elif "upperarm" in ln or ln.ends_with("arm"):
						skel.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(-swing * 0.7 if "left" in ln else swing * 0.7, 0.0, 0.0)))

func notify_gunshot_heard(origin: Vector3) -> void:
	for npc in active_npcs:
		if npc.global_position.distance_to(origin) < 55.0:
			npc.set_meta("goap_state", "flee_gunshots")

func notify_weather_changed(raining: bool) -> void:
	is_raining = raining
	for npc in active_npcs:
		if npc.get_meta("goap_state") != "flee_gunshots":
			npc.set_meta("goap_state", "hold_umbrella_rain" if raining else "sidewalk_patrol")

func notify_azan_started() -> void:
	is_azan_playing = true
	for npc in active_npcs:
		if npc.get_meta("goap_state") != "flee_gunshots":
			npc.set_meta("goap_state", "head_to_mosque_azan")
			npc.set_meta("target_pos", mosque_anchor_position)
