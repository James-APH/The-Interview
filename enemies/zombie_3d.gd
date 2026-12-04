class_name Zombie extends CharacterBody3D

const GameEnums: Resource = preload("res://scripts/components/game_enums.gd")

enum MovementState {
	IDLE,
	MOVING,
	ATTACKING,
	WANDER,
}

@export_group("Sound Detection")
@export_subgroup("Noise Travel Detection Distance")
@export_range(0., 10., 1.) var low_noise_travel_distance: float = 0.0
@export_range(0., 15., 1.) var medium_noise_travel_distance: float = 0.0
@export_range(0., 20., 1.) var high_noise_travel_distance: float = 0.0

@export_subgroup("Wander Search Radius")
@export_range(0., 15., 1.) var low_noise_search_radius: float = 0.0
@export_range(0., 10., 1.) var medium_noise_search_radius: float = 0.0
@export_range(0., 5., 1.) var high_noise_search_radius: float = 0.0

@export_subgroup("Search Times")
@export_range(0., 5., 1.) var low_noise_search_time: float = 0.0
@export_range(0., 10., 1.) var medium_noise_search_time: float = 0.0
@export_range(0., 15., 1.) var high_noise_search_time: float = 0.0

@export_subgroup("Search Times")
@export_range(0., 5., 1.) var low_noise_wander_time: float = 0.0
@export_range(0., 10., 1.) var medium_noise_wander_time: float = 0.0
@export_range(0., 15., 1.) var high_noise_wander_time: float = 0.0

@export_group("Movement Speeds")
@export_subgroup("Walk Speed")
@export_range(0., 10., 1.) var max_walk_speed: float = 0.0
@export_range(10., 50., 1.) var min_walk_speed: float = 0.0

@export_subgroup("Wander Speed")
@export_range(0., 5., 1.) var max_wander_speed: float = 0.0
@export_range(5., 20., 1.) var min_wander_speed: float = 0.0


@export_group("Sight Detection Settings")
@export_range(0., 10., 1.) var max_sight_range: float = 0.0
@export_range(10., 50., 1.) var min_sight_range: float = 0.0

@export_group("Time Between Attacks")
@export_range(0., 10., 1.) var min_time_between_attacks: float = 0.0
@export_range(10., 50., 1.) var max_time_between_attacks: float = 0.0


@onready var health_component: HealthComponent = $HealthComponent
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var wander_timer: Timer = $WanderTimer
@onready var search_timer: Timer = $SearchTimer
@onready var attack_wait_time: Timer = $AttackWaitTime


var target: Node3D
var movement_state: MovementState = MovementState.IDLE
var see_player: bool = false
var can_attack: bool = true

var walking_speed: float
var wander_speed: float
var sight_range: float


func _ready() -> void:
	target = get_tree().get_first_node_in_group("player")
	walking_speed = randf_range(min_walk_speed, max_walk_speed)
	wander_speed = randf_range(min_wander_speed, max_wander_speed)
	sight_range = randf_range(min_sight_range, max_sight_range)
	attack_wait_time.wait_time = randf_range(min_time_between_attacks,max_time_between_attacks)
	health_component.connect("died", _on_died)


func _physics_process(delta: float) -> void:
	var speed: float = 0.0
	match movement_state:
		MovementState.IDLE:
			_on_idle(delta)
		MovementState.MOVING:
			speed = walking_speed
			if see_player:
				#_update_position_by_sight(delta: float)
				pass
		MovementState.ATTACKING:
			_on_attack(delta)
		MovementState.WANDER:
			speed = wander_speed
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	move(speed)
	move_and_slide()


func _on_sound_heard(source_position: Vector3, noise_intensity: GameEnums.NoiseIntensity) -> void:
	var search_radius: float
	if see_player:
		return
	match noise_intensity:
		GameEnums.NoiseIntensity.NONE:
			return
		GameEnums.NoiseIntensity.LOW:
			if global_position.distance_to(source_position) > low_noise_travel_distance:
				return
			else:
				search_timer.wait_time = low_noise_search_time
				wander_timer.wait_time = low_noise_wander_time
				search_radius = low_noise_search_radius
		GameEnums.NoiseIntensity.MEDIUM:
			if global_position.distance_to(source_position) > medium_noise_travel_distance:
				return
			else:
				search_timer.wait_time = medium_noise_search_time
				wander_timer.wait_time = medium_noise_wander_time
				search_radius = medium_noise_search_radius
		GameEnums.NoiseIntensity.HIGH:
			if global_position.distance_to(source_position) > high_noise_travel_distance:
				return
			else:
				search_timer.wait_time = high_noise_search_time
				wander_timer.wait_time = high_noise_wander_time
				search_radius = high_noise_search_radius
	$SearchTimer.start()
	nav_agent.target_position = NavigationServer3D.map_get_closest_point(nav_agent.get_navigation_map(), get_random_investigation_position(source_position, search_radius))
	movement_state = MovementState.MOVING


func get_random_investigation_position(source_position: Vector3, radius: float) -> Vector3:
	var angle := randf_range(0.0, TAU)
	var distance := sqrt(randf()) * radius
	var offset := Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
	return source_position + offset


func _on_idle(delta: float) -> void:
	# TODO play idle animation
	pass


func _on_attack(delta: float) -> void:
	# TODO play animation
	pass



func move(speed: float) -> void:
	var next_position := nav_agent.get_next_path_position()
	var direction := global_position.direction_to(next_position)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed


func _on_died() -> void:
	queue_free()


func _on_wander_timer_timeout() -> void:
	movement_state = MovementState.IDLE


func _on_search_timer_timeout() -> void:
	movement_state = MovementState.WANDER
	$WanderTimer.start()


func _on_attack_wait_time_timeout() -> void:
	can_attack = true
