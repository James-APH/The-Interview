extends CanvasLayer

# **add the desired scenes in the inspector
@export var game_scene: PackedScene
@export var credits_scene: PackedScene
@export var controls_scene: PackedScene
@export var options_scene: PackedScene

@onready var menu_root: Control = $Root

var active_submenu: CanvasLayer = null

#This code is very similar to the pause menu
func _ready() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN) # Set it to full screen by default
	Transition.fade_action(0,3)
	menu_root.show()	


func play_game() -> void:
	if game_scene == null:
		push_error("Game scene has not been assigned.")
		return
	$mainSong.stop()
	%start_game.play()
	Transition.change_scene_with_fade(game_scene,1.6,2,true)


func open_submenu(scene: PackedScene) -> void:
	if scene == null:
		push_error("Submenu scene has not been assigned.")
		return

	menu_root.hide()

	active_submenu = scene.instantiate() as CanvasLayer #spawn a sub-menu

	if active_submenu == null:
		push_error("Submenu scene root must be a CanvasLayer.")
		menu_root.show()
		return

	add_child(active_submenu)

	if active_submenu.has_signal("back_requested"):
		active_submenu.connect(
			"back_requested",
			Callable(self, "return_to_main_menu")
		)


func return_to_main_menu() -> void:
	if active_submenu != null:
		active_submenu.queue_free()
		active_submenu = null

	menu_root.show()

func open_credits() -> void:
	open_submenu(credits_scene)

func open_controls() -> void:
	open_submenu(controls_scene)

func open_options() -> void:
	open_submenu(options_scene)

func exit_game() -> void:
	get_tree().quit()
