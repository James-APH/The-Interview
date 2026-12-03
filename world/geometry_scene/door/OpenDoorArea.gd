extends Area3D

@onready var door = get_parent()

var player: Node3D = null   # remember who's in range

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("Player"):
		player = body
		_update_prompt()

func _on_body_exited(body: Node3D) -> void:
	if body == player:
		player.hide_prompt()
		player = null

func _unhandled_input(event: InputEvent) -> void:
	if player and event.is_action_pressed("interact"):
		door.open = not door.open
		_update_prompt()

func _update_prompt() -> void:
	player.show_prompt("Press E to close" if door.open else "Press E to open")
