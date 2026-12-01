extends CharacterBody3D

@onready var input_component: InputComponent \
	= $Components/InputComponent
@onready var movement_component: MovementComponent \
	= $Components/MovementComponent
@onready var camera_controller_component: CameraControllerComponent \
	= $Components/CameraControllerComponent
@onready var interact_component: InteractComponent \
	= $Components/InteractComponent




# captures the mouse for aim movement
func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	$Label.hide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		self.rotation_degrees.y -= event.relative.x * mouse_sensitivity
		$Camera3D.rotation_degrees.x -= event.relative.y * mouse_sensitivity
		$Camera3D.rotation_degrees.x = clamp($Camera3D.rotation_degrees.x, -60.0, 60.0)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE




func _physics_process(delta: float) -> void:
	input_component.update()
	var input_dict: Dictionary = input_component.get_input()
	var direction2D = input_dict["direction"]
	var direction3D = Vector3(direction2D.x, 0.0, direction2D.y)
	var direction = (transform.basis * direction3D).normalized()

	# when jump is pressed, set buffer time
	# when jump is not pressed, count down the buffer time down to 0
	if Input.is_action_just_pressed("jump"):
		jump_buffer_calc = JUMP_BUFFER_CONST

		# counting the time spent on the ground

		# if jump has been queued, jump when touching the ground

		# if grace period has ended, apply friction

		# 20% speed penalty for failing a bunny hop
		# This is done to slow you down quicker when you have lots of speed
		# and add a downside to unsuccessful movement
		# I'm open to removing this, but I believe it feels better this way

		#choosing between sneak speed and walk speed

		# ground acceleration applied

		#when not on floor ( I.E in air)

		# reset ground time and apply air acceleration, no friction is applied
	else:
		jump_buffer_calc = max(jump_buffer_calc - delta, 0.0)

		# counting the time spent on the ground

		# if jump has been queued, jump when touching the ground

		# if grace period has ended, apply friction

		# 20% speed penalty for failing a bunny hop
		# This is done to slow you down quicker when you have lots of speed
		# and add a downside to unsuccessful movement
		# I'm open to removing this, but I believe it feels better this way

		#choosing between sneak speed and walk speed

		# ground acceleration applied

		#when not on floor ( I.E in air)

		# reset ground time and apply air acceleration, no friction is applied
	if is_on_floor():
		# counting the time spent on the ground
		ground_time += delta
		# if jump has been queued, jump when touching the ground
		if jump_buffer_calc > 0.0:
			velocity.y = JUMP_VELOCITY
			jump_buffer_calc = 0.0

			# if grace period has ended, apply friction

			# 20% speed penalty for failing a bunny hop
			# This is done to slow you down quicker when you have lots of speed
			# and add a downside to unsuccessful movement
			# I'm open to removing this, but I believe it feels better this way

			#choosing between sneak speed and walk speed

			# ground acceleration applied
		else:
			# if grace period has ended, apply friction
			if ground_time > FRICTION_GRACE:
				# 20% speed penalty for failing a bunny hop
				# This is done to slow you down quicker when you have lots of speed
				# and add a downside to unsuccessful movement
				# I'm open to removing this, but I believe it feels better this way
				if ground_time - delta <= FRICTION_GRACE:
					velocity.x *= 0.8
					velocity.z *= 0.8
				_apply_friction(delta)
				#choosing between sneak speed and walk speed

				# ground acceleration applied
			if Input.is_action_pressed("shift"):
				speed_cap = MAX_SNEAK_SPEED

				# ground acceleration applied
			else:
				speed_cap = MAX_WALKING_SPEED
				# ground acceleration applied
			_apply_acceleratation(direction, speed_cap, MOVEMENT_ACCELERATION, delta)

		#when not on floor ( I.E in air)

		# reset ground time and apply air acceleration, no friction is applied
	else:
		# reset ground time and apply air acceleration, no friction is applied
		ground_time = 0.0
		_apply_acceleratation(direction, AIR_SPEED_CAP, AIR_ACCELERATION, delta)
	velocity += get_gravity() * delta
	move_and_slide()
	_handle_interact(delta)

	if $%RayCast3D.is_colliding():
		var target = ray.get_collider()
		if is_instance_valid(target):
			if target.has_method("interaction") or target.get_parent().has_method("interaction"):
				$Label.show()
			else:
				hide_label()
	else:
		hide_label()


# increases speed in a direction up to a cap
# because you are sped up in one direction but others are unaffected
# your overall speed which is the length of the velocity
# in each direction can climb past the speed cap when turning in the air
# this is how air strafing works.  hold only one input key and turn the mouse into that direction
func _apply_acceleratation(direction: Vector3, speed_cap: float, accel: float, delta: float):
	# current speed in the specific direction you're pressing
	var current_speed := velocity.dot(direction)
	# how much more speed you are allowed to gain in that direction
	var add_speed := speed_cap - current_speed
	if add_speed <= 0.0:
		return
	# accelerate in the direction, limited to how much you're allowed to gain
	velocity += direction * min(accel * delta, add_speed)


# slowing down X and Z ( horizontal ) movement
func _apply_friction(delta: float) -> void:
	var current_speed := Vector2(velocity.x, velocity.z).length()
	# when moving at 0.01 or less, stop completely
	if current_speed < 0.01:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	# taking the highest of actual speed vs the friction floor( GO see CONST section)
	var control: float = max(current_speed, FRICTION_FLOOR)
	# calculate speed bleed off and apply it to both x and z axis to maintain
	# player movement direction
	var new_speed: float = max(current_speed - control * GROUND_FRICTION * delta, 0.0)
	var speed_scaling := new_speed / current_speed
	velocity.x *= speed_scaling
	velocity.z *= speed_scaling
