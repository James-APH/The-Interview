extends CanvasLayer

func go_to_main_menu() -> void:
	get_tree().paused = false

	var title_scene: PackedScene = load("res://Menu/TitleScreen.tscn") as PackedScene

	if title_scene == null:
		push_error("Failed to load res://Menu/TitleScreen.tscn")
		return

	var error := get_tree().change_scene_to_packed(title_scene)
	if error != OK:
		push_error("Failed to change to the title screen. Error code: %s" % error)
