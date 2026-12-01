@tool
extends Node3D

@export var box_extents := Vector3(5.0, 2.5, 5.0):
	set(value):
		box_extents = value
		_update_dust()

@export_range(10, 10000, 10) var amount: int = 800:
	set(value):
		amount = value
		_update_dust()

@export var auto_scale_amount: bool = false:
	set(value):
		auto_scale_amount = value
		_update_dust()

@export var density_per_cubic_meter: float = 4.0:
	set(value):
		density_per_cubic_meter = value
		_update_dust()

@export var show_editor_bounds: bool = true:
	set(value):
		show_editor_bounds = value
		_update_debug_box()

@export var bounds_color := Color(0.4, 0.85, 1.0, 0.6):
	set(value):
		bounds_color = value
		_update_debug_box()

@onready var dust_particles: GPUParticles3D = %DustParticles
var _mat: ParticleProcessMaterial
var _debug_mesh: MeshInstance3D


func _ready() -> void:
	if not dust_particles:
		push_warning("DustZone: %DustParticles node not found.")
		return

	if dust_particles.process_material:
		_mat = dust_particles.process_material.duplicate() as ParticleProcessMaterial
		dust_particles.process_material = _mat

	_update_dust()


func _update_dust() -> void:
	if not is_node_ready() or not dust_particles:
		return

	if not _mat and dust_particles.process_material:
		_mat = dust_particles.process_material.duplicate() as ParticleProcessMaterial
		dust_particles.process_material = _mat

	if _mat:
		_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		_mat.emission_box_extents = box_extents

	dust_particles.visibility_aabb = AABB(-box_extents - Vector3.ONE, (box_extents + Vector3.ONE) * 2.0)

	if auto_scale_amount:
		var volume: float = (box_extents.x * 2.0) * (box_extents.y * 2.0) * (box_extents.z * 2.0)
		dust_particles.amount = maxi(10, int(volume * density_per_cubic_meter))
	else:
		dust_particles.amount = amount

	_update_debug_box()

func _update_debug_box() -> void:
	if not is_node_ready():
		return

	# Never show the preview box during actual gameplay
	if not Engine.is_editor_hint() or not show_editor_bounds:
		if is_instance_valid(_debug_mesh):
			_debug_mesh.queue_free()
			_debug_mesh = null
		return

	if not is_instance_valid(_debug_mesh):
		_debug_mesh = MeshInstance3D.new()
		_debug_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_debug_mesh)

	# BoxMesh uses full size, while emission_box_extents uses half-extents (* 2.0)
	var box := BoxMesh.new()
	box.size = box_extents * 2.0
	_debug_mesh.mesh = box

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED # Visible even when your camera is inside the box
	mat.albedo_color = Color(bounds_color.r, bounds_color.g, bounds_color.b, 0.12)
	_debug_mesh.material_override = mat
