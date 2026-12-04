class_name NoiseComponent extends Node

const GameEnums = preload("res://scripts/components/game_enums.gd")


signal noise_emitted(position: Vector3, noise_intensity: GameEnums.NoiseIntensity)


func emit_noise(position: Vector3, noise_intensity: GameEnums.NoiseIntensity) -> void:
		noise_emitted.emit(position, noise_intensity)
