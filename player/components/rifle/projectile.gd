extends RayCast3D


@export var ray_velocity : float = 50.0

@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var orange_particles: GPUParticles3D = $ORANGE
@onready var red_particles: GPUParticles3D = $RED
@onready var yellow_particles: GPUParticles3D = $YELLOW


const SPEED: float = 40.0
const RANGE: float = 50.0
var dist: float = 0.0


func _physics_process(delta: float) -> void:
	position += global_basis * Vector3.FORWARD * ray_velocity * delta
	target_position = Vector3.FORWARD * ray_velocity * delta
	force_raycast_update()
	if is_colliding():
		mesh.visible = false
		set_physics_process(false)
		red_particles.emitting = true
		orange_particles.emitting = true
		yellow_particles.emitting = true
		await get_tree().create_timer(1.0).timeout
		queue_free()


func _on_timer_timeout() -> void:
	queue_free()
