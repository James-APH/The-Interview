class_name CameraControllerComponent extends Node

@export_category("Body")
@export var camera: Camera3D
@export var body: CharacterBody3D


@export_category("Mouse Settings")
@export_range(0.0, 1.0, 0.01) var mouse_sensitivity_x: float = 0.1
@export_range(0.0, 1.0, 0.01) var mouse_sensitivity_y: float = 0.1
@export var rotation_lower_limit: float = -60.0
@export var rotation_upper_limit: float = 60.0


func _ready() -> void:
	assert(body != null)
	assert(camera != null)


func move(event: InputEventMouseMotion) -> void:
	body.rotation_degrees.y -= event.relative.x * mouse_sensitivity_x
	camera.rotation_degrees.x -= event.relative.y * mouse_sensitivity_y
	camera.rotation_degrees.x = clamp(camera.rotation_degrees.x, rotation_lower_limit, rotation_upper_limit)


func hide_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func show_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
