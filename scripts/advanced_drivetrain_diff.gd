extends Node
## Advanced Drivetrain, Differential Locking & Transmission System (خلاص الخارجين عن القانون)
## Manages 2H, 4H, 4L low-range torque multiplication, Front/Rear/Center differential lock, and P-R-N-D gear ratios.

@export var gear_ratios: Array[float] = [-3.5, 0.0, 3.8, 2.1, 1.4, 1.0, 0.82]
@export var final_drive: float = 4.11
@export var low_range_multiplier: float = 2.72

var current_gear_index: int = 2 # D
var is_four_wheel_drive: bool = true
var is_low_range: bool = false
var center_diff_locked: bool = false
var front_diff_locked: bool = false
var rear_diff_locked: bool = false

func get_total_torque_multiplier(throttle: float) -> float:
	var base_ratio = gear_ratios[current_gear_index]
	var range_mult = low_range_multiplier if is_low_range else 1.0
	return absf(base_ratio) * final_drive * range_mult * throttle
