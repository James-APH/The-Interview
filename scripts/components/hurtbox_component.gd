class_name HurtboxComponent extends Area3D

signal hurt

@export var health_component: HealthComponent
@export var invulnerable: bool = false

var _body: Node
var shape: Shape3D


func _init(_shape: Shape3D, _invulnerable: bool) -> void:
	self.shape = _shape
	invulnerable = _invulnerable
	self._body = get_parent()

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area3D) -> void:
	if invulnerable:
		return
	if not area.is_in_group("hitbox") and not area.get_parent().is_in_group("enemies"):
		return

	if area.has_method("try_register_hit"):
		if not area.try_register_hit(self):
			return

	var damage: float = area.damage

	var source = area.source_node if ("source_node" in area) else null
	if source != null and not is_instance_valid(source):
		source = null

	health_component.damage(damage)
	hurt.emit()

	area.on_hurtbox_hit()
