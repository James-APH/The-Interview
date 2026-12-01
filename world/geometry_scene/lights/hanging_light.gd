@tool
extends Node3D

@onready var hanging_light: SpotLight3D = %SpotLight3D

@export var energy: float = 3.222:
	set(value):
		energy = value
		if is_node_ready():
			hanging_light.light_energy = value		

@export var angle: float = 45:
	set(value):
		angle = value
		if is_node_ready():
			hanging_light.spot_angle = value				

@export var length: float = 5:
	set(value):
		length = value
		if is_node_ready():
			hanging_light.spot_range = value				

@export var volumetric: float = 1:
	set(value):
		volumetric = value
		if is_node_ready():
			hanging_light.light_volumetric_fog_energy = value				

@onready var rigid_body: RigidBody3D = $RigidBody3D
@onready var spot_light: SpotLight3D = %SpotLight3D

@export_group("Wind Physics")
## Multiplier controlling how strongly global wind pushes this lantern
@export var wind_sensitivity: float = 1.5
## Adds subtle per-lantern turbulence so multiple lamps don't swing identically
@export var local_turbulence: float = 0.35
var _phase_offset: float = 0.0

func _ready() -> void:
	if not hanging_light:
		return
	hanging_light.light_energy = energy
	hanging_light.spot_angle = angle			
	hanging_light.spot_range = length			
	hanging_light.light_volumetric_fog_energy = volumetric
	if Engine.is_editor_hint():
			return
		
	if rigid_body:
		# Prevent physics sleep so gentle breezes always keep the lamp swaying
		rigid_body.can_sleep = false
	
	# Give each instanced lamp a unique phase offset based on world position
	_phase_offset = (global_position.x * 1.7) + (global_position.z * 2.3)	

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not rigid_body:
		return

	# 1. Read global wind from WeatherManager
	var wind: Vector3 = WeatherManager.current_wind * wind_sensitivity * 0.5

	# 2. Add subtle high-frequency flutter so nearby lanterns swing organically out of sync
	var t: float = Time.get_ticks_msec() * 0.001
	var flutter := Vector3(
		sin(t * 2.7 + _phase_offset),
		0.0,
		cos(t * 2.1 + _phase_offset)
	) * (wind.length() * local_turbulence)

	# 3. Apply force at the lampshade's center of mass (pulls it away from the PinJoint3D pivot)
	rigid_body.apply_central_force(wind + flutter)
