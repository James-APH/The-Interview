
extends CanvasLayer

# **add the desired scenes in the inspector
@export var controls_scene: PackedScene
@export var options_scene: PackedScene

@onready var menu_root: Control = $Root

var active_submenu: CanvasLayer = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("pause_menu") and GameSettings.isFadein == false:
		if not get_tree().paused: #If its currently unpaused, open the menu
			pause_game()
		elif active_submenu != null: #If there is currently a sub-menu open, return to the pause menu 
			return_to_pause_menu()
		else: # Resume the game
			resume_game() 


func pause_game() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE	
	get_tree().paused = true
	active_submenu = null
	show()


func resume_game() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hide()

# close the current sub-menu and return to the root
func return_to_pause_menu() -> void:
	if active_submenu != null:
		active_submenu.queue_free()
		active_submenu = null

	menu_root.show()


func open_submenu(scene: PackedScene) -> void:
	if scene == null:
		return

	menu_root.hide() #Hide the pause menu but keep it running in the background so it can be returned to
	active_submenu = scene.instantiate() as CanvasLayer #spawn the new submenu

	# Debug tool
	if active_submenu == null:
		push_error("Submenu scene root must be a CanvasLayer.")
		menu_root.show()
		return

	add_child(active_submenu)

	if active_submenu.has_signal("back_requested"):
		active_submenu.connect(
			"back_requested",
			Callable(self, "return_to_pause_menu")
		)


func open_controls() -> void:
	open_submenu(controls_scene)

func open_options() -> void:
	open_submenu(options_scene)

# This was an odd error. I tried to use the export variable for the title screen similar to the controls menu.
# However this was giving an error. I had to hard code the files location instead.
# Lots of debugging because this took me a LONG time to figure out...
func go_to_main_menu() -> void:
	get_tree().paused = false

	var title_scene: PackedScene = load("res://Menu/TitleScreen.tscn") as PackedScene

	if title_scene == null:
		push_error("Failed to load res://Menu/TitleScreen.tscn")
		return

	var error := get_tree().change_scene_to_packed(title_scene)
	if error != OK:
		push_error("Failed to change to the title screen. Error code: %s" % error)


func exit_game() -> void:
	get_tree().quit()		
