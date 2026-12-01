@tool
extends Node3D

@onready var omni_light: OmniLight3D = %OmniLight3D

@export var energy: float = 3.222:
	set(value):
		energy = value
		if is_node_ready():
			omni_light.light_energy = value		

@export var volumetric: float = 0.5:
	set(value):
		volumetric = value
		if is_node_ready():
			omni_light.light_volumetric_fog_energy = value		
		
@export var length: float = 12.775:
	set(value):
		length = value
		if is_node_ready():
			omni_light.omni_range = value		

func _ready() -> void:
	if not omni_light:
		return
	omni_light.light_energy = energy
	omni_light.light_volumetric_fog_energy = volumetric
	omni_light.omni_range = length
