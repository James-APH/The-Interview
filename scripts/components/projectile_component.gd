extends RayCast3D

@export var ray_velocity : float = 50.0
@export var damage: float = 0.0
@export var impact_force: float = 0.1

@onready var apply_damage_component: ApplyDamageComponent = $ApplyDamageComponent

@onready var orange_particles: GPUParticles3D = $ORANGE
@onready var red_particles: GPUParticles3D = $RED
@onready var yellow_particles: GPUParticles3D = $YELLOW


func _physics_process(delta: float) -> void:
	position += global_basis * Vector3.FORWARD * ray_velocity * delta
	target_position = Vector3.FORWARD * ray_velocity * delta
	force_raycast_update()
	if not is_colliding():
		return

	var collider := get_collider()
	
	# Break the lock first so freeze = false before applying impulse
	if collider.has_method("break_lock"):
		collider.break_lock()
			
	if collider is RigidBody3D:
		var push_direction := global_basis * Vector3.FORWARD
		var hit_offset = get_collision_point() - collider.global_position
		collider.apply_impulse(push_direction * impact_force, hit_offset)
	%Bullet.visible = false
	set_physics_process(false)
	red_particles.emitting = true
	orange_particles.emitting = true
	yellow_particles.emitting = true
	kill()

func _on_timer_timeout() -> void:
	queue_free()


func kill() -> void:
	set_physics_process(false)
	await get_tree().create_timer(1.0).timeout
	queue_free()
