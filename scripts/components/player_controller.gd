extends CharacterBody3D

@onready var input_component: InputComponent \
	= $Components/InputComponent
@onready var movement_component: MovementComponent \
	= $Components/MovementComponent
@onready var camera_controller: CameraControllerComponent \
	= $Components/CameraControllerComponent
@onready var interact_component: InteractComponent \
	= $Components/InteractComponent

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		camera_controller.move(event)
	if event.is_action_pressed("ui_cancel"):
		camera_controller.hide_mouse()

func _physics_process(delta: float) -> void:
	input_component.update()
	var input = input_component.get_input()
	movement_component.input_direction = input["direction"]
	movement_component.jump_pressed = input["jump_pressed"]
	movement_component.sneak_pressed = input["sneak_pressed"]
	movement_component.tick(delta)
