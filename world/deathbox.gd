@tool
extends Node3D

@export var death_scene: PackedScene

@export var collision_shape: Shape3D:
	set(value):
		collision_shape = value
		_update_shape()

func _ready() -> void:
	_update_shape()

func _update_shape() -> void:
	if not is_node_ready():
		await ready
	if has_node("Area3D/CollisionShape3D"):
		$Area3D/CollisionShape3D.shape = collision_shape
		$Area3D/CollisionShape3D.debug_color = Color(0.738, 0.266, 0.435, 1.0)
func _on_area_3d_body_entered(body: Node3D) -> void:
	if Engine.is_editor_hint():
		return
		
	if body is CharacterBody3D and body.has_method("_on_movement_component_step"):
		var death_overlay := death_scene.instantiate()
		get_tree().current_scene.add_child(death_overlay)
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
