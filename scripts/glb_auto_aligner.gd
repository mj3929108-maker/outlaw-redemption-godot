extends Node3D
## GLB Auto-Aligner & BoundingBox Grounding (Anti-Cube Protocol)
## Computes merged AABB of imported real Sketchfab .glb meshes,
## scales to target real-world height, aligns forward axis to -Z,
## grounds bottom edge to Y = 0.0, and attaches real collision shapes.

@export var target_height_meters: float = 1.75
@export var forward_yaw_degrees: float = 0.0
@export var auto_generate_collision: bool = true

func _ready() -> void:
	add_to_group("glb_auto_aligner")

func load_and_mount_glb(
	parent_node: Node3D,
	glb_path: String,
	desired_height: float = 1.75,
	hide_placeholders: Array = []
) -> Node3D:
	if parent_node == null or glb_path.is_empty():
		return null
	if not ResourceLoader.exists(glb_path):
		return null
	var packed := load(glb_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return null
	target_height_meters = desired_height
	parent_node.add_child(inst)
	align_instance(inst)
	for placeholder in hide_placeholders:
		if placeholder is Node3D:
			placeholder.visible = false
	return inst

func align_instance(model_root: Node3D) -> void:
	if model_root == null:
		return
	model_root.rotation_degrees.y = forward_yaw_degrees
	var aabb := _compute_merged_aabb(model_root)
	if aabb.size.y > 0.001:
		var scale_factor := target_height_meters / aabb.size.y
		model_root.scale = Vector3.ONE * scale_factor
		aabb = _compute_merged_aabb(model_root)
	# Snap lowest vertex exactly to Y = 0.0
	model_root.position.y -= aabb.position.y
	if auto_generate_collision:
		_attach_mesh_collision(model_root)

func align_map_instance(map_root: Node3D) -> void:
	if map_root == null:
		return
	# 1. Detect upside-down map geometry via average surface normal Y and flip upright if inverted
	if _is_map_inverted(map_root):
		map_root.rotation.x += PI
	# 2. Compute merged AABB across all meshes and bring road/ground baseline strictly to Y = 0.0
	var aabb := _compute_merged_aabb(map_root)
	map_root.position.y -= aabb.position.y
	# 3. Attach full trimesh collision on the imported map itself
	_attach_mesh_collision(map_root)
	# 4. Raycast Y = 500 -> Y = -500 across imported map surface to refine road level to Y = 0.0
	var space_state := map_root.get_world_3d().direct_space_state
	var ys: Array[float] = []
	for gx in range(-2, 3):
		for gz in range(-2, 3):
			var px := float(gx) * 20.0
			var pz := float(gz) * 20.0
			var q := PhysicsRayQueryParameters3D.create(Vector3(px, 500.0, pz), Vector3(px, -500.0, pz))
			var hit := space_state.intersect_ray(q)
			if hit:
				ys.append(hit.position.y)
	if ys.size() >= 3:
		ys.sort()
		var baseline_y: float = ys[int(ys.size() * 0.3)]
		map_root.position.y -= baseline_y

func snap_node_to_map(node: Node3D) -> void:
	if node == null:
		return
	var space_state := node.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(node.global_position.x, 500.0, node.global_position.z), Vector3(node.global_position.x, -500.0, node.global_position.z))
	q.exclude = [node]
	var hit := space_state.intersect_ray(q)
	if hit:
		node.global_position.y = hit.position.y
	else:
		node.global_position.y = 0.0

func _is_map_inverted(node: Node) -> bool:
	var n_sum := 0.0
	var n_count := 0
	var stack: Array = [node]
	while stack.size() > 0:
		var current = stack.pop_back()
		if current is MeshInstance3D and current.mesh != null:
			var arr := current.mesh.surface_get_arrays(0)
			if arr.size() > Mesh.ARRAY_NORMAL and arr[Mesh.ARRAY_NORMAL] != null:
				var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var step := maxi(1, normals.size() / 60)
				for i in range(0, normals.size(), step):
					var ny := normals[i].y
					if absf(ny) > 0.65:
						n_sum += ny
						n_count += 1
		for child in current.get_children():
			stack.append(child)
	return n_count >= 12 and (n_sum / float(n_count)) < -0.35

func _compute_merged_aabb(node: Node) -> AABB:
	var result := AABB()
	var has_any := false
	var stack: Array = [node]
	while stack.size() > 0:
		var current = stack.pop_back()
		if current is MeshInstance3D and current.mesh != null:
			var local_box: AABB = current.mesh.get_aabb()
			var xform: Transform3D = current.global_transform
			var world_box: AABB = xform * local_box
			if not has_any:
				result = world_box
				has_any = true
			else:
				result = result.merge(world_box)
		for child in current.get_children():
			stack.append(child)
	return result

func parse_and_rig_vehicle(vehicle_root: Node3D) -> Dictionary:
	var result := {"wheels": [], "front_wheels": [], "doors": [], "bumpers": [], "steering_wheel": null}
	if vehicle_root == null:
		return result
	for child in vehicle_root.find_children("*", "", true, false):
		if not (child is Node3D):
			continue
		var ln := child.name.to_lower()
		if "steering" in ln or "volante" in ln or "steer_wheel" in ln:
			if result["steering_wheel"] == null:
				result["steering_wheel"] = child
		elif "bumper" in ln or "fender" in ln or "spoiler" in ln:
			result["bumpers"].append(child)
		elif "door" in ln or "hood" in ln or "bonnet" in ln or "trunk" in ln:
			result["doors"].append(child)
		elif "wheel" in ln or "tire" in ln or "rim" in ln:
			result["wheels"].append(child)
			if child.position.z > 0.0 or "front" in ln or "_fl" in ln or "_fr" in ln:
				result["front_wheels"].append(child)
	return result

func parse_and_rig_character(char_root: Node3D) -> Dictionary:
	var slots := {"spine": -1, "head": -1, "left_arm": -1, "right_arm": -1, "left_forearm": -1, "right_forearm": -1, "left_leg": -1, "right_leg": -1, "left_knee": -1, "right_knee": -1}
	if char_root == null:
		return slots
	var skels := char_root.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return slots
	var skel := skels[0] as Skeleton3D
	for i in range(skel.get_bone_count()):
		var ln := skel.get_bone_name(i).to_lower()
		if slots["spine"] < 0 and ("spine" in ln or "hips" in ln or "pelvis" in ln or "torso" in ln):
			slots["spine"] = i
		elif slots["head"] < 0 and "head" in ln:
			slots["head"] = i
		elif slots["left_leg"] < 0 and ("left" in ln or "_l" in ln) and ("upleg" in ln or "thigh" in ln):
			slots["left_leg"] = i
		elif slots["right_leg"] < 0 and ("right" in ln or "_r" in ln) and ("upleg" in ln or "thigh" in ln):
			slots["right_leg"] = i
		elif slots["left_knee"] < 0 and ("left" in ln or "_l" in ln) and ("calf" in ln or "shin" in ln or "knee" in ln or ln.ends_with("leftleg")):
			slots["left_knee"] = i
		elif slots["right_knee"] < 0 and ("right" in ln or "_r" in ln) and ("calf" in ln or "shin" in ln or "knee" in ln or ln.ends_with("rightleg")):
			slots["right_knee"] = i
		elif slots["left_forearm"] < 0 and ("left" in ln or "_l" in ln) and ("forearm" in ln or "lowerarm" in ln):
			slots["left_forearm"] = i
		elif slots["right_forearm"] < 0 and ("right" in ln or "_r" in ln) and ("forearm" in ln or "lowerarm" in ln):
			slots["right_forearm"] = i
		elif slots["left_arm"] < 0 and ("left" in ln or "_l" in ln) and ("upperarm" in ln or "arm" in ln):
			slots["left_arm"] = i
		elif slots["right_arm"] < 0 and ("right" in ln or "_r" in ln) and ("upperarm" in ln or "arm" in ln):
			slots["right_arm"] = i
	return slots

func _attach_mesh_collision(node: Node) -> void:
	var stack: Array = [node]
	while stack.size() > 0:
		var current = stack.pop_back()
		if current is MeshInstance3D and current.mesh != null:
			current.create_trimesh_collision()
		for child in current.get_children():
			stack.append(child)
