class_name Rifle
extends Node3D

const PROJECTILE: PackedScene = preload("res://player/components/rifle/projectile.tscn")
@onready var timer: Timer = $Timer

func _physics_process(_delta: float) -> void:
	if timer.is_stopped():
			if Input.is_action_just_pressed("shoot"):
				timer.start(0.1)
				$AnimationPlayer.play("shoot")
				var attack := PROJECTILE.instantiate()
				add_child(attack)
				attack.global_transform = global_transform
