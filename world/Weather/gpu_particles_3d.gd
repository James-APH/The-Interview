extends GPUParticles3D

## Downward fall speed / gravity of the rain
@export var fall_gravity: float = -18.0
## Multiplier controlling how strongly wind pushes raindrops sideways
@export var wind_influence: float = 1.2
## Height above the player where rain spawns (used to offset emitter upwind)
@export var emitter_height: float = 10.0

var _mat: ParticleProcessMaterial

func _ready() -> void:
	_mat = process_material as ParticleProcessMaterial
	if not _mat:
		push_warning("Rain GPUParticles3D requires a ParticleProcessMaterial.")

func _process(_delta: float) -> void:
	if not _mat:
		return

	var wind := WeatherManager.current_wind * wind_influence

	# 1. Apply horizontal wind force alongside downward fall gravity
	# Because Align Y is enabled on ParticleProcessMaterial, raindrops tilt automatically
	_mat.gravity = Vector3(wind.x, fall_gravity, wind.z)

	# 2. Shift the emitter box slightly upwind so slanted rain still hits the player
	var fall_time := emitter_height / max(abs(fall_gravity), 0.1)
	position = Vector3(-wind.x * fall_time * 0.5, emitter_height, -wind.z * fall_time * 0.5)
