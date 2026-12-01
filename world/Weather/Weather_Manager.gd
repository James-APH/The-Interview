extends Node

signal wind_changed(new_wind: Vector3)

@export_group("Wind Cone Settings")
## Maximum wind force on X and Z axes (controls how far from vertical the wind can push)
@export var max_wind_strength: float = 10.0
## How fast the wind shifts direction and strength
@export var wind_change_speed: float = 0.12

## Current 3D wind vector (X, 0, Z) readable by any script
var current_wind: Vector3 = Vector3.ZERO
## Normalized 0.0 -> 1.0 value representing current wind intensity
var current_gust_factor: float = 0.0

var _noise_x := FastNoiseLite.new()
var _noise_z := FastNoiseLite.new()
var _time: float = 0.0

func _ready() -> void:
	_noise_x.seed = randi()
	_noise_x.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_x.frequency = 1.0

	_noise_z.seed = randi() + 4242
	_noise_z.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_z.frequency = 1.0

func _process(delta: float) -> void:
	_time += delta * wind_change_speed

	# Sample two independent curves (-1.0 to +1.0) for X and Z wind components
	# Boost slightly (* 1.4) and clamp so Simplex noise reaches full -1..+1 extremes
	var wx: float = clampf(_noise_x.get_noise_1d(_time) * 1.4, -1.0, 1.0)
	var wz: float = clampf(_noise_z.get_noise_1d(_time) * 1.4, -1.0, 1.0)

	var wind_2d := Vector2(wx, wz)
	# Clamp vector length to 1.0 so diagonal wind stays within a clean circular cone
	if wind_2d.length() > 1.0:
		wind_2d = wind_2d.normalized()

	current_gust_factor = wind_2d.length()
	current_wind = Vector3(wind_2d.x, 0.0, wind_2d.y) * max_wind_strength

	RenderingServer.global_shader_parameter_set("wind_velocity", current_wind)
	wind_changed.emit(current_wind)
