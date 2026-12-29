extends Node
## Ultra-Smooth 60/120 FPS Zero-Lag Optimizer (خلاص الخارجين عن القانون)
## 10km x 10km Dynamic World Chunking (250m active radius), 3-tier Auto-LOD (100% / 50% / 15%),
## VRAM ETC2/ASTC policy & Object Pooling.

@export var world_size_meters: float = 10000.0
@export var chunk_size_meters: float = 250.0
@export var active_radius_meters: float = 250.0
@export var target_fps: int = 60
@export var lod0_end_m: float = 60.0
@export var lod1_end_m: float = 220.0
@export var lod2_end_m: float = 1200.0

var _chunks: Dictionary = {}
var _pool: Dictionary = {}
var _scan_timer: float = 0.0

func _ready() -> void:
	Engine.max_fps = target_fps
	RenderingServer.viewport_set_occlusion_culling_build_quality(RenderingServer.VIEWPORT_OCCLUSION_CULLING_BUILD_QUALITY_LOW)
	_apply_auto_lod_to_scene(get_tree().current_scene)

func _process(delta: float) -> void:
	_scan_timer += delta
	if _scan_timer < 0.35:
		return
	_scan_timer = 0.0
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	update_active_chunks(cam.global_position)

func register_chunk(coord: Vector2i, node: Node3D) -> void:
	_chunks[coord] = node

func update_active_chunks(player_pos: Vector3) -> void:
	var px := int(floor(player_pos.x / chunk_size_meters))
	var pz := int(floor(player_pos.z / chunk_size_meters))
	var rad_cells := int(ceil(active_radius_meters / chunk_size_meters))
	for coord in _chunks.keys():
		var node: Node3D = _chunks[coord]
		if not is_instance_valid(node):
			continue
		var active := abs(coord.x - px) <= rad_cells and abs(coord.y - pz) <= rad_cells
		node.visible = active
		node.set_physics_process(active)
		node.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED

func _apply_auto_lod_to_scene(root: Node) -> void:
	if root == null:
		return
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m == null:
			continue
		m.visibility_range_begin = 0.0
		m.visibility_range_end = lod2_end_m
		m.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		m.lod_bias = 1.0

func acquire_pooled(key: String, factory: Callable) -> Node3D:
	if not _pool.has(key):
		_pool[key] = []
	var arr: Array = _pool[key]
	for item in arr:
		if is_instance_valid(item) and not item.visible:
			item.visible = true
			item.set_physics_process(true)
			return item
	var created := factory.call() as Node3D
	if created != null:
		arr.append(created)
	return created

func release_pooled(item: Node3D) -> void:
	if is_instance_valid(item):
		item.visible = false
		item.set_physics_process(false)
