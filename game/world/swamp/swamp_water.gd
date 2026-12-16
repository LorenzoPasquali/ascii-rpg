@tool
class_name SwampWater
extends Water
## Água rasa e barrenta, do tamanho que se quiser: deixa o passo mais lento
## e faz anéis. Sem reflexo, para pesar pouco.

@export var size_m := Vector2(8, 8):
	set(value):
		size_m = value.max(Vector2.ONE)
		_resize()
@export var shape: CollisionShape3D
## Barrenta, no lugar do azul dos lagos.
@export var tint := Color(0.11, 0.12, 0.08, 1)


func _ready() -> void:
	_resize()
	if not Engine.is_editor_hint():
		super()
		_material.set_shader_parameter("water_color", tint)


func _resize() -> void:
	if surface == null or shape == null:
		return
	(surface.mesh as PlaneMesh).size = size_m
	(shape.shape as BoxShape3D).size = Vector3(size_m.x, 1.0, size_m.y)
