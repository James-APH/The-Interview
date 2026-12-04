class_name Zombie extends CharacterBody3D

enum MovementState {
	IDLE,
	MOVING,
	ATTACKING,
	WANDER,
}

enum DetectionState {
	SIGHT,
	SOUND,
	NONE,
}

@export var follow_speed: float = 0.0
@export var wander_speed: float = 0.0
@export var min_time_between_attacks: float = 0.0


@onready var health_component: HealthComponent = $HealthComponent
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D


var target: Node3D
var movement_state: MovementState = MovementState.IDLE
var detection_state: DetectionState = DetectionState.NONE

var time_since_last_attack: float = 0.0

var can_hear_player: bool = false
var can_see_player: bool = false
var last_known_player_position: Vector3
var investigation_position: Vector3

func _ready() -> void:
	target = get_tree().get_first_node_in_group("player")
	health_component.connect("died", _on_died)

func _physics_process(delta: float) -> void:
	match movement_state:
		MovementState.IDLE:
			_on_idle(delta)
		MovementState.MOVING:
			match detection_state:
				DetectionState.SIGHT:
					_on_detection_sight(delta)
				DetectionState.SOUND:
					_on_detection_sound(delta)
				DetectionState.NONE:
					_on_lost_detection(delta)
		MovementState.ATTACKING:
			_on_attack(delta)
		MovementState.WANDER:
			wander(delta)
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	move_and_slide()

func _on_died() -> void:
	queue_free()

func _on_sound_heard(source_position: Vector3, )



func update_target_location(target_location: Vector3) -> void:
	nav_agent.set_target_location(target_location)

func _on_idle(delta: float) -> void:
	# TODO play idle animation
	print("idle")

func _on_detection_sight(delta: float) -> void:
	print("moving to player while can see player")

func _on_detection_sound(delta: float) -> void:
	if loudness <= 3 and global_position.distance_to(invesigation_position) <= 10:
		movement_state = MovementState.IDLE
		return
	elif loudness <= 5 and global_position.distance_to(investigation_position) <= 20:
		$sound_travel_time.wait_time = 5
		$sound_travel_time.start()
		move_to_target(delta, target_position)
	elif loudness <= 15:
		$sound_travel_time.wait_time = 10
		$sound_travel_time.start()
		move_to_target(delta, target_position)
	else:
		$sound_travel_time.wait_time = 20
		$sound_travel_time.start()
		move_to_target(delta, target_position)

func _on_attack(delta: float) -> void:
	print("attacking player")

func _on_lost_detection(delta: float) -> void:
	movement_state = MovementState.WANDER
	detection_state = DetectionState.NONE


func begin_moving(wait_time: float):
		movement_state = MovementState.MOVING
		$sound_travel_time.wait_time = 5
		$sound_travel_time.start()



func move_to_target(delta: float, target: Vector3) -> void:
		nav_agent.target_position = target
		var next_position := nav_agent.get_next_path_position()
		var direction := global_position.direction_to(next_position)
		velocity.x = direction.x * follow_speed
		velocity.z = direction.z * follow_speed
		move_and_slide()


func wander(delta: float) -> void:
	var current_position := self.global_position
	var next_position := Vector3(current_position.x * randf() * 5.0, current_position.y, current_position.z * randf() * 5.0)
	var direction := global_position.direction_to(next_position)
	velocity.x = direction.x * wander_speed * delta
	velocity.z = direction.z * wander_speed * delta
	move_and_slide()


func _on_post_detect_wander_timeout() -> void:
	detection_state = DetectionState.NONE
	movement_state = MovementState.IDLE
