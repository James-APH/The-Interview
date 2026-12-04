
extends CanvasLayer

#Create a signal to allow going back to the previous page
signal back_requested

#Change how much each arrow increases the volume by
@export_range(1.0, 20.0, 1.0) var volume_step: float = 5.0

#Brightness changes
@export_range(1.0, 20.0, 1.0) var brightness_step: float = 5.0

#Assign the custom checkbox textures
@export var checkbox_checked_texture: Texture2D
@export var checkbox_unchecked_texture: Texture2D

# Gain access to the buttons
# Master controls
@onready var master_slider: HSlider = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/MasterMarginContainer/MasterControllerContainer/MasterContainer/MasterSlider
@onready var master_percent: Label = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/MasterMarginContainer/MasterControllerContainer/MasterPercent
@onready var master_left: Button = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/MasterMarginContainer/MasterControllerContainer/MasterContainer/MasterArrowLButton
@onready var master_right: Button = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/MasterMarginContainer/MasterControllerContainer/MasterContainer/MasterArrowRButton


# Sound controls
@onready var sound_slider: HSlider = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/SoundMarginContainer/SoundControllerContainer/SoundContainer/SoundSlider
@onready var sound_percent: Label = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/SoundMarginContainer/SoundControllerContainer/SoundPercent
@onready var sound_left: Button = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/SoundMarginContainer/SoundControllerContainer/SoundContainer/SoundArrowLButton
@onready var sound_right: Button = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/SoundMarginContainer/SoundControllerContainer/SoundContainer/SoundArrowRButton


# Music controls
@onready var music_slider: HSlider = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/MusicMarginContainer/MusicControllerContainer/MusicContainer/MusicSlider
@onready var music_percent: Label = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/MusicMarginContainer/MusicControllerContainer/MusicPercent
@onready var music_left: Button = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/MusicMarginContainer/MusicControllerContainer/MusicContainer/MusicArrowLButton
@onready var music_right: Button = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/MusicMarginContainer/MusicControllerContainer/MusicContainer/MusicArrowRButton

@onready var brightness_slider: HSlider = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/BrightnessMarginContainer/BrightnessControllerContainer/BrightnessContainer/BrightnessSlider
@onready var brightness_percent: Label = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/BrightnessMarginContainer/BrightnessControllerContainer/BrightnessPercent
@onready var brightness_left: Button = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/BrightnessMarginContainer/BrightnessControllerContainer/BrightnessContainer/BrightnessArrowLButton
@onready var brightness_right: Button = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/KeyboardControllerContainer/MarginContainer2/ControllerContainer2/BrightnessMarginContainer/BrightnessControllerContainer/BrightnessContainer/BrightnessArrowRButton
# Check boxes
@onready var fullscreen_button: Button = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/VBoxContainer/MarginContainer/KeyboardControllerContainer/MarginContainer/MasterArrowRButton
@onready var fullscreen_texture: TextureRect = $Root/Background/Panel/VBoxContainer/PanelContainer/VBoxContainer/VBoxContainer/MarginContainer/KeyboardControllerContainer/MarginContainer/MasterArrowRButton/TextureRect

#This looks awful from a coding standpoint. But this is basically just connecting the signals.
#I could have done it all manually, but by leaving it abstract it allows each button to be setup quickly.
#Especially useful if there are more buttons in the future.
func _ready() -> void:
	setup_volume_control(master_slider, master_percent, master_left, master_right, "Master")
	setup_volume_control(sound_slider, sound_percent, sound_left, sound_right, "Sound")
	setup_volume_control(music_slider, music_percent, music_left, music_right, "Background")
	setup_brightness_control(brightness_slider, brightness_percent, brightness_left, brightness_right)

	setup_button_feedback(master_left)
	setup_button_feedback(master_right)
	setup_button_feedback(sound_left)
	setup_button_feedback(sound_right)
	setup_button_feedback(music_left)
	setup_button_feedback(music_right)
	setup_button_feedback(brightness_left)
	setup_button_feedback(brightness_right)
	
	setup_button_feedback(fullscreen_button)

	update_checkbox(fullscreen_texture, DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)


func setup_volume_control(slider: HSlider,percent_label: Label,left_button: Button,right_button: Button,bus_name: String) -> void:
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0

	var bus_index := AudioServer.get_bus_index(bus_name)

	if bus_index == -1:
		push_error("Audio bus not found: " + bus_name)
		return

	# Initialize the slider from the current audio bus volume.
	slider.set_value_no_signal(AudioServer.get_bus_volume_linear(bus_index) * 100.0)

	update_volume_display(slider.value, percent_label)

	# Connects the slider's value change to the callback function with extra parameters
	slider.value_changed.connect(func(value: float) -> void:
			#when the signal is recieved call the following function using it and the extra parameters.
			_on_volume_changed(value, percent_label, bus_index)
	)

	# Connects the left_button's pressed to change the slider value
	left_button.pressed.connect(func() -> void:
			slider.value = maxf(slider.min_value,slider.value - volume_step)
	)
	
	# Connects the right_button's pressed to change the slider value
	right_button.pressed.connect(func() -> void:
			slider.value = minf(slider.max_value,slider.value + volume_step)
	)

# Change the volume of the volume bus
func _on_volume_changed(value: float,percent_label: Label,bus_index: int) -> void:
	AudioServer.set_bus_volume_linear(bus_index,value / 100.0)
	update_volume_display(value, percent_label)

# Update the volume display
func update_volume_display(value: float,percent_label: Label) -> void:
	percent_label.text = "%d%%" % roundi(value)

# Change the current windowed mode and update the result
func _on_fullscreen_pressed() -> void:
	var is_fullscreen := (DisplayServer.window_get_mode()== DisplayServer.WINDOW_MODE_FULLSCREEN)

	if is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

	update_checkbox(fullscreen_texture,not is_fullscreen)

# Update the checkboxes
func update_checkbox(texture_rect: TextureRect, is_checked: bool) -> void:
	if is_checked:
		texture_rect.texture = checkbox_checked_texture
	else:
		texture_rect.texture = checkbox_unchecked_texture

func setup_brightness_control(slider: HSlider, percent_label: Label, left_button: Button, right_button: Button) -> void:
	slider.min_value = 50.0
	slider.max_value = 150.0
	slider.step = 1.0

	# Load the saved brightness from GameSettings (100 = 100%)
	slider.set_value_no_signal(float(GameSettings.brightness))
	update_volume_display(slider.value, percent_label)

	slider.value_changed.connect(func(value: float) -> void:
		_on_brightness_changed(value, percent_label)
	)

	left_button.pressed.connect(func() -> void:
		slider.value = maxf(slider.min_value, slider.value - brightness_step)
	)

	right_button.pressed.connect(func() -> void:
		slider.value = minf(slider.max_value, slider.value + brightness_step)
	)


func _on_brightness_changed(value: float, percent_label: Label) -> void:
	# Save to your GameSettings singleton
	GameSettings.brightness = roundi(value)

	# If we are currently in the 3D world (e.g. pause menu), update it live too
	var world_env := get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if world_env and world_env.environment:
		world_env.environment.adjustment_enabled = true
		world_env.environment.adjustment_brightness = GameSettings.brightness / 100.0

	update_volume_display(value, percent_label)
	
# Update the look of the buttons when hovered
func setup_button_feedback(button: Button) -> void:
	button.mouse_entered.connect(_on_button_mouse_entered.bind(button))
	button.mouse_exited.connect(_on_button_mouse_exited.bind(button))
	button.button_down.connect(_on_button_down.bind(button))
	button.button_up.connect(_on_button_up.bind(button))

func _on_button_mouse_entered(button: Button) -> void:
	button.set_meta("hovered", true)
	button.modulate = Color(1.12, 1.12, 1.12, 1.0)


func _on_button_mouse_exited(button: Button) -> void:
	button.set_meta("hovered", false)
	button.modulate = Color.WHITE

func _on_button_down(button: Button) -> void:
	button.modulate = Color(0.65, 0.65, 0.65, 1.0)

func _on_button_up(button: Button) -> void:
	if button.get_meta("hovered", false):
		button.modulate = Color(1.12, 1.12, 1.12, 1.0)
	else:
		button.modulate = Color.WHITE

func _on_back_button_pressed() -> void:
	back_requested.emit()
