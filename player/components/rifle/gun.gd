class_name Gun
extends Node3D

<<<<<<< HEAD
const PROJECTILE: PackedScene = preload("res://player/components/rifle/projectile.tscn")
=======
signal bang

const PROJECTILE: PackedScene = preload("res://player/components/rifle/projectile_component.tscn")
>>>>>>> ce4a5e1 (merge changes)
@onready var timer: Timer = $Timer
@export var camera: Camera3D
@export var max_aim_distance: float = 1000.0
@export var min_aim_distance: float = 1.5 # Prevents weird angles at point-blank range

@export_group("Recoil")
@export var kickback_distance: float = 0.08
@export var recoil_pitch_degrees: float = 6.0
@export var recovery_speed: float = 12.0

var _default_pos: Vector3
var _default_rot: Vector3

func _process(delta: float) -> void:
	%gun.position = %gun.position.lerp(_default_pos, recovery_speed * delta)
	%gun.rotation = %gun.rotation.lerp(_default_rot, recovery_speed * delta)

func _ready() -> void:
	_default_pos = %gun.position
	_default_rot = %gun.rotation

func _physics_process(_delta: float) -> void:
	if timer.is_stopped():
		if Input.is_action_just_pressed("shoot"):
			timer.start(0.75)
			shoot()

func shoot() -> void:
	apply_recoil()
	%AudioStreamPlayer3D.play()
	#get the crosshair raycast
	var target_point: Vector3 = get_crosshair_target()

	#get the spawn location
	var spawn_pos: Vector3 = %muzzle.global_position

	#add the projectile
	var attack := PROJECTILE.instantiate()
	get_tree().current_scene.add_child(attack)
	bang.emit()

	#move it to the correct location
	attack.global_position = spawn_pos

	#matrix multiplication to find how to get to the target provided by the crosshair raycast
	#from the spawn point
	attack.look_at(target_point, Vector3.UP)

func apply_recoil() -> void:
	# +Z moves backward in Godot's local space; +X pitches the barrel upward
	%gun.position.x += kickback_distance
	%gun.rotation.z += deg_to_rad(recoil_pitch_degrees)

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
