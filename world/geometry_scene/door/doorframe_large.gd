
@tool
extends Node3D

@export var locked: bool = true:
	set(value):
		locked = value
		# Only hide/show in editor when toggled; runtime handles deletion in _ready()
		if is_node_ready() and Engine.is_editor_hint() and is_instance_valid(%lock):
			%lock.visible = locked
			
@export var open: bool = false:
	set(value):
		open = value
		if is_node_ready():
			update_door()

@export var animation_speed: float = 2.5
@export var fade_out_time: float = 0.25

var door_tween: Tween

func _ready() -> void:
	update_door(true)
	_init_lock()

func _on_lock_broken() -> void:
	locked = false
	#uncomment the next line if you want the door to open automatically
	# open = true

func _init_lock() -> void:
	if not is_instance_valid(%lock):
		return

	if Engine.is_editor_hint():
		%lock.visible = locked
		return

	# At game start: if the door starts unlocked, delete the lock immediately
	if not locked:
		%lock.queue_free()
	elif not %lock.lock_broken.is_connected(_on_lock_broken):
		%lock.lock_broken.connect(_on_lock_broken)
		
func update_door(instant: bool = false) -> void:
	if open:
		open_door(instant)
	else:
		close_door(instant)


func open_door(instant: bool = false) -> void:
	animate_door(8.712, -0.793, instant)


func close_door(instant: bool = false) -> void:
	animate_door(6.842, 1.14, instant)


func animate_door(left_pos: float, right_pos: float, instant: bool) -> void:
	if not is_node_ready():
		return

	if door_tween and door_tween.is_running():
		door_tween.kill()

	if instant:
		%door_large2.position.x = left_pos
		%door_large.position.x = right_pos
		%AudioStreamPlayer3D.stop()
		return

	# Reset volume in case a previous fade-out was interrupted mid-way
	%AudioStreamPlayer3D.volume_db = 0.0
	%AudioStreamPlayer3D.play()

	door_tween = create_tween()
	door_tween.set_parallel(true)

	door_tween.tween_property(
		%door_large2,
		"position:x",
		left_pos,
		animation_speed
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	door_tween.tween_property(
		%door_large,
		"position:x",
		right_pos,
		animation_speed
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var fade_duration := minf(fade_out_time, animation_speed)
	door_tween.tween_property(
		%AudioStreamPlayer3D,
		"volume_db",
		-40.0,
		fade_duration
	).set_delay(animation_speed - fade_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	door_tween.finished.connect(%AudioStreamPlayer3D.stop)
	
#door open script
var hold_time: float = 0.0  # how long to how E for the door to open.

func get_prompt(player) -> String:
	if locked:
		return "Locked"	
	return "Press E to close" if open else "Press E to open"

func can_interact(player) -> bool:
	return true

func interaction(player) -> void:
	if locked:
		return	
	open = not open
