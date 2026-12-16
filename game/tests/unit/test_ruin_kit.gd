extends GutTest

const DIR := "res://world/ruins/"
const SOLID := ["arch_broken", "rubble", "bell_fallen", "altar_stone", "statue"]


func test_every_piece_is_painted_solid_and_light():
	for piece_name in SOLID:
		var piece: Node3D = autofree(load(DIR + piece_name + ".tscn").instantiate())
		var triangles := 0
		for part: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			assert_not_null(part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR], piece_name)
			triangles += part.mesh.surface_get_array_index_len(0) / 3
		assert_between(triangles, 300, 16000, piece_name)
		assert_gt(piece.find_children("*", "CollisionShape3D", true, false).size(), 0, piece_name)
