extends CanvasLayer

@onready var mainSong: AudioStreamPlayer = $mainSong

# set the players first checkpoint 
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS	
	mainSong.play()
	
func go_to_main_menu() -> void:
	get_tree().paused = false

	var title_scene: PackedScene = load("res://Menu/credits.tscn") as PackedScene

	if title_scene == null:
		push_error("Failed to load res://Menu/credits.tscn")
		return

	var error := get_tree().change_scene_to_packed(title_scene)
	if error != OK:
		push_error("Failed to change to the credits. Error code: %s" % error)
