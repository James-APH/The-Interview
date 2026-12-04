class_name Zombie extends CharacterBody3D

const GameEnums: Resource = preload("res://scripts/components/game_enums.gd")

@onready var bite_noise: AudioStreamPlayer3D = %bite_noise
@onready var ambient_noise: AudioStreamPlayer3D = %ambient_noise
@onready var death_noise: AudioStreamPlayer3D = %death_noise
#region animation names
const ANIM_IDLE := "zombro_animations/idle"
const ANIM_WALK := "zombro_animations/sadwalk"
const ANIM_BITE := "zombro_animations/neck_bite"
const ANIM_DEATH := "zombro_animations/soccer_trip"
#endregion

#region movement types
enum MovementState {
	IDLE,
	MOVING,
	WANDER,
}
#endregion

#region exports
@export_group("Target & World")
@export var target: CharacterBody3D

@export_group("Sound Detection")
@export_subgroup("Noise Travel Detection Distance")
@export_range(0., 10., 1.) var low_noise_travel_distance: float = 5.0
@export_range(0., 15., 1.) var medium_noise_travel_distance: float = 10.0
@export_range(0., 20., 1.) var high_noise_travel_distance: float = 20.0

@export_subgroup("Wander Search Radius")
@export_range(0., 15., 1.) var low_noise_search_radius: float = 15.0
@export_range(0., 10., 1.) var medium_noise_search_radius: float = 10.0
@export_range(0., 5., 1.) var high_noise_search_radius: float = 5.0

@export_subgroup("Search Times")
@export_range(0., 5., 1.) var low_noise_search_time: float = 5.0
@export_range(0., 10., 1.) var medium_noise_search_time: float = 10.0
@export_range(0., 15., 1.) var high_noise_search_time: float = 15.0

@export_subgroup("Wander Search Times")
@export_range(0., 5., 1.) var low_noise_wander_time: float = 3.0
@export_range(0., 10., 1.) var medium_noise_wander_time: float = 5.0
@export_range(0., 15., 1.) var high_noise_wander_time: float = 10.0

@export_group("Movement Speeds")
@export_subgroup("Walk Speed")
@export_range(0.5, 10.0, 0.1) var min_walk_speed: float = 2.5
@export_range(0.5, 10.0, 0.1) var max_walk_speed: float = 4.25

@export_subgroup("Zombie Turning")
@export_range(1.0, 20.0, 0.5) var turn_speed: float = 8.0
@export_range(-180.0, 180.0, 90.0) var model_facing_offset_degrees: float = 0.0

@export_subgroup("Wander Speed")
@export_range(0.1, 5.0, 0.1) var min_wander_speed: float = 0.8
@export_range(0.1, 5.0, 0.1) var max_wander_speed: float = 1.5


@export_group("Sight Detection Settings")
@export_range(1.0, 50.0, 1.0) var min_sight_range: float = 15.0
@export_range(1.0, 50.0, 1.0) var max_sight_range: float = 25.0

@export_group("Time Between Attacks")
@export_range(0.1, 10.0, 0.1) var min_time_between_attacks: float = 1.0
@export_range(0.1, 10.0, 0.1) var max_time_between_attacks: float = 2.0

@export_group("Zombie animation")
@export_range(0.1, 5.0, 0.1) var walk_anim_base_speed: float = 1.25
@export_range(0.0, 30.0, 0.5) var corpse_time: float = 3.0
#endregion

#region onready
@onready var health_component: HealthComponent = $HealthComponent
@onready var apply_damage_component: ApplyDamageComponent = $ApplyDamageComponent
@onready var take_damage_component: TakeDamageComponent = $TakeDamageComponent
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var wander_timer: Timer = $WanderTimer
@onready var search_timer: Timer = $SearchTimer
@onready var attack_wait_time: Timer = $AttackWaitTime
@onready var detection_area: Area3D = $DetectionArea
@onready var anim_player: AnimationPlayer = $better_zomba/AnimationPlayer
#endregion

#region globals
var movement_state: MovementState = MovementState.IDLE
var see_player: bool = false
var can_attack: bool = true
var walking_speed: float
var wander_speed: float
var sight_range: float
#endregion

func _ready() -> void:
	if target:
		var player_noise: NoiseComponent = target.get_node("NoiseComponent")
		player_noise.noise_emitted.connect(_on_sound_heard)
	else:
		printerr("WARNING: zombie has no player assigned")
	sight_range = randf_range(min_sight_range, max_sight_range)
	attack_wait_time.wait_time = randf_range(1,10)
	detection_area.body_entered.connect(_on_detection_area_body_entered)
	detection_area.body_exited.connect(_on_detection_area_body_exited)
	walking_speed = randf_range(min_walk_speed, max_walk_speed)
	wander_speed = randf_range(min_wander_speed, max_wander_speed)
	$AmbientTimer.wait_time = randf_range(3.0, 8.0)
	$AmbientTimer.timeout.connect(_on_ambient_timer_timeout)

func _on_ambient_timer_timeout() -> void:
	_play_ambient_grunt()
	$AmbientTimer.wait_time = randf_range(4.0, 10.0)
	$AmbientTimer.start()
	
func _physics_process(delta: float) -> void:
	var speed: float = 0.0
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	match movement_state:
		MovementState.IDLE:
			_on_idle(delta)
		MovementState.MOVING:
			speed = walking_speed
			if see_player:
				_update_position_by_sight(delta)
			elif nav_agent.is_navigation_finished():
				movement_state = MovementState.IDLE
		MovementState.WANDER:
			speed = wander_speed
	move(speed)
	move_and_slide()
	rotate_zombie(delta)


func _on_idle(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if anim_player.current_animation != "zombro_animations/neck_bite":
		anim_player.play("zombro_animations/idle")

func move(speed: float) -> void:
	var next_position := nav_agent.get_next_path_position()
	var direction := global_position.direction_to(next_position)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if speed > 0.0 and anim_player.current_animation != "zombro_animations/neck_bite":
		anim_player.play("zombro_animations/sadwalk", -1, speed / walk_anim_base_speed)
		
#region movement_by_sound
func _on_sound_heard(source_position: Vector3, noise_intensity: GameEnums.NoiseIntensity) -> void:
	_play_ambient_grunt()
	#print("Zombie heard noise: ", noise_intensity)
	#print("Distance: ", global_position.distance_to(source_position))
	var search_radius: float
	if see_player:
		return
	if movement_state == MovementState.MOVING:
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

func _on_wander_timer_timeout() -> void:
	movement_state = MovementState.IDLE

func _on_search_timer_timeout() -> void:
	_play_ambient_grunt()
	movement_state = MovementState.WANDER
	$WanderTimer.start()
#endregion

#region well_being
func _on_health_component_died() -> void:
	set_physics_process(false) 
	ambient_noise.stop()
	bite_noise.stop()
	death_noise.play()
	anim_player.play("zombro_animations/soccer_trip")
	await anim_player.animation_finished
	queue_free()

func _on_take_damage_component_hurt() -> void:
	print(name, " got hurt")
#endregion well_being

#region movement_by_sight
func _update_position_by_sight(_delta: float) -> void:
	if not is_instance_valid(target):
		see_player = false
		return
	if nav_agent.target_position.distance_to(target.global_position) > 0.5:
		nav_agent.target_position = target.global_position

func _on_detection_area_body_entered(body: Node3D) -> void:
	#_play_ambient_grunt()
	if not body.is_in_group("Player"):
		return
	target = body
	see_player = true
	movement_state = MovementState.MOVING
	nav_agent.target_position = target.global_position

func _on_detection_area_body_exited(body: Node3D) -> void:
	if body == target:
		see_player = false
#endregion

#region attacking
func _on_apply_damage_component_hit_landed(target: Node) -> void:
	#print(name, " bit ", target.name, " (", target.get_parent().name, ")")
	bite_noise.play()
	anim_player.play("zombro_animations/neck_bite")
	attack_wait_time.start()
	can_attack = false

func _on_attack_wait_time_timeout() -> void:
	can_attack = true
	apply_damage_component.reset_hits()
	if see_player:
		movement_state = MovementState.MOVING
	else:
		movement_state = MovementState.IDLE

#endregion attacking

#region Animation Movement
func rotate_zombie(delta: float) -> void:
	var vel_2d := Vector2(velocity.x, velocity.z)
	if vel_2d.length() < 0.1:
		return
	var target_yaw := atan2(velocity.x, velocity.z) + deg_to_rad(model_facing_offset_degrees)
	rotation.y = lerp_angle(rotation.y, target_yaw, turn_speed * delta)
#endregion

func _play_ambient_grunt() -> void:
	if not ambient_noise.playing and not bite_noise.playing and not death_noise.playing:
		ambient_noise.play()
