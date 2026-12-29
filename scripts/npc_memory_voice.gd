extends Node
## Living AI NPC Memory & Contextual Dialogue Runtime (خلاص الخارجين عن القانون)

signal npc_replied(npc_id: String, text_ar: String, emotion: String)

var _memories: Dictionary = {}

func remember(npc_id: String, fact: String) -> void:
	if not _memories.has(npc_id):
		_memories[npc_id] = []
	var arr: Array = _memories[npc_id]
	arr.append(fact)
	if arr.size() > 12:
		arr.pop_front()

func get_memory_summary(npc_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	if _memories.has(npc_id):
		for m in _memories[npc_id]:
			out.append(str(m))
	return out

func respond_offline(npc_id: String, player_line: String) -> void:
	remember(npc_id, player_line)
	var mem_count := get_memory_summary(npc_id).size()
	var reply := "أهلاً بك! أتذكر محادثاتنا السابقة (%d)." % mem_count
	npc_replied.emit(npc_id, reply, "friendly")
