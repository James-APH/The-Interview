
extends CanvasLayer

@onready var fade_rect: ColorRect = $ColorRect

var transitioning := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100

	fade_rect.color = Color.BLACK
	fade_rect.color.a = 0.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func fade_action(fade_out_duration: float = 0.25, fade_in_duration: float = 0.25) -> void:
	if transitioning:
		return

	transitioning = true
	fade_rect.color.a = 0.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween_out := create_tween()
	tween_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween_out.tween_property(fade_rect, "color:a", 1.0, fade_out_duration)
	await tween_out.finished

	var tween_in := create_tween()
	tween_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween_in.tween_property(fade_rect, "color:a", 0.0, fade_in_duration)
	await tween_in.finished

	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transitioning = false
	
func change_scene_with_fade(target_scene: PackedScene, fade_out_duration, fade_in_duration) -> void:
	GameSettings.isFadein = true
	if transitioning:
		return

	transitioning = true

	var tree := get_tree()
	tree.paused = true

	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_rect.color.a = 0.0

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(
		fade_rect,
		"color:a",
		1.0,
		fade_out_duration
	)

	await tween.finished

	# Change scenes while the persistent overlay stays black.
	tree.paused = false
	var error := tree.change_scene_to_packed(target_scene)

	if error != OK:
		transitioning = false
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return

	# Wait until the new scene has entered the tree.
	await tree.scene_changed

	# Reveal the new scene.
	var fade_in := create_tween()
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transitioning = false	
	fade_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_in.tween_property(
		fade_rect,
		"color:a",
		0.0,
		fade_in_duration
	)

	await fade_in.finished

	#fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	#transitioning = false
	GameSettings.isFadein = false	
