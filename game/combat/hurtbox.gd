class_name Hurtbox
extends Area3D
## Parte do mundo que pode apanhar. Fica na altura do peito.

signal struck(hit: Hit)

@export var radius_m := 0.4
## De quem é esta parte, num corpo com várias: um golpe conta uma vez só.
@export var body: Node3D
@export var part: StringName


func _ready() -> void:
	monitoring = false
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius_m
	capsule.height = maxf(1.6, radius_m * 2.0)
	shape.shape = capsule
	add_child(shape)


## Quem apanha: o corpo inteiro, ou a própria caixa quando é só ela.
func victim() -> Node3D:
	return body if body != null else self


func strike(hit: Hit) -> void:
	struck.emit(hit)
