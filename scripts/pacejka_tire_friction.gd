extends Node
## Pacejka 'Magic Formula' Tire Friction Model (خلاص الخارجين عن القانون)
## Calculates lateral slip angle, longitudinal slip ratio, and dynamic grip across Asphalt, Sand, Mud, and Snow.

@export var B: float = 10.0
@export var C: float = 1.9
@export var D: float = 1.0
@export var E: float = 0.97

enum SurfaceType { ASPHALT, SAND, MUD, SNOW, OFFROAD }

func calculate_grip_multiplier(surface: SurfaceType, tire_psi: float, is_diff_locked: bool) -> float:
	var base_friction: float = 1.0
	match surface:
		SurfaceType.ASPHALT: base_friction = 1.00
		SurfaceType.SAND: base_friction = 0.42 if tire_psi > 20.0 else 0.78
		SurfaceType.MUD: base_friction = 0.35 if not is_diff_locked else 0.72
		SurfaceType.SNOW: base_friction = 0.30
		SurfaceType.OFFROAD: base_friction = 0.68
	return base_friction

func evaluate_pacejka(slip_angle_deg: float, surface: SurfaceType, tire_psi: float, diff_lock: bool) -> float:
	var surface_scale = calculate_grip_multiplier(surface, tire_psi, diff_lock)
	var alpha = deg_to_rad(slip_angle_deg)
	var phi = (1.0 - E) * alpha + (E / B) * atan(B * alpha)
	return D * surface_scale * sin(C * atan(B * phi))
