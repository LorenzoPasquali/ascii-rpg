class_name AreaPaths
extends RefCounted
## Por onde se pode andar numa área. A malha é calculada na hora de abrir, a
## partir das colisões: quem muda uma parede no editor não precisa refazer nada.

const NODE := "Paths"
const WORLD_MASK := 0b0001
const CELL_M := 0.25
## Mais longe que isto do destino, o caminho não chega lá.
const REACHED_M := 1.6
const NEXT_M := 0.45


static func build(area: Node3D) -> void:
	var old := area.get_node_or_null(NODE)
	if old != null:
		area.remove_child(old)
		old.queue_free()
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = WORLD_MASK
	mesh.cell_size = CELL_M
	mesh.cell_height = CELL_M
	mesh.agent_radius = CELL_M * 2.0
	mesh.agent_height = 1.75
	mesh.agent_max_climb = CELL_M
	mesh.agent_max_slope = 42.0
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, area)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	var map := area.get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(map, CELL_M)
	NavigationServer3D.map_set_cell_height(map, CELL_M)
	var region := NavigationRegion3D.new()
	region.name = NODE
	region.navigation_mesh = mesh
	area.add_child(region)


## Próximo ponto do caminho de `from` até `to`. Sem malha, `to`, em linha reta;
## com malha mas sem caminho, o próprio `from`.
static func next_step(map: RID, from: Vector3, to: Vector3) -> Vector3:
	if NavigationServer3D.map_get_iteration_id(map) == 0 or NavigationServer3D.map_get_regions(map).is_empty():
		return to
	var path := NavigationServer3D.map_get_path(map, from, to, true)
	if path.is_empty():
		return to
	if path[-1].distance_to(to) > REACHED_M:
		return from
	for point in path:
		if Vector2(point.x - from.x, point.z - from.z).length() > NEXT_M:
			return point
	return to
