extends RigidBody3D
## Heavy Machinery & Excavator/Crane Hydraulic Rig System

@export var drive_force: float = 36000.0
@export var swing_speed: float = 0.9
@export var hydraulic_speed: float = 0.85

var _cab: Node3D = null
var _boom: Node3D = null
var _arm: Node3D = null
var _bucket: Node3D = null
var _boom_deg: float = 0.0
var _arm_deg: float = 0.0
var _bucket_deg: float = 0.0

func _ready() -> void:
	_cab = _find_part(["cab", "turret", "upper", "house"])
	_boom = _find_part(["boom", "main_arm"])
	_arm = _find_part(["arm", "dipper", "stick"])
	_bucket = _find_part(["bucket", "scoop", "blade", "fork"])

func _find_part(keywords: Array) -> Node3D:
	for child in find_children("*", "Node3D", true, false):
		var lower := child.name.to_lower()
		for kw in keywords:
			if lower.contains(str(kw)):
				return child as Node3D
	return null

func _physics_process(delta: float) -> void:
	var fwd := Input.get_axis("move_back", "move_forward")
	var steer := Input.get_axis("move_right", "move_left")
	apply_central_force(-global_transform.basis.z * fwd * drive_force)
	apply_torque(Vector3.UP * steer * drive_force * 0.4)
	if _cab != null and Input.is_action_pressed("turret_left"):
		_cab.rotate_y(swing_speed * delta)
	elif _cab != null and Input.is_action_pressed("turret_right"):
		_cab.rotate_y(-swing_speed * delta)
	if _boom != null:
		var b := Input.get_axis("barrel_down", "barrel_up")
		_boom_deg = clampf(_boom_deg + b * hydraulic_speed * 42.0 * delta, -30.0, 55.0)
		_boom.rotation_degrees.x = _boom_deg
	if _arm != null:
		_arm.rotation_degrees.x = clampf(_arm_deg, -45.0, 45.0)
	if _bucket != null:
		_bucket.rotation_degrees.x = clampf(_bucket_deg, -60.0, 60.0)
