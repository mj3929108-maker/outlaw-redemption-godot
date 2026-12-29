extends Node
## Health, Stamina, Hunger, Thirst & Weather Exposure Survival System (خلاص الخارجين عن القانون)

signal vitals_updated(hp: float, stamina: float, hunger: float, thirst: float)
signal player_exhausted()
signal player_defeated()

@export var health: float = 100.0
@export var stamina: float = 100.0
@export var hunger: float = 95.0
@export var thirst: float = 92.0
@export var weather_drain_multiplier: float = 1.0

var is_sprinting: bool = false

func _process(delta: float) -> void:
	var drain := weather_drain_multiplier * delta
	hunger = maxf(0.0, hunger - 0.14 * drain)
	thirst = maxf(0.0, thirst - 0.22 * drain)
	if is_sprinting:
		stamina = maxf(0.0, stamina - 12.0 * delta)
		if stamina <= 0.1:
			is_sprinting = false
			player_exhausted.emit()
	else:
		stamina = minf(100.0, stamina + 8.5 * delta)
	if hunger <= 0.0 or thirst <= 0.0:
		apply_damage(1.8 * delta)
	vitals_updated.emit(health, stamina, hunger, thirst)

func apply_damage(amount: float) -> void:
	health = maxf(0.0, health - maxf(0.0, amount))
	if health <= 0.0:
		player_defeated.emit()

func apply_fall_damage(impact_speed_mps: float) -> void:
	if impact_speed_mps > 9.5:
		apply_damage((impact_speed_mps - 9.5) * 6.5)

func consume_food(hunger_restore: float = 28.0, hp_restore: float = 8.0) -> void:
	hunger = minf(100.0, hunger + hunger_restore)
	health = minf(100.0, health + hp_restore)

func drink_water(thirst_restore: float = 34.0, stamina_restore: float = 18.0) -> void:
	thirst = minf(100.0, thirst + thirst_restore)
	stamina = minf(100.0, stamina + stamina_restore)
