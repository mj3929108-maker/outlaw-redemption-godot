extends CharacterBody3D
## Tactical Multi-Archetype AI Controller (NavigationAgent3D)
## Behaviors: patrol_chaser, ranged_kiter, flanker_orbiter, heavy_charger

@export var behavior: String = "patrol_chaser"
@export var max_health: float = 100.0
@export var move_speed: float = 6.0
@export var attack_damage: float = 18.0
@export var detect_radius: float = 42.0
@export var attack_range: float = 12.0

var current_health: float = 100.0
var telegraph_timer: float = 0.0
var archetypes_table: Array = [
	{
		"id": "watcher_machine",
		"nameAr": "آلي استطلاع سريع (Watcher)",
		"behavior": "patrol_chaser",
		"health": 120,
		"speed": 7.5,
		"damage": 18
	},
	{
		"id": "stalker_sniper",
		"nameAr": "آلي قناص متخفي (Stalker)",
		"behavior": "ranged_kiter",
		"health": 165,
		"speed": 6.8,
		"damage": 30
	},
	{
		"id": "ravager_charger",
		"nameAr": "آلي مفترس مدرع (Ravager)",
		"behavior": "heavy_charger",
		"health": 320,
		"speed": 8.6,
		"damage": 42
	}
]

@onready var nav_agent: NavigationAgent3D = get_node_or_null("NavigationAgent3D")
var target_player: Node3D = null

func _ready() -> void:
	current_health = max_health
	target_player = get_tree().get_first_node_in_group("player") as Node3D

func _physics_process(delta: float) -> void:
	if not target_player:
		return
	var offset := target_player.global_position - global_position
	var dist := offset.length()
	if dist > detect_radius:
		return

	var desired_dir := Vector3.ZERO
	match behavior:
		"ranged_kiter":
			if dist < attack_range * 0.6:
				desired_dir = -offset.normalized()
			elif dist > attack_range:
				desired_dir = offset.normalized()
		"flanker_orbiter":
			var tangent := Vector3(-offset.z, 0, offset.x).normalized()
			desired_dir = (tangent * 0.75 + offset.normalized() * 0.25).normalized()
		"heavy_charger":
			if telegraph_timer > 0.0:
				telegraph_timer -= delta
				desired_dir = Vector3.ZERO
			else:
				desired_dir = offset.normalized()
		_:
			desired_dir = offset.normalized()

	if nav_agent and nav_agent.is_navigation_finished() == false:
		nav_agent.target_position = global_position + desired_dir * 4.0
		var next_pos := nav_agent.get_next_path_position()
		velocity = (next_pos - global_position).normalized() * move_speed
	else:
		velocity = desired_dir * move_speed

	velocity.y = 0.0
	move_and_slide()

func apply_damage(amount: float) -> void:
	current_health = max(0.0, current_health - amount)
	if current_health <= 0.0:
		queue_free()
