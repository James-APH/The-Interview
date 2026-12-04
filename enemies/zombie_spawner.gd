class_name ZombieSpawner extends Node3D

#region exports
@export var zombie_scene: PackedScene
@export_range(0.5, 60.0, 0.5) var spawn_interval: float = 5.0
@export_range(1, 100, 1) var max_zombies: int = 10
@export var spawn_on_start: bool = true
#endregion

#region onready
@onready var spawn_timer: Timer = $SpawnTimer
#endregion

#region globals
var markers: Array[Marker3D] = []
var alive_count: int = 0
#endregion

func _ready() -> void:
	for child in get_children():
		if child is Marker3D:
			markers.append(child)

	spawn_timer.wait_time = spawn_interval
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	spawn_timer.start()

	if spawn_on_start:
		spawn_zombie.call_deferred()

func _on_spawn_timer_timeout() -> void:
	spawn_zombie()

func spawn_zombie() -> void:
	if zombie_scene == null or markers.is_empty():
		return
	if alive_count >= max_zombies:
		return

	var marker: Marker3D = markers.pick_random()
	var zombie: Zombie = zombie_scene.instantiate()
	zombie.target = get_tree().get_first_node_in_group("Player")
	get_parent().add_child(zombie)
	zombie.global_transform = marker.global_transform
	alive_count += 1
	zombie.tree_exited.connect(_on_zombie_removed)

func _on_zombie_removed() -> void:
	alive_count -= 1
