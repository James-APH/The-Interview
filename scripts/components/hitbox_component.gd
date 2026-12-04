class_name HitboxComponent extends Area3D

signal hit_landed(hurtbox: Node)

@export var damage: float = 10.0
@export var hit_once_per_attack: bool = true

var source_node: Node = null

# Targets already hit during the current swing.
var _hit_this_attack: Array = []



func _ready() -> void:
	add_to_group("hitbox")

## Call at the start of every new attack so old targets can be hit again.
func reset_hits() -> void:
	_hit_this_attack.clear()


## A HurtboxComponent calls this when it overlaps us. Returns false if this
## hurtbox was already hit by the current swing (so it should be ignored).
func try_register_hit(hurtbox: Node) -> bool:
	if hit_once_per_attack and _hit_this_attack.has(hurtbox):
		return false
	_hit_this_attack.append(hurtbox)
	hit_landed.emit(hurtbox)
	return true
