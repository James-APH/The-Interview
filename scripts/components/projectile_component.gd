extends RayCast3D

@export var ray_velocity : float = 50.0
@export var damage: float = 0.0

@onready var apply_damage_component: ApplyDamageComponent = $ApplyDamageComponent

@onready var orange_particles: GPUParticles3D = $ORANGE
@onready var red_particles: GPUParticles3D = $RED
@onready var yellow_particles: GPUParticles3D = $YELLOW


func _physics_process(delta: float) -> void:
	position += global_basis * Vector3.FORWARD * ray_velocity * delta
	target_position = Vector3.FORWARD * ray_velocity * delta
	force_raycast_update()
	if is_colliding():
		%Bullet.visible = false
		set_physics_process(false)

	if is_colliding() and not apply_damage_component.hit_landed:
		red_particles.emitting = true
		orange_particles.emitting = true
		yellow_particles.emitting = true
		self.kill()

func _on_timer_timeout() -> void:
	queue_free()

func kill() -> void:
	set_physics_process(false)
	await get_tree().create_timer(1.0).timeout
	queue_free()
