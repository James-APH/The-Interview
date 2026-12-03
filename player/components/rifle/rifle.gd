class_name Rifle
extends Node3D

const PROJECTILE: PackedScene = preload("res://player/components/rifle/projectile_component.tscn")

@export var camera: Camera3D
@export var max_aim_distance: float = 1000.0
@export var min_aim_distance: float = 1.5 # Prevents weird angles at point-blank range


@onready var timer: Timer = $Timer

func _physics_process(_delta: float) -> void:
	if timer.is_stopped():
		if Input.is_action_just_pressed("shoot"):
			timer.start(0.1)
			$AnimationPlayer.play("shoot")
			shoot()

func shoot() -> void:
	#get the crosshair raycast
	var target_point: Vector3 = get_crosshair_target()

	#get the spawn location
	var spawn_pos: Vector3 = %muzzle.global_position

	#add the projectile
	var attack := PROJECTILE.instantiate()
	get_tree().current_scene.add_child(attack)

	#move it to the correct location
	attack.global_position = spawn_pos

	#matrix multiplication to find how to get to the target provided by the crosshair raycast
	#from the spawn point
	attack.look_at(target_point, Vector3.UP)

func get_crosshair_target() -> Vector3:
	#get the player camera
	var cam := camera if camera else get_viewport().get_camera_3d()
	if not cam:
		return global_position - global_basis.z * max_aim_distance

	#raycast from the center of the camera
	var origin := cam.global_position
	var forward := -cam.global_basis.z
	var end := origin + forward * max_aim_distance

	# find the first raycast target
	var query := PhysicsRayQueryParameters3D.create(origin, end)
	if owner is CollisionObject3D:
		query.exclude = [owner.get_rid()]

	var result := get_world_3d().direct_space_state.intersect_ray(query)

	#return the result
	if result:
		var hit_dist := origin.distance_to(result.position)
		if hit_dist < min_aim_distance:
			return origin + forward * min_aim_distance
		return result.position

	return end
