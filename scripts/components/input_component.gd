class_name InputComponent extends Node

var move_dir: Vector2 = Vector2.ZERO
var jump_pressed: bool = false
var sneak_pressed: bool = false
var interact_pressed: bool = false
var escape_pressed: bool = false


func update() -> void:
	move_dir = Input.get_vector("left", "right", "forward", "backward")
	jump_pressed = Input.is_action_just_pressed("jump")
	sneak_pressed = Input.is_action_pressed("shift")
	interact_pressed = Input.is_action_pressed("interact")
	escape_pressed = Input.is_action_pressed("ui_cancel")


func get_input() -> Dictionary:
	return {
		"direction": move_dir,
		"jump_pressed": jump_pressed,
		"sneak_pressed": sneak_pressed,
		"interact_pressed": interact_pressed,
		"escape_pressed": escape_pressed,
	}
