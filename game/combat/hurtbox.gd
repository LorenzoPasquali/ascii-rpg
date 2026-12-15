class_name Hurtbox
extends Area3D
## Parte do mundo que pode apanhar. Fica na altura do peito.

signal struck(hit: Hit)

@export var radius_m := 0.4


func _ready() -> void:
	monitoring = false
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius_m
	capsule.height = maxf(1.6, radius_m * 2.0)
	shape.shape = capsule
	add_child(shape)


func strike(hit: Hit) -> void:
	struck.emit(hit)
