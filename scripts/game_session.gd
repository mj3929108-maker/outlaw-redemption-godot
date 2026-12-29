extends Node
## Autoload GameSession — carries player's 3D garage / menu selections into main_world.tscn

var selected_vehicle_index: int = 0
var selected_vehicle_path: String = "res://assets/models/core_pickup_truck.glb"
var selected_vehicle_color: Color = Color("#8b4513")
var selected_character_index: int = 0
var selected_character_path: String = "res://assets/models/player.glb"
var selected_weapon_index: int = 0
var selected_map_index: int = 0
var selected_map_path: String = "res://assets/models/world.glb"
var selected_zone_index: int = 0
var menu_style_id: String = "tactical_action_hub"

var vehicles: Array = [
	{"name": "Dodge B-Series Pickup 1953 🎃Halloween Special", "path": "res://assets/models/core_pickup_truck.glb"},
	{"name": "Toyota Land Cruiser J200 2017", "path": "res://assets/models/core_suv_vehicle.glb"},
	{"name": "Nissan Skyline (R32) GT-R", "path": "res://assets/models/core_sports_car.glb"},
	{"name": "Old Rusty Car 2020 (17K Followers!)", "path": "res://assets/models/core_sedan_car.glb"},
	{"name": "Sci - Fi Buggy", "path": "res://assets/models/core_offroad_buggy.glb"},
	{"name": "Suburban Sheriff Cruiser", "path": "res://assets/models/core_police_cruiser.glb"},
	{"name": "M725 Military Ambulance", "path": "res://assets/models/core_heavy_truck.glb"}
]

var characters: Array = [
	{"name": "Arthur Morgan — RDR2 3D Character", "path": "res://assets/models/player.glb"},
	{"name": "Horse Rigged(Game Ready)", "path": "res://assets/models/horse.glb"},
	{"name": "A man who has a beard", "path": "res://assets/models/characters/npc_civilian_m1_3.glb"},
	{"name": "[Warcraft] - Orc peon", "path": "res://assets/models/characters/npc_worker_4.glb"},
	{"name": "Ready Player Me female avatar | VRChat/Game", "path": "res://assets/models/characters/npc_civilian_f1_5.glb"},
	{"name": "S.W.A.T. Operator- 4k Followers Special Remaster", "path": "res://assets/models/characters/npc_soldier_6.glb"},
	{"name": "All Characters", "path": "res://assets/models/characters/npc_merchant_7.glb"},
	{"name": "Sci-Fi Police [Reupload]", "path": "res://assets/models/characters/npc_police_8.glb"},
	{"name": "Rider", "path": "res://assets/models/characters/npc_driver_9.glb"},
	{"name": "Stylized Sci-fi Worker + Accessories (Animated)", "path": "res://assets/models/characters/npc_mechanic_10.glb"},
	{"name": "Security Camera (with Animations & Textures)", "path": "res://assets/models/characters/npc_guard_11.glb"}
]

var maps: Array = [
	{"name": "Lidded incense burner (xianglu)", "path": "res://assets/models/world.glb"},
	{"name": "Mountain And River Scroll", "path": "res://assets/models/core_world_map_3.glb"},
	{"name": "Game Ready City Building", "path": "res://assets/models/core_world_map_2.glb"},
	{"name": "American Road Intersection", "path": "res://assets/models/core_world_map_4.glb"},
	{"name": "Western Town House 1", "path": "res://assets/models/town.glb"},
	{"name": "Tree Animate", "path": "res://assets/models/world_tree.glb"},
	{"name": "Post-Apocalyptic | House | Dirty | Old | Wooden", "path": "res://assets/models/world_building.glb"}
]

var zones: Array = [
	{"id": "snowy_peaks", "name": "قمم كولتر الثلجية", "x": 0.0, "z": 0.0},
	{"id": "heartlands_prairie", "name": "سهول الهارتلاندز", "x": 6000.0, "z": 4000.0},
	{"id": "saint_denis_industrial", "name": "مدينة سانت دينيس", "x": -5000.0, "z": 10000.0},
	{"id": "bayou_swamp", "name": "مستنقعات النهر", "x": -2000.0, "z": 12000.0}
]

var weapons: Array = [

]

var paint_presets: Array = [
	Color("#8b4513"),
	Color("#2b1d0e"),
	Color("#5d4037"),
	Color("#3e2723"),
	Color("#795548"),
	Color("#d7ccc8")
]

func _ready() -> void:
	_refresh_from_models_index()

func _refresh_from_models_index() -> void:
	if not FileAccess.file_exists("res://assets/models_index.json"):
		return
	var raw := FileAccess.get_file_as_string("res://assets/models_index.json")
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var models: Array = parsed.get("models", [])
	for m in models:
		if not (m is Dictionary):
			continue
		var rp := str(m.get("resPath", ""))
		if rp.is_empty():
			continue
		var low := rp.to_lower()
		if ("car" in low or "suv" in low or "truck" in low or "vehicle" in low) and not _has_path(vehicles, rp):
			vehicles.append({"name": str(m.get("name", rp.get_file())), "path": rp})
		elif ("map" in low or "city" in low or "desert" in low or "terrain" in low or "landscape" in low or "arena" in low) and not _has_path(maps, rp):
			maps.append({"name": str(m.get("name", rp.get_file())), "path": rp})
		elif ("char" in low or "hero" in low or "soldier" in low or "player" in low or "fighter" in low) and not _has_path(characters, rp):
			characters.append({"name": str(m.get("name", rp.get_file())), "path": rp})
	if selected_vehicle_path.is_empty() and vehicles.size() > 0:
		selected_vehicle_path = vehicles[0]["path"]
	if selected_character_path.is_empty() and characters.size() > 0:
		selected_character_path = characters[0]["path"]
	if selected_map_path.is_empty() and maps.size() > 0:
		selected_map_path = maps[0]["path"]

func _has_path(arr: Array, rp: String) -> bool:
	for item in arr:
		if item is Dictionary and str(item.get("path", "")) == rp:
			return true
	return false

func get_spawn_position() -> Vector3:
	if zones.size() > 0:
		var z: Dictionary = zones[selected_zone_index % zones.size()]
		return Vector3(float(z.get("x", 0.0)), 0.0, float(z.get("z", 0.0)))
	return Vector3.ZERO
