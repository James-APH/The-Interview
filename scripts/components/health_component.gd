class_name HealthComponent extends Node

signal died
signal health_changed(current_health: float)


@export var maximum_health: float = 100.0
var health: float = 0.0

func _ready() -> void:
	health = maximum_health

func damage(amount: float) -> void:
	if amount <= 0:
		return

	health = maxf(health - amount, 0.0)
	health_changed.emit(health)

	if health == 0.0:
		died.emit()

func heal(amount: float) -> void:
	if amount <= 0.0:
		return

	health = minf(health + amount, maximum_health)
	health_changed.emit(health)
