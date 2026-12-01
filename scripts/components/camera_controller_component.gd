class_name CameraControllerComponent extends Node

@export var mouse_sensitivity: float = 0.0
@export var camera: Camera3D
@export var body: CharacterBody3D


func move(event: InputEventMouseMotion) -> void:
	if camera and body:
		body.rotation_degrees.y -= event.relative.x * mouse_sensitivity
		camera.rotation_degrees.x -= event.relative.y * mouse_sensitivity
		camera.rotation_degrees.x = clamp($Camera3D.rotation_degrees.x, -60.0, 60.0)
	else:
		printerr("camera or body not bound")

func hide_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func show_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
