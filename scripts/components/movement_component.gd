class_name MovementComponent extends Node

enum MovementState {
	FLYING,
	SNEAKING,
	JUMPING,
	WALKING,
	STANDING,
}


@export var body: CharacterBody3D

@export_range(0.0, 20.0, 0.1) var max_walk_speed: float = 6.5
@export_range(0.0, 20.0, 0.1) var max_sneak_speed: float = 3.0
@export_range(0.0, 20.0, 0.1) var jump_velocity: float = 4.25
@export_range(0.0, 100.0, 1.0) var ground_acceleration: float = 60.0
@export_range(0.0, 20.0, 0.1) var ground_friction: float = 8.0
@export_range(0.0, 1.0, 0.01) var mouse_sensitivity: float = 0.1
@export_range(0.0, 10.0, 0.1) var friction_speed_floor: float = 1.5
@export_range(0.0, 1.0, 0.01) var jump_buffer_time: float = 0.1
@export_range(0.0, 1.0, 0.01) var friction_grace_time: float = 0.04
@export_range(0.0, 10.0, 0.1) var air_acceleration_speed_cap: float = 1.2
@export_range(0.0, 100.0, 1.0) var air_acceleration: float = 80.0


var ground_time: float = 0.0
var jump_buffer_time_remaining: float = 0.0
var movement_speed_cap: float = 0.0
var state: MovementState = MovementState.STANDING


func change_state(delta: float, input_dict: Dictionary) -> void:
	if !state == MovementState.FLYING:
		if input_dict["jump_pressed"]:
			jump_buffer_time_remaining = jump_buffer_time
			state = MovementState.JUMPING
			return
		jump_buffer_time_remaining = max(jump_buffer_time - delta, 0.0)
		if input_dict["direction"] != Vector2.ZERO and not input_dict["sneak_pressed"]:
			state = MovementState.WALKING
			movement_speed_cap = max_walk_speed
		elif input_dict["sneak_pressed"]:
			state = MovementState.SNEAKING
			movement_speed_cap = max_sneak_speed
		else:
			state = MovementState.STANDING


func update(delta: float, input_dict: Dictionary) -> void:
	var input_direction_2D: Vector2 = input_dict["direction"]
	var input_dirtection_3D: Vector3 = Vector3(input_direction_2D.x, 0.0, input_direction_2D.y)
	var direction: Vector3 = (body.transform.basis * input_dirtection_3D).normalized()

	change_state(delta, input_dict)

	if body.is_on_floor():
		ground_time += delta
	if state == MovementState.FLYING:
		update_air_movement(delta)
	elif state == MovementState.WALKING or state == MovementState.SNEAKING:
		update_ground_movement(delta)
	elif state == MovementState.JUMPING:
		update_jump_movement(delta)
	else:
		body.velocity = Vector3.ZERO
	body.move_and_slide()

func update_ground_movement(delta: float) -> void:
	if ground_time > friction_grace_time:
		if ground_time - delta <= friction_grace_time:
			body.velocity.x *= 0.8
			body.velocity.z *= 0.8
		apply_friction(delta)
	accelerate(body.direction, movement_speed_cap, ground_acceleration, delta)


func update_air_movement(delta: float) -> void:
		ground_time = 0.0
		accelerate(body.direction, air_acceleration_speed_cap, air_acceleration, delta)
		body.velocity += body.get_gravity() * delta


func update_jump_movement(delta: float) -> void:
		body.velocity.y = jump_velocity
		state = MovementState.FLYING
		jump_buffer_time_remaining = 0.0


func apply_ground_acceleration(delta: float, direction: float) -> void:
	var current_speed: float = body.velocity.dot(body.direction)
	var add_speed: float = speed_limit - current_speed
	if add_speed <= 0.0:
		return
	body.velocity += body.direction * min(accel * delta, add_speed)



func apply_air_acceleration(delta: float, direction: float) -> void:
	var speed_limit: float = air_acceleration_speed_cap
	var acceleration: float = air_acceleration
	var current_speed: float = body.velocity.dot(body.direction)
	var add_speed: float = speed_limit - current_speed
	if add_speed <= 0.0:
		return
	body.velocity += body.direction * min(accel * delta, add_speed)



func accelerate(direction: Vector3, speed_limit: float, accel: float, delta: float) -> void:



func apply_friction(delta: float) -> void:
	var current_speed := Vector2(body.velocity.x, body.velocity.z).length()
	if current_speed < 0.01:
		body.velocity.x = 0.0
		body.velocity.z = 0.0
		return
	var control: float = max(current_speed, friction_speed_floor)
	var new_speed: float = max(current_speed - control * ground_friction * delta, 0.0)
	var speed_scaling := new_speed / current_speed
	body.velocity.x *= speed_scaling
	body.velocity.z *= speed_scaling
