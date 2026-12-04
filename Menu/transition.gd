extends CanvasLayer

@onready var fade_rect: ColorRect = $ColorRect

var transitioning := false
var active_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100

	fade_rect.color = Color.BLACK
	fade_rect.color.a = 0.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func cancel_transition() -> void:
	if active_tween != null and active_tween.is_valid():
		active_tween.kill()
	active_tween = null
	transitioning = false
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func fade_action(fade_out_duration: float = 0.25, fade_in_duration: float = 0.25) -> void:
	if transitioning:
		return

	transitioning = true
	fade_rect.color.a = 0.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	active_tween = create_tween()
	active_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	active_tween.tween_property(fade_rect, "color:a", 1.0, fade_out_duration)
	await active_tween.finished

	# Stop here if cancel_transition() killed the tween mid-await
	if not transitioning:
		return

	active_tween = create_tween()
	active_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	active_tween.tween_property(fade_rect, "color:a", 0.0, fade_in_duration)
	await active_tween.finished

	if not transitioning:
		return

	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transitioning = false


func change_scene_with_fade(target_scene: PackedScene, fade_out_duration: float, fade_in_duration: float, interrupt: bool = false) -> void:
	if transitioning:
		if interrupt:
			cancel_transition()
		else:
			return

	GameSettings.isFadein = true
	transitioning = true

	var tree := get_tree()
	tree.paused = true

	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	# Start from current alpha instead of snapping to 0.0 if interrupted mid-fade!
	var start_alpha := fade_rect.color.a
	fade_rect.color.a = start_alpha

	active_tween = create_tween()
	active_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	active_tween.tween_property(fade_rect, "color:a", 1.0, fade_out_duration)
	await active_tween.finished

	tree.paused = false
	var error := tree.change_scene_to_packed(target_scene)

	if error != OK:
		cancel_transition()
		GameSettings.isFadein = false
		return

	await tree.scene_changed

	active_tween = create_tween()
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transitioning = false
	active_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	active_tween.tween_property(fade_rect, "color:a", 0.0, fade_in_duration)
	await active_tween.finished

	GameSettings.isFadein = false
