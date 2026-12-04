extends RigidBody3D

signal lock_broken

var is_broken := false

func break_lock() -> void:
	if is_broken:
		return
	is_broken = true
	%Lock_Audio.play()
	# Unfreeze so gravity takes over and the bullet impulse knocks it away
	freeze = false
	lock_broken.emit()
	
	# Optional: clean up the fallen lock after 5 seconds
	await get_tree().create_timer(5.0).timeout
	queue_free()
