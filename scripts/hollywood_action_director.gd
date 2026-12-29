extends Node
## AI Hollywood Action Director — Bullet-Time, Dramatic Framing & Dynamic FOV

@export var slowmo_scale: float = 0.25
@export var normal_fov: float = 60.0
@export var action_fov: float = 74.0

var bullet_time_active: bool = false

func trigger_bullet_time(duration_sec: float = 2.6) -> void:
	bullet_time_active = true
	Engine.time_scale = slowmo_scale
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		cam.fov = lerpf(cam.fov, action_fov, 0.5)
	await get_tree().create_timer(duration_sec * slowmo_scale).timeout
	Engine.time_scale = 1.0
	bullet_time_active = false
	if cam != null:
		cam.fov = normal_fov

func toggle_bullet_time() -> void:
	if bullet_time_active:
		Engine.time_scale = 1.0
		bullet_time_active = false
	else:
		Engine.time_scale = slowmo_scale
		bullet_time_active = true
