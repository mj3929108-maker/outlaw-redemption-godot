extends Node
## Multi-Animation State Machine (Walk, Run, Jump, Crouch, Prone, Two-Hand Aim, Holster, Swim, Pray)
## Automatically binds imported AnimationPlayer clips from Sketchfab .glb rigs.

enum PoseState { IDLE, WALK, RUN, JUMP, CROUCH, PRONE, AIM_TWO_HAND, SWIM, PRAY }

@export var animation_player_path: NodePath
@export var holster_back_node: NodePath
@export var holster_hip_node: NodePath

var anim_player: AnimationPlayer
var current_state: PoseState = PoseState.IDLE

const STATE_CLIP_MAP := {
	PoseState.IDLE: ["idle", "Idle", "stand"],
	PoseState.WALK: ["walk", "Walk", "walking"],
	PoseState.RUN: ["run", "Run", "sprint"],
	PoseState.JUMP: ["jump", "Jump"],
	PoseState.CROUCH: ["crouch", "Crouch"],
	PoseState.PRONE: ["prone", "crawl"],
	PoseState.AIM_TWO_HAND: ["aim", "rifle_aim", "shoot"],
	PoseState.SWIM: ["swim", "Swim"],
	PoseState.PRAY: ["pray", "kneel"],
}

func _ready() -> void:
	if not animation_player_path.is_empty():
		anim_player = get_node_or_null(animation_player_path) as AnimationPlayer

func transition_to(next_state: PoseState) -> void:
	if current_state == next_state:
		return
	current_state = next_state
	if anim_player == null:
		return
	for clip in STATE_CLIP_MAP.get(next_state, []):
		if anim_player.has_animation(clip):
			anim_player.play(clip, 0.18)
			return
