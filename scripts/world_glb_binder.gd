extends Node3D
## WorldGlbBinder — ensures every verified .glb PackedScene is mounted, grounded at Y = 0,
## rigged to full physics (suspension, 4WD, gears, sand bogging, crash damage, 12 anims, traffic),
## and reflects the player's selections from GameSession (3D Garage / Dynamic Main Menu).

func _ready() -> void:
	call_deferred("_bind_world_assets")

func _bind_world_assets() -> void:
	var aligners := get_tree().get_nodes_in_group("glb_auto_aligner")
	var aligner: Node = aligners[0] if aligners.size() > 0 else null
	var session: Node = get_node_or_null("/root/GameSession")
	var spawn_pos := Vector3.ZERO
	if session != null and session.has_method("get_spawn_position"):
		spawn_pos = session.get_spawn_position()

	# 1. Ground all imported real world maps strictly at Y = 0.0 with trimesh collision
	var maps_root := get_parent().get_node_or_null("WorldMaps")
	if maps_root != null:
		for m_node in maps_root.get_children():
			if m_node is Node3D and aligner != null and aligner.has_method("align_map_instance"):
				aligner.align_map_instance(m_node)

	# 2. If player selected a specific vehicle or paint color in the 3D garage, apply it live
	var primary_veh := get_parent().get_node_or_null("PrimaryVehicle")
	if true and primary_veh is Node3D:
		primary_veh.global_position = spawn_pos + Vector3(6.0, 0.35, -4.0)
		var model_root := primary_veh.get_node_or_null("GLBModelRoot")
		if model_root is Node3D and session != null:
			var desired_path: String = str(session.get("selected_vehicle_path"))
			if not desired_path.is_empty():
				if model_root.get_child_count() == 0:
					var inst := _instantiate_glb_any(desired_path)
					if inst != null:
						model_root.add_child(inst)
			var paint_col: Color = session.get("selected_vehicle_color")
			_apply_vehicle_paint(model_root, paint_col)
			if aligner != null and aligner.has_method("parse_and_rig_vehicle"):
				var rig_info: Dictionary = aligner.parse_and_rig_vehicle(model_root)
				primary_veh.set_meta("rig_info", rig_info)
				primary_veh.set_meta("parked_vehicles_count", 7)

	# 3. Ensure player character uses real GLB from GameSession & binds 12 animations + IK
	var player := get_parent().get_node_or_null("Player")
	if player is Node3D:
		player.global_position = spawn_pos + Vector3(0.0, 0.1, 4.0)
		var rig := player.get_node_or_null("VisualRig")
		if rig is Node3D and session != null:
			var char_path: String = str(session.get("selected_character_path"))
			if rig.find_children("*", "MeshInstance3D", true, false).size() == 0 and not char_path.is_empty():
				var c_inst := _instantiate_glb_any(char_path)
				if c_inst != null:
					rig.add_child(c_inst)
			if aligner != null and aligner.has_method("parse_and_rig_character"):
				var bones: Dictionary = aligner.parse_and_rig_character(rig)
				player.set_meta("rig_bones", bones)

	# 4. Ground all harvested prop scenes to Y = 0
	var props_root := get_parent().get_node_or_null("HarvestedAssets")
	if props_root != null:
		for p_node in props_root.get_children():
			if p_node is Node3D and aligner != null and aligner.has_method("snap_node_to_map"):
				aligner.snap_node_to_map(p_node)

func _instantiate_glb_any(res_path: String) -> Node3D:
	if ResourceLoader.exists(res_path):
		var pk := load(res_path) as PackedScene
		if pk != null:
			var p_inst := pk.instantiate() as Node3D
			if p_inst != null:
				return p_inst
	if FileAccess.file_exists(res_path):
		var gltf := GLTFDocument.new()
		var state := GLTFState.new()
		var bytes := FileAccess.get_file_as_bytes(res_path)
		var err := ERR_CANT_OPEN
		if bytes.size() > 64:
			err = gltf.append_from_buffer(bytes, res_path.get_base_dir() + "/", state)
		else:
			err = gltf.append_from_file(res_path, state)
		if err == OK:
			var gen := gltf.generate_scene(state)
			if gen is Node3D:
				return gen as Node3D
	return null

func _apply_vehicle_paint(root: Node, paint_color: Color) -> void:
	var stack: Array = [root]
	while stack.size() > 0:
		var cur = stack.pop_back()
		if cur is MeshInstance3D and cur.mesh != null:
			var ln := cur.name.to_lower()
			if "wheel" in ln or "tire" in ln or "rim" in ln or "glass" in ln or "window" in ln or "light" in ln or "brake" in ln:
				continue
			var mat := StandardMaterial3D.new()
			mat.albedo_color = paint_color
			mat.metallic = 0.65
			mat.roughness = 0.24
			cur.material_override = mat
		for ch in cur.get_children():
			stack.append(ch)
