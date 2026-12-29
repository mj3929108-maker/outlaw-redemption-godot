extends Node3D
## Horizon Zero Dawn-Grade Focus AR Scanner, Elemental Arrows & Machine Override (خلاص الخارجين عن القانون)
## Auto-injected by OmniGame Universal AAA Systems Engine.

signal focus_toggled(active: bool)
signal weakpoint_scanned(target_name: String, weakpoint_name: String, multiplier: float)
signal arrow_type_changed(arrow_type: String)
signal machine_override_progress(target_name: String, ratio: float)
signal machine_overridden(target_name: String)

enum ArrowElement { PRECISION, FIRE, SHOCK, FROST, TEAR }

@export var focus_scan_radius_m: float = 55.0
@export var override_duration_sec: float = 3.2
@export var dodge_iframe_sec: float = 0.38
@export var stealth_grass_visibility: float = 0.18

var focus_active: bool = false
var current_arrow: ArrowElement = ArrowElement.PRECISION
var stealth_hidden: bool = false
var iframe_timer: float = 0.0
var override_timer: float = 0.0
var active_override_target: String = ""

var arrow_ammo: Dictionary = {
	"PRECISION": 24,
	"FIRE": 12,
	"SHOCK": 8,
	"FROST": 8,
	"TEAR": 10,
}

var weakpoint_multipliers: Dictionary = {
	"blaze_canister": 3.5,
	"power_cell": 3.0,
	"eye_core": 2.8,
	"freeze_sac": 2.6,
	"armor_plate": 1.6,
}

func _process(delta: float) -> void:
	if iframe_timer > 0.0:
		iframe_timer = maxf(0.0, iframe_timer - delta)
	if active_override_target != "":
		override_timer += delta
		var ratio: float = clampf(override_timer / override_duration_sec, 0.0, 1.0)
		machine_override_progress.emit(active_override_target, ratio)
		if ratio >= 1.0:
			machine_overridden.emit(active_override_target)
			active_override_target = ""
			override_timer = 0.0

func toggle_focus_scanner() -> void:
	focus_active = not focus_active
	focus_toggled.emit(focus_active)
	if focus_active:
		_scan_nearby_targets()

func _scan_nearby_targets() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("machine_enemies"):
		if node is Node3D and node.global_position.distance_to(global_position) <= focus_scan_radius_m:
			weakpoint_scanned.emit(node.name, "blaze_canister", float(weakpoint_multipliers["blaze_canister"]))

func cycle_arrow_element() -> void:
	var values: Array = [ArrowElement.PRECISION, ArrowElement.FIRE, ArrowElement.SHOCK, ArrowElement.FROST, ArrowElement.TEAR]
	var next_idx: int = (values.find(current_arrow) + 1) % values.size()
	current_arrow = values[next_idx]
	arrow_type_changed.emit(_arrow_name(current_arrow))

func compute_hit_damage(base_damage: float, weakpoint_id: String) -> float:
	var mult: float = float(weakpoint_multipliers.get(weakpoint_id, 1.0))
	if current_arrow == ArrowElement.TEAR and weakpoint_id == "armor_plate":
		mult *= 1.9
	elif current_arrow == ArrowElement.FIRE and weakpoint_id == "blaze_canister":
		mult *= 2.4
	elif current_arrow == ArrowElement.SHOCK and weakpoint_id == "power_cell":
		mult *= 2.2
	return base_damage * mult

func craft_arrows(arrow_key: String, amount: int) -> bool:
	if not arrow_ammo.has(arrow_key):
		return false
	arrow_ammo[arrow_key] = int(arrow_ammo[arrow_key]) + maxi(1, amount)
	return true

func trigger_dodge_roll() -> void:
	iframe_timer = dodge_iframe_sec

func begin_machine_override(target_name: String) -> void:
	active_override_target = target_name
	override_timer = 0.0

func set_in_tall_grass(inside: bool) -> void:
	stealth_hidden = inside

func is_invulnerable() -> bool:
	return iframe_timer > 0.0

func _arrow_name(el: ArrowElement) -> String:
	match el:
		ArrowElement.FIRE: return "FIRE"
		ArrowElement.SHOCK: return "SHOCK"
		ArrowElement.FROST: return "FROST"
		ArrowElement.TEAR: return "TEAR"
		_: return "PRECISION"
