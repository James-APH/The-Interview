extends CharacterBody3D

const GameEnums = preload("res://scripts/components/game_enums.gd")

@onready var input_component: InputComponent \
	= $InputComponent
@onready var movement_component: MovementComponent \
	= $MovementComponent
@onready var camera_controller: CameraControllerComponent \
	= $CameraControllerComponent
@onready var health_component: HealthComponent \
	= $HealthComponent
@onready var noise_component: NoiseComponent \
	= $NoiseComponent
@onready var take_damage_component: TakeDamageComponent \
	= $TakeDamageComponent

@onready var ray: RayCast3D = %RayCast3D
@onready var held_items: Node3D = $Camera3D/HeldItems
@onready var label: Label = $Label
@onready var footstep_player: AudioStreamPlayer3D = %FootstepPlayer
@onready var wet_footstep_player: AudioStreamPlayer3D = %WetFootstepPlayer


@export var death_scene: PackedScene
@export var step_distance := 2.2
var _distance_traveled := 0.0

var inventory: Array[String] = []
var hold_progress: float = 0.0
var hold_locked: bool = false
var hold_target: Node = null
var target = null
var is_indoors = true

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_held_item()
	label.hide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		camera_controller.move(event)
	if event.is_action_pressed("toggle_flashlight"):
		%Flashlight.toggle()

func _physics_process(delta: float) -> void:
	input_component.update()
	var input: Dictionary = input_component.get_input()
	movement_component.input_direction = input["direction"]
	movement_component.jump_pressed = input["jump_pressed"]
	movement_component.sneak_pressed = input["sneak_pressed"]
	movement_component.tick(delta)
	_handle_interact(delta)
	_handle_footsteps(delta)

func _get_item() -> Node:
	if not ray.is_colliding():
		return null
	var node = ray.get_collider()
	var depth := 0
	while is_instance_valid(node) and depth < 5:
		if node.has_method("interaction"):
			return node
		node = node.get_parent()
		depth += 1
	return null

func _handle_interact(delta: float) -> void:
	var target = _get_item()
	if target == null or target.get_prompt(self) == "":
		label.hide()
		hold_progress = 0.0
		hold_target = null
		return
	label.show()
	label.text = target.get_prompt(self)

	#missing item, already used or E not held, reset
	if not target.can_interact(self) or not Input.is_action_pressed("interact"):
		hold_progress = 0.0
		if not Input.is_action_pressed("interact"):
			hold_locked = false
		return
	if hold_locked:
		return

	if target != hold_target:
		hold_progress = 0.0
		hold_target = target

	hold_progress += delta
	if target.hold_time > 0:
		label.text += "  %.1f" % max(target.hold_time - hold_progress, 0.0)

	if hold_progress >= target.hold_time:
		target.interaction(self)
		hold_progress = 0.0
		hold_target = null
		hold_locked = true

func _update_held_item() -> void:
	var current = ""
	if not inventory.is_empty():
		current = inventory.back()
	for model in held_items.get_children():
		if model.name == current:
			model.visible = true
		else:
			model.visible = false
	if current == "":
		%gun.visible = true
		%gun.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		%gun.visible = false
		%gun.process_mode = Node.PROCESS_MODE_DISABLED

func _handle_footsteps(delta: float) -> void:
	# Only count distance when on the ground and moving
	if is_on_floor():
		var horizontal_speed := Vector2(velocity.x, velocity.z).length()
		if horizontal_speed > 0.2:
			_distance_traveled += horizontal_speed * delta
			if _distance_traveled >= step_distance:
				_distance_traveled = 0.0
				if is_indoors:
					footstep_player.play()
				else:
					wet_footstep_player.play()
		else:
			# Reset slightly so the first step plays quickly when starting to walk again
			_distance_traveled = step_distance * 0.75
	else:
		# Ready a landing step when hitting the floor
		_distance_traveled = step_distance * 0.85

func hide_label() -> void:
	label.hide()

func remove_item(item_name: String) -> void:
	inventory.erase(item_name)
	_update_held_item()

func pick_up_item(item_name: String) -> void:
	inventory.append(item_name)
	_update_held_item()
	print("Inventory: ", inventory)

func _on_health_component_died() -> void:
		var death_overlay := death_scene.instantiate()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE		
		get_tree().current_scene.add_child(death_overlay)
		get_tree().paused = true

func _on_health_component_health_changed(current_health: float) -> void:
	# TODO
	# if heal add green hue
	# if mob damage flash screen red and make owie sound?
	pass

func _on_gun_bang() -> void:
	noise_component.emit_signal("noise_emitted", global_position, GameEnums.NoiseIntensity.HIGH)

func _on_movement_component_step() -> void:
	noise_component.emit_signal("noise_emitted", global_position, GameEnums.NoiseIntensity.LOW)

func _on_movement_component_stomp() -> void:
	noise_component.emit_signal("noise_emitted", global_position, GameEnums.NoiseIntensity.MEDIUM)

func _on_take_damage_component_hurt() -> void:
	print("owie")
