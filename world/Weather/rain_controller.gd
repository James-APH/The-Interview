extends Node3D

@onready var rain_particles: GPUParticles3D = %RainParticles
@onready var _target: Node3D = get_parent() as Node3D

@export var fall_speed: float = 22.0
## Maximum angle (in degrees) the rain can tilt away from straight down (-Y)
@export_range(0.0, 60.0) var max_tilt_angle_deg: float = 30.0
@export var emitter_height: float = 10.0

var _mat: ParticleProcessMaterial

func _ready() -> void:
	top_level = true
	if not rain_particles:
		push_warning("RainController: %RainParticles node not found.")
		return
	_mat = rain_particles.process_material as ParticleProcessMaterial

func _process(_delta: float) -> void:
	if not _mat or not _target:
		return

	global_position = _target.global_position
	global_rotation = Vector3.ZERO

	# Convert WeatherManager's normalized wind into an exact horizontal offset for max_tilt_angle_deg
	var wind_norm: Vector3 = WeatherManager.current_wind / maxf(WeatherManager.max_wind_strength, 0.01)
	var max_horiz_speed: float = tan(deg_to_rad(max_tilt_angle_deg)) * fall_speed
	var horiz_vel := Vector3(wind_norm.x * max_horiz_speed, 0.0, wind_norm.z * max_horiz_speed)

	var fall_vec := Vector3(horiz_vel.x, -fall_speed, horiz_vel.z)

	# 1. Spawn raindrops tilted within the exact cone angle
	_mat.direction = fall_vec.normalized()
	_mat.initial_velocity_min = fall_vec.length() * 0.9
	_mat.initial_velocity_max = fall_vec.length() * 1.1
	_mat.gravity = Vector3(horiz_vel.x * 0.25, -fall_speed, horiz_vel.z * 0.25)

	# 2. Shift emitter upwind so tilted rain still lands on the player
	var fall_time: float = emitter_height / maxf(fall_speed, 0.1)
	rain_particles.position = Vector3(
		-horiz_vel.x * fall_time * 0.5,
		emitter_height,
		-horiz_vel.z * fall_time * 0.5
	)
