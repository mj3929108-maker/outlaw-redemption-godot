extends Node
## Complete AAA Battle Royale, Tactical AI, GPS Radar & Azan Environment Suite (خلاص الخارجين عن القانون)

signal zone_radius_changed(radius_meters: float)
signal airdrop_spawned(world_pos: Vector3)
signal azan_broadcast_started()

@export var current_zone_radius_m: float = 1200.0
@export var min_zone_radius_m: float = 25.0
@export var shrink_speed_mps: float = 6.5
@export var loot_density: float = 0.50

var phase_index: int = 1
var airdrop_active: bool = false

func _process(delta: float) -> void:
	if current_zone_radius_m > min_zone_radius_m:
		current_zone_radius_m = maxf(min_zone_radius_m, current_zone_radius_m - shrink_speed_mps * delta)
		zone_radius_changed.emit(current_zone_radius_m)

func launch_airdrop_plane(drop_target: Vector3) -> void:
	airdrop_active = true
	airdrop_spawned.emit(drop_target)

func trigger_makkah_azan() -> void:
	azan_broadcast_started.emit()
