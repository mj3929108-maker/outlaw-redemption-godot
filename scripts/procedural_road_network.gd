extends Node3D
## Infinite Procedural Terrain & Road Network (خلاص الخارجين عن القانون)
## Generates connected asphalt highways, desert dunes, and mountain ridges around player travel.

@export var segment_length_meters: float = 64.0
@export var road_width_meters: float = 12.0
@export var biome_seed: int = 4242

var noise := FastNoiseLite.new()
var generated_segments: Dictionary = {}

func _ready() -> void:
	noise.seed = biome_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.0045

func sample_terrain_height(x: float, z: float) -> float:
	var base := noise.get_noise_2d(x, z) * 28.0
	var ridge := absf(noise.get_noise_2d(x * 0.4, z * 0.4)) * 18.0
	return maxf(-4.0, base + ridge)

func ensure_road_ring(center_cell: Vector2i, radius_cells: int = 2) -> void:
	for dx in range(-radius_cells, radius_cells + 1):
		for dz in range(-radius_cells, radius_cells + 1):
			var cell := center_cell + Vector2i(dx, dz)
			if generated_segments.has(cell):
				continue
			var marker := Marker3D.new()
			marker.name = "RoadNode_%d_%d" % [cell.x, cell.y]
			marker.position = Vector3(float(cell.x) * segment_length_meters, sample_terrain_height(cell.x * segment_length_meters, cell.y * segment_length_meters), float(cell.y) * segment_length_meters)
			marker.set_meta("road_width", road_width_meters)
			add_child(marker)
			generated_segments[cell] = marker
