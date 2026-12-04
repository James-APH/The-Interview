extends Node3D

@onready var player = $Player

var indoor_zones: Array[Vector4] = [
	Vector4(15.0, 10.0, 33.0, 34.0),   # building_1
	Vector4(18.0, 0.0, 31.0, 10.0),    # building_2
	Vector4(-24.6, -14.0, 31.0, 0.0),  # building_3
	Vector4(-42.0, 8.0, -25.0, 42.0),  # building_4
]

@onready var rain_bus_idx := AudioServer.get_bus_index("Rain")
@onready var low_pass: AudioEffectLowPassFilter = AudioServer.get_bus_effect(rain_bus_idx, 0)
var _was_indoors := false
var _audio_tween: Tween

func _ready() -> void:
	low_pass.cutoff_hz = 20500.0
	$WorldEnvironment.environment.adjustment_enabled = true
	$WorldEnvironment.environment.adjustment_brightness = GameSettings.brightness / 100.0

func _process(_delta: float) -> void:
	if not player:
		return
		
	var is_indoors := _is_position_indoors(player.global_position)
	player.is_indoors = is_indoors
	# Only trigger the tween when the state actually changes
	if is_indoors != _was_indoors:
		_was_indoors = is_indoors
		_set_indoor_audio(is_indoors)

func _is_position_indoors(pos: Vector3) -> bool:
	for zone in indoor_zones:
		if pos.x >= zone.x and pos.x <= zone.z and pos.z >= zone.y and pos.z <= zone.w:
			return true
	return false

func _set_indoor_audio(is_indoors: bool) -> void:
	if _audio_tween:
		_audio_tween.kill()
		
	var target_hz := 500.0 if is_indoors else 20500.0
	var target_db := -8.0 if is_indoors else 0.0
	
	_audio_tween = create_tween().set_parallel(true)
	_audio_tween.tween_property(low_pass, "cutoff_hz", target_hz, 0.4)
	_audio_tween.tween_method(
		func(db): AudioServer.set_bus_volume_db(rain_bus_idx, db),
		AudioServer.get_bus_volume_db(rain_bus_idx),
		target_db,
		0.4
	)


func _physics_process(delta: float) -> void:
	get_tree().call_group("enemies", "update_player_location", player.global_transform.origin)
