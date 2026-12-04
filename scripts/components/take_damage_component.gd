class_name TakeDamageComponent extends Area3D
signal hurt

@export var health_component: HealthComponent
@export var invulnerable: bool = false

func _ready() -> void:
	assert(health_component != null, "TakeDamageComponent requires a HealthComponent")
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area3D) -> void:
	if invulnerable:
		return
	if not area.is_in_group("hitbox"):
		return

	if area.has_method("try_register_hit"):
		if not area.try_register_hit(self):
			return
	if not "damage" in area:
		return

	health_component.damage(area.damage)
	hurt.emit()
