@tool
class_name Limit
extends StaticBody3D
## Parede invisível, para ninguém sair do mapa. Só aparece no editor.

@export var size_m := Vector3(8, 6, 1):
	set(value):
		size_m = value.max(Vector3.ONE * 0.2)
		_rebuild()

var _shape: CollisionShape3D


func _ready() -> void:
	_shape = CollisionShape3D.new()
	_shape.shape = BoxShape3D.new()
	add_child(_shape)
	_rebuild()


func _rebuild() -> void:
	if _shape != null:
		(_shape.shape as BoxShape3D).size = size_m
		_shape.position.y = size_m.y * 0.5
