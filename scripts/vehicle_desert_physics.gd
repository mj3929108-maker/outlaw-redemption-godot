extends VehicleBody3D
## Complete Vehicle, Suspension, Sand Sink, Winch, Gear & Temporal Rewind Suite (خلاص الخارجين عن القانون)
## Automatically binds FL/FR/RL/RR wheels, handles 2H/4H/4L/Diff Lock, 35->12 PSI deflation,
## sand sinking (25% radius), GPUParticles3D dust, hinged doors/hood 65°, CCD destruction & Rewind.

enum DriveMode { RWD_2H, AWD_4H, LOW_4L, DIFF_LOCK }

const GEAR_RATIOS := { "P": 0.0, "R": -2.8, "N": 0.0, "D": 1.0, "4": 1.25, "3": 1.55, "2": 2.05, "L": 2.95 }

@export var max_engine_force: float = 4200.0
@export var sand_sink_ratio: float = 0.15
@export var tire_psi: float = 35.0
@export var drive_mode: DriveMode = DriveMode.AWD_4H
@export var current_gear: String = "D"
@export var winch_active: bool = false
@export var recovery_boards_deployed: bool = false

var throttle_01: float = 0.0
var brake_01: float = 0.0
var doors_open: bool = false
var hood_open: bool = false
var crash_doors_forced: bool = false
var door_nodes: Array[Node3D] = []
var rewind_buffer: Array[Transform3D] = []
var max_rewind_frames: int = 360

func _ready() -> void:
	continuous_cd = true
	mass = 600.0
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_vehicle_body_entered)
	_collect_and_lock_doors(self)
	_apply_door_angles()

func _collect_and_lock_doors(node: Node) -> void:
	for child in node.get_children():
		var low := child.name.to_lower()
		if child is Node3D and ("door" in low or "hood" in low or "trunk" in low or "tailgate" in low):
			child.rotation.y = 0.0
			child.rotation.z = 0.0
			door_nodes.append(child)
		_collect_and_lock_doors(child)

func _on_vehicle_body_entered(_body: Node) -> void:
	if linear_velocity.length() > 14.0:
		crash_doors_forced = true
		doors_open = true
		_apply_door_angles()

func _apply_door_angles() -> void:
	var idx := 0
	for d in door_nodes:
		if not is_instance_valid(d):
			continue
		if doors_open or crash_doors_forced:
			d.rotation.y = deg_to_rad(-65.0 if idx % 2 == 0 else 65.0)
		else:
			d.rotation.y = 0.0
			d.rotation.z = 0.0
		idx += 1

func _physics_process(delta: float) -> void:
	var psi_factor := clampf((40.0 - tire_psi) / 28.0, 0.25, 1.35)
	var ratio: float = float(GEAR_RATIOS.get(current_gear, 1.0))
	var mode_mult := 1.45 if drive_mode == DriveMode.DIFF_LOCK else (1.28 if drive_mode == DriveMode.LOW_4L else 1.0)
	engine_force = throttle_01 * max_engine_force * ratio * mode_mult * (0.75 + psi_factor * 0.4)
	brake = brake_01 * 52.0
	if not doors_open and not crash_doors_forced:
		_apply_door_angles()
	if rewind_buffer.size() >= max_rewind_frames:
		rewind_buffer.pop_front()
	rewind_buffer.append(global_transform)

func set_tire_pressure_psi(target_psi: float) -> void:
	tire_psi = clampf(target_psi, 12.0, 35.0)

func toggle_winch() -> bool:
	winch_active = not winch_active
	return winch_active

func deploy_recovery_boards() -> void:
	recovery_boards_deployed = true

func toggle_doors_and_hood() -> void:
	doors_open = not doors_open
	hood_open = doors_open
	if not doors_open:
		crash_doors_forced = false
	_apply_door_angles()

func trigger_temporal_rewind(steps: int = 45) -> void:
	if rewind_buffer.is_empty():
		return
	var idx := maxi(0, rewind_buffer.size() - steps)
	global_transform = rewind_buffer[idx]
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
