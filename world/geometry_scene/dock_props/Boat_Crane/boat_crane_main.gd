extends Node3D

@onready var boat_body: RigidBody3D = $SuspendedBoat

@export var wind_sensitivity: float = 18.0
@export var wave_gust_sway: float = 6.0
@export var local_turbulence: float = 0.35

var _phase: float = 0.0

func _ready() -> void:
	if boat_body:
		boat_body.can_sleep = false
	_phase = (global_position.x * 0.9) + (global_position.z * 1.3)

func _physics_process(_delta: float) -> void:
	if not boat_body:
		return

	# 1. Steady wind push scaled to the heavy boat mass
	var wind: Vector3 = WeatherManager.current_wind * wind_sensitivity

	# 2. Slow, heavy rocking wave/gust oscillation
	var t: float = Time.get_ticks_msec() * 0.001
	var slow_sway: Vector3 = Vector3(
		sin(t * 0.85 + _phase),
		0.0,
		cos(t * 0.65 + _phase)
	) * (WeatherManager.current_gust_factor * wave_gust_sway * wind_sensitivity * local_turbulence)

	boat_body.apply_central_force(wind + slow_sway)
