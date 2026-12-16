class_name SolidCollision
extends RefCounted
## Dá corpo físico às peças 3D do grupo `solid` (ou filhas de um nó do grupo).

const GROUP := "solid"
const BODIES := "SolidBodies"
const WORLD_LAYER := 0b0001

## Malha -> pontos do contorno: calcular é caro, e as peças se repetem.
static var _outlines := {}


## Cria um corpo convexo por peça e devolve quantas ganharam. `root` não
## pode ter escala: a física não aceita corpos esticados, então o tamanho
## de cada peça vai para os pontos da forma.
static func build(root: Node3D) -> int:
	var old := root.get_node_or_null(BODIES)
	if old != null:
		old.free()
	var body := StaticBody3D.new()
	body.name = BODIES
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	root.add_child(body)
	_visit(root, root, body, root.is_in_group(GROUP))
	return body.get_child_count()


static func _visit(node: Node, root: Node3D, body: StaticBody3D, solid: bool) -> void:
	if node == body:
		return
	if solid and node is MeshInstance3D and node.mesh != null:
		body.add_child(_shape_for(node, root))
	for child in node.get_children():
		_visit(child, root, body, solid or child.is_in_group(GROUP))


static func _shape_for(piece: MeshInstance3D, root: Node3D) -> CollisionShape3D:
	var to_root := root.global_transform.affine_inverse() * piece.global_transform
	var center := to_root.origin
	var points := PackedVector3Array()
	for p in _outline(piece.mesh):
		points.append(to_root * p - center)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.position = center
	return holder


static func _outline(mesh: Mesh) -> PackedVector3Array:
	if not _outlines.has(mesh):
		_outlines[mesh] = (mesh.create_convex_shape(true, true) as ConvexPolygonShape3D).points
	return _outlines[mesh]
