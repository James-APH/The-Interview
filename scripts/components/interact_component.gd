class_name InteractComponent extends Node

@export var hold_time: float = 5.0
@export var ray: RayCast3D
@export var label: Label


var interaction_target = null
# HOLD_TIME -> interaction_hold_time
@export_range(0.0, 10.0, 0.1) var interaction_hold_time: float = 5.0
# HOLD_PROGRESS -> interaction_hold_progress
var interaction_hold_progress := 0.0
# HOLD_TARGET -> interaction_hold_target
var interaction_hold_target = null
# HOLD_LOCKED -> interaction_hold_locked
var interaction_hold_locked := false


var inventory: Array[String] = []
var hold_progress: float = 0.0
var hold_target: Node = null
var hold_locked: bool = false


func get_item() -> Node:
	if not ray.is_colliding():
		return null

	var target: Object = ray.get_collider()

	if not is_instance_valid(target):
		return null

	for candidate: Object in [target, target.get_parent()]:
		if candidate.has_method("interaction"):
			return candidate
	return null


	for candidate in [target, target.get_parent()]:
		if candidate.has_method("interaction"):
			return candidate

	return null


func update(delta: float, interact_pressed: bool) -> void:
	var target := get_item()
	if target == null:
		reset()
		return

	if not show_prompt(target):
		reset()
		return

	if not can_interact(target, interact_pressed):
		reset_hold(interact_pressed)
		return

	if hold_locked:
		return

	update_hold(target, delta)


func show_prompt(target: Node) -> bool:
	var prompt: String = target.get_prompt(self)
	if prompt == "":
		return false

	label.show()
	label.text = prompt
	return true


func can_interact(target: Node, interact_pressed: bool) -> bool:
	return target.can_interact(self) and interact_pressed


func update_hold(target: Node, delta: float) -> void:
	if target != hold_target:
		hold_progress = 0.0
		hold_target = target

	hold_progress += delta

	label.text += "  %.1f" % max(hold_time - hold_progress, 0.0)

	if hold_progress >= hold_time:
		perform_interaction(target)


func perform_interaction(target: Node) -> void:
	target.interaction(self)
	hold_progress = 0.0
	hold_target = null
	hold_locked = true


func reset() -> void:
	label.hide()
	reset_hold(false)


func reset_hold(interact_pressed: bool) -> void:
	hold_progress = 0.0
	hold_target = null

	if not interact_pressed:
		hold_locked = false


func pick_up_item(item_name: String) -> void:
	inventory.append(item_name)
	print("Inventory: ", inventory)
