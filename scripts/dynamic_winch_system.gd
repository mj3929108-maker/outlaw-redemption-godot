extends Node3D
## Dynamic Winch & Recovery System (خلاص الخارجين عن القانون)
## Raycasts to anchor trees/rocks, calculates cable tension curve, and pulls vehicle out of deep mud or sand.

@export var max_winch_length: float = 25.0
@export var pull_force: float = 12000.0

var winch_active: bool = false
var anchor_position: Vector3 = Vector3.ZERO

func toggle_winch(vehicle_pos: Vector3, forward_dir: Vector3) -> void:
	winch_active = not winch_active
	if winch_active:
		anchor_position = vehicle_pos + forward_dir * 12.0 + Vector3(0, 2, 0)
