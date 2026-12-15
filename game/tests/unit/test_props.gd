extends GutTest

const DIR := "res://world/props/"
const NAMES := [
	"rock_a", "rock_b", "rock_c", "bush_a", "bush_b", "tree_a", "tree_dead", "stump",
	"wall_straight", "wall_broken", "tower", "gate_arch", "column", "column_broken",
]
## Só arbusto se atravessa.
const SOFT := ["bush_a", "bush_b"]


func test_every_prop_is_painted_and_light():
	for prop_name in NAMES:
		var path: String = DIR + prop_name + ".tscn"
		assert_true(ResourceLoader.exists(path), path)
		if not ResourceLoader.exists(path):
			continue
		var prop: Node3D = autofree(load(path).instantiate())
		var triangles := 0
		for piece: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
			var arrays := piece.mesh.surface_get_arrays(0)
			assert_not_null(arrays[Mesh.ARRAY_NORMAL], prop_name)
			assert_not_null(arrays[Mesh.ARRAY_COLOR], prop_name)
			triangles += piece.mesh.get_faces().size() / 3
		assert_between(triangles, 1, 12000, prop_name)


func test_solid_props_stop_the_player():
	for prop_name in NAMES:
		if not ResourceLoader.exists(DIR + prop_name + ".tscn"):
			continue
		var prop: Node3D = add_child_autofree(load(DIR + prop_name + ".tscn").instantiate())
		SolidCollision.build(prop)
		var shapes := prop.find_children("*", "CollisionShape3D", true, false).size()
		if prop_name in SOFT:
			assert_eq(shapes, 0, prop_name)
		else:
			assert_gt(shapes, 0, prop_name)
