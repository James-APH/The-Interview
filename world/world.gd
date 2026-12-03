extends Node3D
func _ready() -> void:
	$WorldEnvironment.environment.adjustment_enabled = true
	$WorldEnvironment.environment.adjustment_brightness = GameSettings.brightness / 100.0
