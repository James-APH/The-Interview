extends Node3D

@export_group("Flicker Settings")
@export var enable_flicker: bool = true
@export var min_time_between_flickers: float = 8.0
@export var max_time_between_flickers: float = 25.0

@onready var omni_light: OmniLight3D = $Flashlight/OmniLight3D

var is_on: bool = true
var _base_energy: float = 6.5
var _omni_base_energy: float = 0.5
var _flicker_timer: float = 0.0

func _ready() -> void:
	if %SpotLight3D:
		_base_energy = %SpotLight3D.light_energy
	if omni_light:
		_omni_base_energy = omni_light.light_energy
		
	_reset_flicker_timer()

func _process(delta: float) -> void:
	if not enable_flicker or not is_on or not %SpotLight3D:
		return
		
	_flicker_timer -= delta
	if _flicker_timer <= 0.0:
		_trigger_flicker()
		_reset_flicker_timer()

func toggle() -> void:
	set_active(not is_on)

func set_active(active: bool) -> void:
	is_on = active
	visible = is_on
	if %SpotLight3D:
		%SpotLight3D.visible = is_on
		%SpotLight3D.light_energy = _base_energy
	if omni_light:
		omni_light.visible = is_on
		omni_light.light_energy = _omni_base_energy

func _reset_flicker_timer() -> void:
	_flicker_timer = randf_range(min_time_between_flickers, max_time_between_flickers)

func _trigger_flicker() -> void:
	# Do 2 to 4 rapid micro-stutters
	var flashes := randi_range(2, 4)
	for i in flashes:
		if not is_on:
			return
		# Use the same multiplier so both lights dip in unison
		var flicker_mult := randf_range(0.05, 0.35)
		%SpotLight3D.light_energy = _base_energy * flicker_mult
		if omni_light:
			omni_light.light_energy = _omni_base_energy * flicker_mult
		await get_tree().create_timer(randf_range(0.03, 0.08)).timeout
		
		if not is_on:
			return
		%SpotLight3D.light_energy = _base_energy
		if omni_light:
			omni_light.light_energy = _omni_base_energy
		await get_tree().create_timer(randf_range(0.04, 0.12)).timeout
