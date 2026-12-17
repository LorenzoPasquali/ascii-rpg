@tool
class_name EnemySpot
extends Marker3D
## Posto de um inimigo. Ele olha para a seta azul (Z). Marker3D filhos viram a
## ronda dele; sem filhos, fica de guarda.

const SCENES: Array[String] = [
	"res://enemies/types/lost_1.tscn", "res://enemies/types/lost_2.tscn", "res://enemies/types/lost_3.tscn",
	"res://enemies/types/drowned.tscn", "res://enemies/types/sentinel.tscn",
	"res://enemies/types/skeleton.tscn",
]
const LOOKS: Array[Vector3] = [Vector3(0.6, 1.6, 0.5), Vector3(0.45, 1.35, 0.45), Vector3(0.95, 2.1, 0.8), Vector3(0.6, 1.4, 0.6), Vector3(0.95, 2.1, 0.8), Vector3(0.5, 1.6, 0.5)]

@export_enum("Arrastado", "Ligeiro", "Pesado", "Afogado", "Sentinela", "Esqueleto") var type := 0:
	set(value):
		type = value
		_show_in_editor()
## Postos com o mesmo nome formam um bando e batem um de cada vez.
@export var group: StringName
## Equipamento que cai dele na primeira morte (ver `GearCatalog`), com um
## nome que nenhum outro tenha em `gift_id`.
@export var gift: StringName
@export var gift_id: StringName

var _ghost: MeshInstance3D


func _ready() -> void:
	_show_in_editor()


func scene() -> PackedScene:
	return load(SCENES[type])


## A ronda, em relação ao posto.
func route() -> PackedVector3Array:
	var points := PackedVector3Array()
	for child in get_children():
		if child is Marker3D:
			points.append(child.global_position - global_position)
	if not points.is_empty():
		points.insert(0, Vector3.ZERO)
	return points


## No editor, uma caixa do tamanho do inimigo mostra onde ele fica.
func _show_in_editor() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	if _ghost == null:
		_ghost = MeshInstance3D.new()
		_ghost.mesh = BoxMesh.new()
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.8, 0.3, 0.3, 0.6)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost.material_override = paint
		add_child(_ghost, false, Node.INTERNAL_MODE_FRONT)
	(_ghost.mesh as BoxMesh).size = LOOKS[type]
	_ghost.position.y = LOOKS[type].y * 0.5
