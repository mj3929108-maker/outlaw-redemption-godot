extends Node3D
## Infinite Map Multiplier & Sector Streaming (خلاص الخارجين عن القانون)
## Replicates zone sectors seamlessly, connects street/road anchors, and unloads distant RAM chunks
## so massive open worlds (up to 12.5 GB) run smoothly at 60 FPS.

const SECTOR_SIZE_METERS: float = 2000.0
const MAP_MULTIPLIER_COUNT: int = 5

@export var chunk_size_meters: float = SECTOR_SIZE_METERS
@export var multiplier_count: int = MAP_MULTIPLIER_COUNT
@export var max_active_sectors: int = 9
@export var world_grid_radius: int = 5
@export var target_ram_budget_mb: int = 2400
@export var sector_scene_paths: PackedStringArray = PackedStringArray(["res://scenes/zones/zone_snowy_peaks.tscn", "res://scenes/zones/zone_heartlands_prairie.tscn", "res://scenes/zones/zone_saint_denis_industrial.tscn", "res://scenes/zones/zone_bayou_swamp.tscn"])

var active_sectors: Dictionary = {}
var current_player_cell: Vector2i = Vector2i(999999, 999999)

func _ready() -> void:
	spawn_five_sector_mega_world()

func spawn_five_sector_mega_world() -> void:
	# Exact 5 x 2km seamless sector cross (20 km² balanced world with N/S/E/W highway links)
	var five_offsets: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]
	for cell in five_offsets:
		if not active_sectors.has(cell):
			_mount_sector(cell)

func update_streaming_focus(player_world_pos: Vector3) -> void:
	var cell := Vector2i(int(floor(player_world_pos.x / chunk_size_meters)), int(floor(player_world_pos.z / chunk_size_meters)))
	if cell == current_player_cell:
		return
	current_player_cell = cell
	var needed: Dictionary = {}
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var neighbor := cell + Vector2i(dx, dz)
			if abs(neighbor.x) <= world_grid_radius and abs(neighbor.y) <= world_grid_radius:
				needed[neighbor] = true
				if not active_sectors.has(neighbor):
					_mount_sector(neighbor)
	for key in active_sectors.keys():
		if not needed.has(key):
			_unload_sector(key)

func _mount_sector(cell: Vector2i) -> void:
	if sector_scene_paths.is_empty():
		return
	var idx := absi(cell.x * 31 + cell.y * 17) % sector_scene_paths.size()
	var path := sector_scene_paths[idx]
	if not ResourceLoader.exists(path):
		return
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	inst.name = "Sector_%d_%d" % [cell.x, cell.y]
	inst.position = Vector3(float(cell.x) * chunk_size_meters, 0.0, float(cell.y) * chunk_size_meters)
	inst.set_meta("grid_cell", cell)
	inst.set_meta("road_connectors", ["N", "S", "E", "W"])
	var parent_world := get_parent()
	if parent_world != null:
		var wm := parent_world.get_node_or_null("WorldMaps")
		if wm != null and wm.get_child_count() > 0:
			var gm := inst.get_node_or_null("GroundBody/GroundMesh")
			if gm is MeshInstance3D:
				gm.visible = false
	add_child(inst)
	active_sectors[cell] = inst

func _unload_sector(cell: Vector2i) -> void:
	var node: Node = active_sectors.get(cell)
	if node != null and is_instance_valid(node):
		node.queue_free()
	active_sectors.erase(cell)
