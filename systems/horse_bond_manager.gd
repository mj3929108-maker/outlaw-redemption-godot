extends Node

class_name HorseBondManager

signal bond_level_up(new_level: int)

enum BondLevel { LEVEL_1, LEVEL_2, LEVEL_3, LEVEL_4 }

@export var xp_per_pat: float = 10.0
@export var xp_per_feed: float = 25.0
@export var level_thresholds: Array[float] = [0.0, 500.0, 1500.0, 4000.0]

var current_xp: float = 0.0
var current_level: BondLevel = BondLevel.LEVEL_1

func add_xp(amount: float) -> void:
	current_xp += amount
	check_level_up()

func check_level_up() -> void:
	var next_lvl = current_level
	if current_xp >= level_thresholds[BondLevel.LEVEL_4]:
		next_lvl = BondLevel.LEVEL_4
	elif current_xp >= level_thresholds[BondLevel.LEVEL_3]:
		next_lvl = BondLevel.LEVEL_3
	elif current_xp >= level_thresholds[BondLevel.LEVEL_2]:
		next_lvl = BondLevel.LEVEL_2
	
	if next_lvl != current_level:
		current_level = next_lvl
		bond_level_up.emit(int(current_level))
		unlock_abilities()

func unlock_abilities() -> void:
	match current_level:
		BondLevel.LEVEL_2:
			print("Unlocked: Rear Up (Space while stationary)")
		BondLevel.LEVEL_3:
			print("Unlocked: Skid Turn (Shift while turning)")
		BondLevel.LEVEL_4:
			print("Unlocked: Piaffe / Side Pass (Control inputs)")

func get_stamina_bonus() -> float:
	return float(current_level) * 0.15 # 15% increase per level

func perform_pat() -> void:
	add_xp(xp_per_pat)
	# Play animation on player and horse

func feed_horse() -> void:
	add_xp(xp_per_feed)
	# Logic for reducing item count from inventory