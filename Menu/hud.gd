extends CanvasLayer

# Gain access to the buttons
@onready var double_jump_icon: TextureRect = $MarginContainer/MarginContainer/VBoxContainer2/PanelContainer/MarginContainer/AbilityBox/JumpBox/DoubleJumpIndicator
@onready var dash_icon: TextureRect = $MarginContainer/MarginContainer/VBoxContainer2/PanelContainer/MarginContainer/AbilityBox/DashBox/DashIcon
@onready var dash_bar: ProgressBar = $MarginContainer/MarginContainer/VBoxContainer2/PanelContainer/MarginContainer/AbilityBox/DashBox/DashCooldownBox/DashCooldownBar
@onready var timer_label: Label = $MarginContainer/MarginContainer2/VBoxContainer2/PanelContainer/TimerBox/Timer

# Store local access to the player
var player: CharacterBody2D
var elapsed_time: float = 0.0

# Gain access to players locomotion
var locomotion: Node2D

func setup() -> void:
	locomotion = player.get_node("Locomotion")
	
# update the timer and all the hud elements	
func _process(delta: float) -> void:
	elapsed_time += delta
	update_double_jump_indicator()
	update_dash_indicator()
	update_timer()
	
func update_double_jump_indicator() -> void:
	double_jump_icon.modulate = (
		Color.WHITE if player.can_double_jump
		else Color(0.4, 0.4, 0.4, 1.0)
	)
	

func update_dash_indicator() -> void:
	if locomotion.can_dash and locomotion.is_dash_off_cooldown:
		dash_bar.value = 100.0
		dash_icon.modulate = Color.WHITE
	else:
		var cooldown_progress = 1.0 - (locomotion.dash_cooldown_timer / locomotion.DASH_COOLDOWN)	
		dash_bar.value = clampf(cooldown_progress, 0.0, 1.0) * 100.0
		dash_icon.modulate = Color(0.4, 0.4, 0.4, 1.0)	
		
func update_timer() -> void:
	var total_seconds := int(elapsed_time)
	var minutes := total_seconds / 60.0
	var seconds := total_seconds % 60
	var miliseconds := int(fmod(elapsed_time, 1.0) * 100)

	timer_label.text = "%02d:%02d:%02d" % [minutes, seconds, miliseconds]		
