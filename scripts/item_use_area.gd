extends Node3D

@export var required_items: Array[String] = ["gas","Engine Oil Can","Spark Plug"]
@export var hold_time: float = 3.5
@export var win_scene: PackedScene

var used_items: Array[String] = []
signal used_item(item_name: String)
signal all_items_used

func _ready() -> void:
	all_items_used.connect(_on_all_items_used)

func _next_usable_item(player) -> String:
	for item in required_items:
		if not used_items.has(item) and player.inventory.has(item):
			return item
	return ""


func can_interact(player) -> bool:
	return _next_usable_item(player) != ""


func get_prompt(player) -> String:
	if used_items.size() == required_items.size():
		return "Press E to interact"                            # finished, no prompt
	var item = _next_usable_item(player)
	if item != "":
		return "Hold E to use " + item
	# list what's still missing
	var missing = required_items.filter(func(i): return not used_items.has(i))
	return "Requires " + ", ".join(missing)


func interaction(player) -> void:
	var item = _next_usable_item(player)
	if item == "":
		return
	player.remove_item(item)
	used_items.append(item)
	used_item.emit(item)
	if used_items.size() == required_items.size():
		all_items_used.emit()

func _on_all_items_used() -> void:
	if win_scene == null:
		push_error("Win scene has not been assigned.")
		return

	var win_overlay := win_scene.instantiate()
	get_tree().current_scene.add_child(win_overlay)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
