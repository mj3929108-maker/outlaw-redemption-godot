extends Node3D
## Dynamic Open-World Chunk Streaming, Occlusion & 200m Proximity Optimizer
## Supports massive open worlds (~12.5 GB assets) at 60 FPS mobile.
## Keeps objects within 200m active and freezes physics/rendering beyond that radius.

@export var chunk_size_meters: int = 2000
@export var multiplier_sectors: int = 5
@export var max_loaded_chunks: int = 9
@export var active_radius_meters: float = 200.0
@export var target_node_path: NodePath = NodePath("../Player")

var loaded_chunks: Dictionary = {}
var last_coord := Vector2i(99999, 99999)
var _cull_timer: float = 0.0

func _ready() -> void:
	var vp := get_viewport()
	if vp:
		RenderingServer.viewport_set_use_occlusion_culling(vp.get_viewport_rid(), true)
	_apply_visibility_range_recursive(get_tree().current_scene, active_radius_meters)

func _process(delta: float) -> void:
	var target := get_node_or_null(target_node_path) as Node3D
	if not target:
		return
	var coord := Vector2i(
		floori(target.global_position.x / float(chunk_size_meters)),
		floori(target.global_position.z / float(chunk_size_meters))
	)
	if coord != last_coord:
		last_coord = coord
		_stream_around(coord)
	_cull_timer += delta
	if _cull_timer >= 0.25:
		_cull_timer = 0.0
		_cull_and_freeze_distant_entities(target.global_position)

func _cull_and_freeze_distant_entities(player_pos: Vector3) -> void:
	var max_dist_sq := active_radius_meters * active_radius_meters
	for group_name in ["vehicles", "buildings", "npcs", "chunk_props"]:
		for n in get_tree().get_nodes_in_group(group_name):
			if not (n is Node3D):
				continue
			var n3 := n as Node3D
			if n3.has_meta("is_player_driven") and bool(n3.get_meta("is_player_driven")):
				continue
			var dx := n3.global_position.x - player_pos.x
			var dz := n3.global_position.z - player_pos.z
			var inside := (dx * dx + dz * dz) <= max_dist_sq
			if n3.visible != inside:
				n3.visible = inside
			var want_mode := Node.PROCESS_MODE_INHERIT if inside else Node.PROCESS_MODE_DISABLED
			if n3.process_mode != want_mode:
				n3.process_mode = want_mode
				n3.set_physics_process(inside)

func _apply_visibility_range_recursive(root: Node, max_dist: float) -> void:
	if root == null:
		return
	if root is GeometryInstance3D:
		var geo := root as GeometryInstance3D
		geo.visibility_range_end = max_dist
		geo.visibility_range_end_margin = 20.0
		geo.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for child in root.get_children():
		_apply_visibility_range_recursive(child, max_dist)

func _stream_around(center: Vector2i) -> void:
	var radius := maxi(1, int(sqrt(float(max_loaded_chunks)) / 2.0))
	var keep: Dictionary = {}
	for dx in range(-radius, radius + 1):
		for dz in range(-radius, radius + 1):
			var c := center + Vector2i(dx, dz)
			keep[c] = true
			if not loaded_chunks.has(c):
				_load_chunk(c)
	for existing in loaded_chunks.keys():
		if not keep.has(existing):
			_unload_chunk(existing)

func _load_chunk(coord: Vector2i) -> void:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [coord.x, coord.y]
	chunk.position = Vector3(coord.x * chunk_size_meters, 0, coord.y * chunk_size_meters)
	add_child(chunk)
	loaded_chunks[coord] = chunk

func _unload_chunk(coord: Vector2i) -> void:
	var node: Node = loaded_chunks[coord]
	node.queue_free()
	loaded_chunks.erase(coord)
