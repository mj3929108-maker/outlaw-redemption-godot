extends Node
## Quests, Interactive Branching Dialogue & GOAP AI Planner (خلاص الخارجين عن القانون)
## Drives main/side quests, civilian weather/danger/Azan reactions, and tactical enemy cover selection.

signal quest_completed(quest_id: String)
signal dialogue_opened(speaker_ar: String, text_ar: String)
signal goap_goal_selected(agent_name: String, goal: String)

var quests: Array[Dictionary] = [
	{ "id": "m_intro", "title_ar": "بداية الرحلة واستكشاف العالم", "type": "main", "done": false },
]

var weather_is_raining: bool = false
var azan_is_playing: bool = false
var active_threat_pos: Vector3 = Vector3.ZERO
var threat_active: bool = false

func complete_quest(quest_id: String) -> void:
	for q in quests:
		if str(q.get("id", "")) == quest_id and not bool(q.get("done", false)):
			q["done"] = true
			quest_completed.emit(quest_id)
			return

func trigger_dialogue(speaker_ar: String, text_ar: String) -> void:
	dialogue_opened.emit(speaker_ar, text_ar)

func evaluate_civilian_goap(agent_name: String) -> String:
	var goal := "patrol_market"
	if threat_active:
		goal = "flee_to_safe_building"
	elif azan_is_playing:
		goal = "walk_to_mosque"
	elif weather_is_raining:
		goal = "seek_shelter_indoors"
	goap_goal_selected.emit(agent_name, goal)
	return goal

func evaluate_enemy_tactical_goap(agent_name: String, hp_ratio: float, ammo_count: int) -> String:
	var goal := "flank_player"
	if hp_ratio < 0.35:
		goal = "take_cover_and_heal"
	elif ammo_count <= 0:
		goal = "take_cover_and_reload"
	elif threat_active:
		goal = "suppress_from_cover"
	goap_goal_selected.emit(agent_name, goal)
	return goal
