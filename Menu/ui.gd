extends Node2D

@export var player_path: NodePath
@onready var pause_menu = $PauseMenu

# sets up the ui for the player.
# I originally imagined all of the menus would go here however they ended up being spawned from themselves.
# So this is pretty bare bones.
func _ready() -> void:
	var player = get_node(player_path)
