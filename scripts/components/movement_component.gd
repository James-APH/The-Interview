class_name MovementComponent extends Node

signal step
signal stomp

##
## Author:
## 	Maksym Makarov & James Huston
##
## Description:
## 	Manage all data related to moving the player
##

#region enums
enum MovementState {
	FLYING,
	SNEAKING,
	JUMPING,
	WALKING,
	STANDING,
	NONE,
}
#endregion

#region exports
@export_category("Body")
@export var body: CharacterBody3D

@export_category("Movement Speeds")
@export_range(0.0, 20.0, 0.1)  var max_walk_speed             : float = 5.0
@export_range(0.0, 20.0, 0.1)  var max_sneak_speed            : float = 2.25
@export_range(0.0, 20.0, 0.1)  var jump_velocity              : float = 4.25

@export_category("Acceleration")
# The acceleration of the player when they're on the ground.
@export_range(0.0, 100.0, 1.0) var ground_acceleration        : float = 60.0

# ATTENTION
# This is not the MAXIMUM AIR SPEED, this is the maximum speed you can gain in a
# single direction while air strafing (holding A or D and moving mouse left/
# right respectively)
@export_range(0.0, 10.0, 0.1)  var air_acceleration_speed_cap : float = 0.6

# The time it takes to reach the maximum air speed.
@export_range(0.0, 100.0, 1.0) var air_acceleration           : float = 100.0

@export_category("Friction")
# Ground friction applied after grace period ends, determines how quickly
# the player slows down.
@export_range(0.0, 20.0, 0.1)  var ground_friction            : float = 8.0

# When below this speed, friction acts as if the player is at this speed,
# which helps the player stop smoothly and fixes slidy movement.
@export_range(0.0, 10.0, 0.1)  var friction_speed_floor       : float = 1.5

# Grace period where friction is not applied after landing a successful
# bunnyhop the player keeps their speed.
@export_range(0.0, 1.0, 0.01)  var friction_grace_time        : float = 0.04

@export_category("Jump Buffer")
# Buffer for jump input befor actually landing, allows the player to press jump
# before they land and still jump upon landing, which helps with bunnyhopping.
@export_range(0.0, 1.0, 0.01)  var jump_buffer_time           : float = 0.1
#endregion

#region global_variables
var ground_time: float = 0.0
var jump_buffer_time_remaining: float = 0.0
var state: MovementState = MovementState.NONE
var input_direction: Vector2 = Vector2.ZERO
var direction: Vector3 = Vector3.ZERO
var jump_pressed: bool = false
var sneak_pressed: bool = false
#endregion

#region functions
func _ready() -> void:
	assert(body != null)


func update_state() -> void:
	if !body.is_on_floor():
		state = MovementState.FLYING
		return
	if jump_buffer_time_remaining > 0.0:
		state = MovementState.JUMPING
	elif direction == Vector3.ZERO:
		state = MovementState.STANDING
	elif sneak_pressed:
		state = MovementState.SNEAKING
	else:
		state = MovementState.WALKING


func update_jump_buffer(delta: float) -> void:
	if jump_pressed:
		jump_buffer_time_remaining = jump_buffer_time
	else:
		jump_buffer_time_remaining = max(jump_buffer_time_remaining - delta, 0.0)


func tick(delta: float) -> void:
	update_jump_buffer(delta)
	update_ground_time(delta)
	update_state()
	set_direction()

	match state:
		MovementState.STANDING:
			update_ground_movement(delta)

		MovementState.WALKING:
			step.emit()
			update_ground_movement(delta)

		MovementState.SNEAKING:
			update_ground_movement(delta)

		MovementState.JUMPING:
			stomp.emit()
			update_jump_movement()

		MovementState.FLYING:
			apply_air_acceleration(delta)

	body.velocity += body.get_gravity() * delta
	body.move_and_slide()


func set_direction() -> void:
	direction = (body.transform.basis * Vector3(input_direction.x, 0.0, input_direction.y)).normalized()


func update_ground_movement(delta: float) -> void:
	if ground_time > friction_grace_time:
		if ground_time - delta <= friction_grace_time:
			body.velocity.x *= 0.8
			body.velocity.z *= 0.8
		apply_friction(delta)
	apply_ground_acceleration(delta)


func update_ground_time(delta: float) -> void:
	if body.is_on_floor():
		ground_time += delta
	else:
		ground_time = 0.0


func update_jump_movement() -> void:
		body.velocity.y = jump_velocity
		jump_buffer_time_remaining = 0.0


func apply_ground_acceleration(delta: float) -> void:
	var speed_cap := get_movement_speed()
	var current_speed: float = body.velocity.dot(direction)
	var add_speed: float = speed_cap - current_speed
	if add_speed <= 0.0:
		return
	body.velocity += direction * min(ground_acceleration * delta, add_speed)


func apply_air_acceleration(delta: float) -> void:
	var current_speed: float = body.velocity.dot(direction)
	var add_speed: float = air_acceleration_speed_cap - current_speed
	if add_speed <= 0.0:
		return
	body.velocity += direction * min(air_acceleration * delta, add_speed)


func apply_friction(delta: float) -> void:
	var current_speed := Vector2(body.velocity.x, body.velocity.z).length()
	if current_speed < 0.01:
		body.velocity.x = 0.0
		body.velocity.z = 0.0
		return
	var control: float = max(current_speed, friction_speed_floor)
	var new_speed: float = max(current_speed - control * ground_friction * delta, 0.0)
	var speed_scaling: float = new_speed / current_speed
	body.velocity.x *= speed_scaling
	body.velocity.z *= speed_scaling


func get_movement_speed() -> float:
	if sneak_pressed:
		return max_sneak_speed
	return max_walk_speed
#endregion
