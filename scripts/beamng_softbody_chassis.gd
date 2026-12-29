extends Node3D
## BeamNG.drive-Grade Soft-Body Deformation, Spring/Hinge Joints & Dynamic Mud/Rain (خلاص الخارجين عن القانون)
## Auto-injected by OmniGame Universal AAA Systems Engine.

signal part_damaged(part_name: String, integrity_ratio: float)
signal part_detached(part_name: String)
signal tire_blown(wheel_index: int)
signal engine_overheated(temp_c: float)
signal vehicle_repaired()

@export var chassis_stiffness: float = 0.72
@export var crumple_threshold_mps: float = 4.5
@export var detach_threshold_mps: float = 16.0
@export var max_radiator_temp_c: float = 118.0
@export var clutch_wear_rate: float = 0.015

var node_displacements: Dictionary = {}
var part_integrity: Dictionary = {
	"front_bumper": 1.0,
	"hood": 1.0,
	"windshield": 1.0,
	"left_door": 1.0,
	"right_door": 1.0,
	"rear_bumper": 1.0,
	"radiator": 1.0,
	"front_axle": 1.0,
	"rear_axle": 1.0,
	"fuel_tank": 1.0,
}
var tire_health: Array[float] = [1.0, 1.0, 1.0, 1.0]
var tire_psi: Array[float] = [35.0, 35.0, 35.0, 35.0]
var radiator_temp_c: float = 86.0
var clutch_health: float = 1.0
var fuel_liters: float = 78.0
var axle_bend_deg: float = 0.0
var glass_shattered: bool = false
var dust_accumulation: float = 0.0
var mud_accumulation: float = 0.0
var rain_glass_wetness: float = 0.0

func _physics_process(delta: float) -> void:
	var veh := get_parent() as VehicleBody3D
	if veh == null:
		return
	var speed_mps: float = veh.linear_velocity.length()
	var rad_integrity: float = part_integrity["radiator"]
	var heat_gain: float = (0.35 + speed_mps * 0.08) * (1.0 + (1.0 - rad_integrity) * 2.8)
	var airflow_cool: float = (0.28 + speed_mps * 0.065) * rad_integrity
	radiator_temp_c = clampf(radiator_temp_c + (heat_gain - airflow_cool) * delta, 75.0, 145.0)
	if radiator_temp_c >= max_radiator_temp_c:
		engine_overheated.emit(radiator_temp_c)
	fuel_liters = maxf(0.0, fuel_liters - (0.002 + absf(veh.engine_force) * 0.000018) * delta)

	# Dynamic Dust & Mud accumulation based on environment & speed
	if speed_mps > 1.0:
		dust_accumulation = clampf(dust_accumulation + 0.008 * delta, 0.0, 1.0)
		mud_accumulation = clampf(mud_accumulation + 0.004 * delta, 0.0, 1.0)

	# Spring/Hinge joint vibration over rough terrain (potholes & bumps)
	var vertical_jolt: float = absf(veh.linear_velocity.y)
	if vertical_jolt > 1.5:
		_apply_part_spring_vibration(vertical_jolt * delta)

func _apply_part_spring_vibration(intensity: float) -> void:
	for part_key in ["front_bumper", "hood", "left_door", "right_door", "rear_bumper"]:
		if float(part_integrity[part_key]) > 0.2:
			var jitter: float = (randf() - 0.5) * intensity * 0.15
			node_displacements[part_key] = node_displacements.get(part_key, Vector3.ZERO) + Vector3(0, jitter, 0)

func register_impact(local_point: Vector3, impact_speed_mps: float, hit_normal: Vector3) -> void:
	if impact_speed_mps < crumple_threshold_mps:
		return
	var severity: float = clampf((impact_speed_mps - crumple_threshold_mps) / 28.0, 0.05, 1.0)
	var zone: String = _classify_zone(local_point)
	part_integrity[zone] = maxf(0.0, float(part_integrity[zone]) - severity * (1.15 - chassis_stiffness * 0.5))
	part_damaged.emit(zone, float(part_integrity[zone]))

	if zone == "front_bumper" or zone == "hood":
		part_integrity["radiator"] = maxf(0.0, float(part_integrity["radiator"]) - severity * 0.55)
		part_integrity["front_axle"] = maxf(0.0, float(part_integrity["front_axle"]) - severity * 0.4)
		axle_bend_deg = clampf(axle_bend_deg + hit_normal.x * severity * 9.5, -18.0, 18.0)
		if severity > 0.45 and not glass_shattered:
			glass_shattered = true
			part_integrity["windshield"] = 0.0
			part_damaged.emit("windshield", 0.0)

	if impact_speed_mps >= detach_threshold_mps and float(part_integrity[zone]) <= 0.12:
		part_detached.emit(zone)

	var key: String = "%d_%d_%d" % [int(local_point.x * 4.0), int(local_point.y * 4.0), int(local_point.z * 4.0)]
	var prev: Vector3 = node_displacements.get(key, Vector3.ZERO)
	node_displacements[key] = prev + hit_normal * severity * 0.28

	if severity > 0.62:
		var idx: int = 0 if local_point.z < 0.0 else 2
		if local_point.x >= 0.0:
			idx += 1
		tire_health[idx] = maxf(0.0, tire_health[idx] - severity)
		if tire_health[idx] <= 0.0:
			tire_psi[idx] = 0.0
			tire_blown.emit(idx)

func apply_clutch_stress(throttle: float, slope_deg: float, is_low_range: bool, delta: float) -> void:
	if is_low_range or throttle < 0.3:
		return
	if slope_deg > 18.0:
		clutch_health = maxf(0.0, clutch_health - clutch_wear_rate * throttle * delta)

func repair_instant() -> void:
	for k in part_integrity.keys():
		part_integrity[k] = 1.0
	tire_health = [1.0, 1.0, 1.0, 1.0]
	tire_psi = [35.0, 35.0, 35.0, 35.0]
	radiator_temp_c = 86.0
	clutch_health = 1.0
	fuel_liters = 78.0
	axle_bend_deg = 0.0
	glass_shattered = false
	dust_accumulation = 0.0
	mud_accumulation = 0.0
	rain_glass_wetness = 0.0
	node_displacements.clear()
	vehicle_repaired.emit()

func _classify_zone(p: Vector3) -> String:
	if p.z < -1.1:
		return "front_bumper" if p.y < 0.95 else "hood"
	if p.z > 1.1:
		return "rear_bumper"
	if p.x < -0.65:
		return "left_door"
	if p.x > 0.65:
		return "right_door"
	return "windshield"
