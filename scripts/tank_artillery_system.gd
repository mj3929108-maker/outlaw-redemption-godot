extends RigidBody3D
## Tank & Heavy Artillery System — Tracked Drive, Independent Turret Yaw, Barrel Elevation, Recoil & Ballistic Shell

@export var max_drive_force: float = 48000.0
@export var turn_torque: float = 18000.0
@export var turret_turn_speed: float = 1.15
@export var barrel_elev_speed: float = 0.7
@export var barrel_min_deg: float = -8.0
@export var barrel_max_deg: float = 38.0
@export var shell_velocity: float = 180.0
@export var reload_duration: float = 2.6
@export var recoil_impulse: float = 8500.0
@export var is_static_artillery: bool = false

var _turret: Node3D = null
var _barrel: Node3D = null
var _muzzle: Node3D = null
var _barrel_pitch_deg: float = 4.0
var _reload_timer: float = 0.0
var _recoil_offset: float = 0.0
var _barrel_base_z: float = 0.0

signal shell_fired(muzzle_pos: Vector3, direction: Vector3)

func _ready() -> void:
	_turret = _find_part(["turret", "cannon_base", "head"])
	_barrel = _find_part(["barrel", "cannon", "gun", "tube"])
	_muzzle = _find_part(["muzzle", "tip"])
	if _barrel != null:
		_barrel_base_z = _barrel.position.z

func _find_part(keywords: Array) -> Node3D:
	for child in find_children("*", "Node3D", true, false):
		var lower := child.name.to_lower()
		for kw in keywords:
			if lower.contains(str(kw)):
				return child as Node3D
	return null

func _physics_process(delta: float) -> void:
	if _reload_timer > 0.0:
		_reload_timer = maxf(0.0, _reload_timer - delta)
	if not is_static_artillery:
		var fwd := Input.get_axis("move_back", "move_forward")
		var steer := Input.get_axis("move_right", "move_left")
		apply_central_force(-global_transform.basis.z * fwd * max_drive_force)
		apply_torque(Vector3.UP * steer * turn_torque)
	if _turret != null:
		var tyaw := Input.get_axis("turret_right", "turret_left")
		_turret.rotate_y(tyaw * turret_turn_speed * delta)
	if _barrel != null:
		var elev := Input.get_axis("barrel_down", "barrel_up")
		_barrel_pitch_deg = clampf(_barrel_pitch_deg + elev * barrel_elev_speed * 45.0 * delta, barrel_min_deg, barrel_max_deg)
		_barrel.rotation_degrees.x = _barrel_pitch_deg
		_recoil_offset = lerpf(_recoil_offset, 0.0, clampf(delta * 5.0, 0.0, 1.0))
		_barrel.position.z = _barrel_base_z + _recoil_offset
	if Input.is_action_just_pressed("tank_fire_shell") and _reload_timer <= 0.0:
		fire_shell()

func fire_shell() -> void:
	_reload_timer = reload_duration
	_recoil_offset = 0.55
	var origin := _muzzle.global_position if _muzzle != null else global_position + Vector3(0, 2.2, 0)
	var dir := -(_barrel.global_transform.basis.z if _barrel != null else global_transform.basis.z).normalized()
	apply_central_impulse(-dir * recoil_impulse)
	shell_fired.emit(origin, dir)
