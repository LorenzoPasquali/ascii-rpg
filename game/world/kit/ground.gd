@tool
class_name Ground
extends StaticBody3D
## Pedaço de chão, do tamanho que se quiser. A superfície fica na altura da
## peça; para um andar de cima, suba a peça 3 m e deixe `depth_m` em 3.

const MATERIAL := preload("res://materials/ground.tres")
const MUD := preload("res://materials/mud.tres")
## O desenho do chão foi feito para 40 m: assim ele não estica.
const PATTERN_M := 40.0

## Largura (X) e comprimento (Z), em metros.
@export var size_m := Vector2(8, 8):
	set(value):
		size_m = value.max(Vector2.ONE * 0.5)
		_rebuild()
## Quanto desce: os lados aparecem quando há um andar embaixo.
@export_range(0.5, 12.0) var depth_m := 1.0:
	set(value):
		depth_m = value
		_rebuild()

## Lama escura, no lugar da terra (o Pântano).
@export var mud := false:
	set(value):
		mud = value
		if _mesh != null:
			_mesh.material_override = MUD if mud else MATERIAL

var _mesh: MeshInstance3D
var _shape: CollisionShape3D


## Os filhos nascem aqui e não são gravados na cena.
func _ready() -> void:
	_mesh = MeshInstance3D.new()
	_mesh.material_override = MUD if mud else MATERIAL
	add_child(_mesh)
	_shape = CollisionShape3D.new()
	_shape.shape = BoxShape3D.new()
	add_child(_shape)
	_rebuild()


func _rebuild() -> void:
	if _mesh == null:
		return
	(_shape.shape as BoxShape3D).size = Vector3(size_m.x, depth_m, size_m.y)
	_shape.position.y = -depth_m * 0.5
	var half := Vector3(size_m.x * 0.5, 0, size_m.y * 0.5)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_face(tool, Vector3(-half.x, 0, -half.z), Vector3(half.x * 2, 0, 0), Vector3(0, 0, half.z * 2), Vector3.UP)
	var down := Vector3(0, -depth_m, 0)
	_face(tool, Vector3(-half.x, 0, half.z), Vector3(half.x * 2, 0, 0), down, Vector3.BACK)
	_face(tool, Vector3(half.x, 0, -half.z), Vector3(-half.x * 2, 0, 0), down, Vector3.FORWARD)
	_face(tool, Vector3(half.x, 0, half.z), Vector3(0, 0, -half.z * 2), down, Vector3.RIGHT)
	_face(tool, Vector3(-half.x, 0, -half.z), Vector3(0, 0, half.z * 2), down, Vector3.LEFT)
	_mesh.mesh = tool.commit()


## Retângulo a partir de `corner`, com os lados `a` e `b`.
func _face(tool: SurfaceTool, corner: Vector3, a: Vector3, b: Vector3, normal: Vector3) -> void:
	for at: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		var p := corner + a * at.x + b * at.y
		tool.set_normal(normal)
		tool.set_uv((Vector2(p.x, p.z) if normal.y > 0.5 else Vector2(p.x + p.z, p.y)) / PATTERN_M)
		tool.add_vertex(p)
