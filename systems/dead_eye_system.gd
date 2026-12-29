extends Node

class_name DeadEyeSystem

signal dead_eye_toggled(is_active: bool)

@export var slow_motion_scale: float = 0.2
@export var max_stamina: float = 100.0
@export var drain_rate: float = 15.0

var is_active: bool = false
var current_stamina: float = 100.0
var targets: Array[Marker3D] = []

@onready var color_rect: ColorRect = $CanvasLayer/SepiaOverlay

func _ready() -> void:
	current_stamina = max_stamina
	color_rect.visible = false

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("dead_eye_toggle"):
		toggle_dead_eye()
	
	if is_active and event.is_action_pressed("fire"):
		mark_target_at_crosshair()

func toggle_dead_eye() -> void:
	if not is_active and current_stamina <= 5.0: return
	
	is_active = !is_active
	Engine.time_scale = slow_motion_scale if is_active else 1.0
	color_rect.visible = is_active
	dead_eye_toggled.emit(is_active)
	
	if not is_active:
		execute_shots()

func _process(delta: float) -> void:
	if is_active:
		current_stamina -= drain_rate * delta
		if current_stamina <= 0:
			toggle_dead_eye()
	else:
		current_stamina = min(max_stamina, current_stamina + (drain_rate * 0.2 * delta))

func mark_target_at_crosshair() -> void:
	var camera = get_viewport().get_camera_3d()
	var space_state = camera.get_world_3d().direct_space_state
	var screen_center = get_viewport().get_visible_rect().size / 2
	
	var from = camera.project_ray_origin(screen_center)
	var to = from + camera.project_ray_normal(screen_center) * 100.0
	var query = PhysicsRayQueryParameters3D.create(from, to)
	var result = space_state.intersect_ray(query)
	
	if result:
		var marker = Marker3D.new()
		add_child(marker)
		marker.global_position = result.position
		targets.append(marker)
		# Trigger UI cross marker effect here

func execute_shots() -> void:
	for target in targets:
		fire_at_target(target.global_position)
		target.queue_free()
	targets.clear()

func fire_at_target(pos: Vector3) -> void:
	# Logic for spawning projectiles and playing sound
	print("DeadEye: Firing at ", pos)