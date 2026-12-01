extends CharacterBody3D
# This is still heavily work in progress, I need to adjust a couple things
# and add one more function
# feel free to mess with constants, they are pretty self explanatory

const MAX_WALKING_SPEED : float = 6.5  # max walking speed
const MAX_SNEAK_SPEED : float = 3.0  # max sneak walking speed(hold shift)
const JUMP_VELOCITY : float = 4.25  # jump velocity (impulse)
const MOVEMENT_ACCELERATION : float = 60.0  # ground acceleration
const GROUND_FRICTION : float = 8.0  # ground friction applied after grace period ends
# determines how quickly you slow down
const MOUSE_SENSITIVITY = 0.1  # mouse sensitivity - probably shouldn't be a const tbh
const FRICTION_FLOOR = 1.5  # when below this speed, friction acts as if
# you're at this speed, helps the player stop smoothly
# fixes slidy movement
const JUMP_BUFFER_CONST = 0.1  # buffer for jump input before actually landing
# allows for player to press jump before landing
# and still jump upon landing- helps Bunny hopping
const FRICTION_GRACE = 0.04  # Grace period where friction is not applied after landing
# after a successful bunnyhop you keep your speed
const AIR_SPEED_CAP = 1.2  # NOT MAXIMUM AIR SPEED - this is the maximum speed
# you can gain in a single direction while air strafing
# (holding A or D and moving mouse left/right respectively)
const AIR_ACCELERATION = 80  # how fast you reach air speed cap

var ground_time = 0.0  # how long you've spent on the ground
var jump_buffer_calc = 0.0  # time left on a buffered jump press: 0 = no jump
var speed_cap = 0.0  # used to set ground speed, walk or sneak
var target = null

#@onready var rifle_animation = %Rifle/AnimationPlayer
#@onready var rifle_barrel = %Rifle/BulletSpawn


# captures the mouse for aim movement
func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	$Label.hide()
	_update_held_item()

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		#horizontal mouse movement
		self.rotation_degrees.y -= event.relative.x * MOUSE_SENSITIVITY
		#vertical mouse movement, clamped to 60 degrees up and down
		$Camera3D.rotation_degrees.x -= event.relative.y * MOUSE_SENSITIVITY
		$Camera3D.rotation_degrees.x = clamp($Camera3D.rotation_degrees.x, -60.0, 60.0)
	# release mouse when pressing escape
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE




func _physics_process(delta):
	#Read input keys as 2d vector, turn into 3d vector and rotate to match player direction
	var input_direction_2D = Input.get_vector("left", "right", "forward", "backward")
	var input_dirtection_3D = Vector3(input_direction_2D.x, 0.0, input_direction_2D.y)
	var direction = (transform.basis * input_dirtection_3D).normalized()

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







var inventory: Array[String] = []
@onready var ray: RayCast3D = %RayCast3D
@onready var held_items: Node3D = $Camera3D/HeldItems
var hold_progress = 0.0
var hold_target = null
var hold_locked = false


func _get_item() -> Node:
	if not ray.is_colliding():
		return null
	var target = ray.get_collider()
	if not is_instance_valid(target):
		return null
	if target.has_method("interaction"):
		return target
	if target.get_parent().has_method("interaction"):
		return target.get_parent()
	return null


func _handle_interact(delta: float) -> void:
	var target = _get_item()
	if target == null or target.get_prompt(self) == "":
		$Label.hide()
		hold_progress = 0.0
		hold_target = null
		return

	$Label.show()
	$Label.text = target.get_prompt(self)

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
	$Label.text += "  %.1f" % max(target.hold_time - hold_progress, 0.0)

	if hold_progress >= target.hold_time:
		target.interaction(self)
		hold_progress = 0.0
		hold_target = null
		hold_locked = true


func hide_label():
	$Label.hide()

func _update_held_item():
	var current = ""
	if not inventory.is_empty():
		current = inventory.back()
	for model in held_items.get_children():
		if model.name == current:
			model.visible = true
		else:
			model.visible = false
	if current == "":
		$Camera3D/rifle.visible = true
	else:
		$Camera3D/rifle.visible = false


func remove_item(item_name: String):
	inventory.erase(item_name)
	_update_held_item()

func pick_up_item(item_name: String):
	inventory.append(item_name)
	_update_held_item()
	print("Inventory: ", inventory)
