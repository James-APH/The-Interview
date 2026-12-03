extends Node3D

@onready var player = $Player


func _physics_process(delta: float) -> void:
	get_tree().call_group("enemies", "update_player_location", player.global_transform.origin)
