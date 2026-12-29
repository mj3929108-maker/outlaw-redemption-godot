extends CharacterBody3D
## Fixed-Wing Aircraft & Helicopter Aerodynamics (Lift / Drag / Thrust / Rotors / Gear)

@export var is_helicopter: bool = false
@export var max_thrust: float = 82.0
@export var lift_coefficient: float = 0.065
@export var drag_coefficient: float = 0.018
@export var pitch_rate: float = 1.6
@export var roll_rate: float = 2.1
@export var yaw_rate: float = 1.2

var throttle: float = 0.0
var airspeed: float = 0.0
var landing_gear_down: bool = true
var main_rotor: Node3D = null
var tail_rotor: Node3D = null

func _ready() -> void:
	main_rotor = find_child("*MainRotor*", true, false) as Node3D
	tail_rotor = find_child("*TailRotor*", true, false) as Node3D

func _physics_process(delta: float) -> void:
	var t_in := Input.get_axis("throttle_down", "throttle_up")
	throttle = clampf(throttle + t_in * delta * 0.6, 0.0, 1.0)
	var pitch_in := Input.get_axis("pitch_down", "pitch_up")
	var roll_in := Input.get_axis("move_left", "move_right")
	var yaw_in := Input.get_axis("yaw_right", "yaw_left")
	rotate_object_local(Vector3.RIGHT, pitch_in * pitch_rate * delta)
	rotate_object_local(Vector3.FORWARD, roll_in * roll_rate * delta)
	rotate_object_local(Vector3.UP, yaw_in * yaw_rate * delta)
	if is_helicopter:
		var lift := throttle * 16.0
		velocity.y = lerpf(velocity.y, lift - 9.81, delta * 3.0)
		velocity += -global_transform.basis.z * throttle * 26.0 * delta
		if main_rotor:
			main_rotor.rotate_y(delta * (8.0 + throttle * 24.0))
		if tail_rotor:
			tail_rotor.rotate_x(delta * (14.0 + throttle * 28.0))
	else:
		var forward := -global_transform.basis.z
		airspeed = maxf(0.0, airspeed + (throttle * max_thrust - drag_coefficient * airspeed * airspeed) * delta)
		var lift_force := lift_coefficient * airspeed * airspeed
		velocity = forward * airspeed + Vector3.UP * (lift_force - 9.81) * delta * 12.0
	if Input.is_action_just_pressed("gear_up"):
		landing_gear_down = not landing_gear_down
	move_and_slide()
