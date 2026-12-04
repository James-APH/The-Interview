@tool
extends Node3D

@export_range(0.05, 5.0, 0.05) var swarm_radius: float = 0.45:
	set(value):
		swarm_radius = value
		_update_swarm()

@export_range(1, 2000, 1) var fly_count: int = 15:
	set(value):
		fly_count = value
		_update_swarm()

@export var auto_scale_amount: bool = false:
	set(value):
		auto_scale_amount = value
		_update_swarm()

@export var flies_per_cubic_meter: float = 35.0:
	set(value):
		flies_per_cubic_meter = value
		_update_swarm()

@export var show_editor_bounds: bool = true:
	set(value):
		show_editor_bounds = value
		_update_debug_sphere()

@export var bounds_color := Color(0.55, 0.85, 0.25, 0.6):
	set(value):
		bounds_color = value
		_update_debug_sphere()

@onready var fly_particles: GPUParticles3D = %FlyParticles
var _mat: ParticleProcessMaterial
var _debug_mesh: MeshInstance3D


func _ready() -> void:
	if not fly_particles:
		push_warning("FlySwarm: %FlyParticles node not found.")
		return

	if fly_particles.process_material:
		_mat = fly_particles.process_material.duplicate() as ParticleProcessMaterial
		fly_particles.process_material = _mat

	_update_swarm()


func _update_swarm() -> void:
	if not is_node_ready() or not fly_particles:
		return

	if not _mat and fly_particles.process_material:
		_mat = fly_particles.process_material.duplicate() as ParticleProcessMaterial
		fly_particles.process_material = _mat

	if _mat:
		_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		_mat.emission_sphere_radius = swarm_radius

	# Pad the visibility AABB slightly so turbulent flies don't pop out near the edge
	var padded_radius := swarm_radius + 0.75
	fly_particles.visibility_aabb = AABB(Vector3.ONE * -padded_radius, Vector3.ONE * (padded_radius * 2.0))

	if auto_scale_amount:
		var volume: float = (4.0 / 3.0) * PI * pow(swarm_radius, 3.0)
		fly_particles.amount = maxi(3, roundi(volume * flies_per_cubic_meter))
	else:
		fly_particles.amount = fly_count

	_update_debug_sphere()


func _update_debug_sphere() -> void:
	if not is_node_ready():
		return

	# Never show the preview sphere during actual gameplay
	if not Engine.is_editor_hint() or not show_editor_bounds:
		if is_instance_valid(_debug_mesh):
			_debug_mesh.queue_free()
			_debug_mesh = null
		return

	if not is_instance_valid(_debug_mesh):
		_debug_mesh = MeshInstance3D.new()
		_debug_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_debug_mesh)

	var sphere := SphereMesh.new()
	sphere.radius = swarm_radius
	sphere.height = swarm_radius * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	_debug_mesh.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(bounds_color.r, bounds_color.g, bounds_color.b, 0.15)
	_debug_mesh.material_override = mat
