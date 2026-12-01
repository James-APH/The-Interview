extends Node3D

@export var item_name: String = "Engine Oil Can"
@export var hold_time: float = 2.0


func can_interact(player) -> bool:
	return player.inventory.is_empty()

func get_prompt(player) -> String:
	if player.inventory.is_empty():
		return "Hold E to pick up " + item_name
	else: return " Hands full"

func interaction(player: Node) -> void:
	player.pick_up_item(item_name)
	player.hide_label()
	queue_free()
