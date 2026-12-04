extends CanvasLayer

@onready var mainSong: AudioStreamPlayer = $mainSong
# set the players first checkpoint 
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS	
	mainSong.play()

func restart() -> void:
	Transition.fade_action(1,2)
	get_tree().reload_current_scene()
	
func go_to_main_menu() -> void:
	get_tree().paused = false

	var title_scene: PackedScene = load("res://Menu/title_screen.tscn") as PackedScene

	if title_scene == null:
		push_error("Failed to load res://Menu/title_screen.tscn")
		return

	var error := get_tree().change_scene_to_packed(title_scene)
	if error != OK:
		push_error("Failed to change to the title_screen. Error code: %s" % error)

func exit_game() -> void:
	get_tree().quit()		
