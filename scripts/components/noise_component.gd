class_name NoiseComponent extends Node

signal noise_emitted(position: Vector3, loudness: float)


func emit_noise(position: Vector3, loudness: float) -> void:
		noise_emitted.emit(position, loudness)
