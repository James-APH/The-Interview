extends Node3D

@export var item_name: String = "Engine Oil Can"
@export var hold_time: float = 2.0


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func can_interact(player) -> bool:
	return player.inventory.is_empty()

func get_prompt(player) -> String:
	if player.inventory.is_empty():
		return "Hold E to pick up " + item_name
	else: return " Hands full"

func interaction(player: Node):
	player.pick_up_item(item_name)
	player.hide_label()
	queue_free()
