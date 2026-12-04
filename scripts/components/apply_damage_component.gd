class_name ApplyDamageComponent extends Area3D

signal hit_landed(target: Node)

@export var damage: float = 50.0
@export var hit_once_per_attack: bool = true

var source_node: Node = null

# Targets already hit during the current swing.
var targets_hit_this_attack: Array = []

func _ready() -> void:
	add_to_group("hitbox")

## Call at the start of every new attack so old targets can be hit again.
func reset_hits() -> void:
	targets_hit_this_attack.clear()

func try_register_hit(target: Node) -> bool:
	if hit_once_per_attack and targets_hit_this_attack.has(target):
		return false

	targets_hit_this_attack.append(target)
	hit_landed.emit(target)
	return true
