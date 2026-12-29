extends Node
## Ultra-Smooth 60 FPS Mobile Auto-Device Tier Optimizer (Low / Medium / Ultra)

enum Tier { LOW, MEDIUM, ULTRA }

var current_tier: Tier = Tier.LOW
const DEFAULT_VISIBILITY_RANGE: float = 200.0

func _ready() -> void:
	Engine.physics_ticks_per_second = 60
	Engine.max_fps = 60
	var vp := get_viewport()
	if vp:
		RenderingServer.viewport_set_use_occlusion_culling(vp.get_viewport_rid(), true)
	auto_detect_tier()
	call_deferred("_enforce_scene_visibility_ranges")

func _enforce_scene_visibility_ranges() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is GeometryInstance3D:
			var geo := cur as GeometryInstance3D
			if geo.visibility_range_end <= 0.0 or geo.visibility_range_end > DEFAULT_VISIBILITY_RANGE:
				geo.visibility_range_end = DEFAULT_VISIBILITY_RANGE
		for child in cur.get_children():
			stack.append(child)

func auto_detect_tier() -> void:
	var ram_mb := OS.get_static_memory_usage() / (1024 * 1024)
	if OS.get_processor_count() <= 4 or ram_mb > 1800:
		apply_tier(Tier.LOW)
	elif OS.get_processor_count() >= 8:
		apply_tier(Tier.ULTRA)
	else:
		apply_tier(Tier.MEDIUM)

func apply_tier(tier: Tier) -> void:
	current_tier = tier
	var vp := get_viewport()
	match tier:
		Tier.LOW:
			vp.scaling_3d_scale = 0.72
			vp.msaa_3d = Viewport.MSAA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
		Tier.MEDIUM:
			vp.scaling_3d_scale = 0.85
			vp.msaa_3d = Viewport.MSAA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
		Tier.ULTRA:
			vp.scaling_3d_scale = 0.95
			vp.msaa_3d = Viewport.MSAA_2X
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
