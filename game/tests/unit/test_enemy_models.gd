extends GutTest

const TYPES := ["lost_1", "lost_2", "lost_3"]
const JOINTS := ["Body/Hips", "Body/Hips/LegLeft/Shin", "Body/Hips/LegRight/Shin", "Body/Torso", "Body/Torso/Head",
	"Body/Torso/ArmLeft/Forearm", "Body/Torso/ArmRight/Forearm"]


func _rig(type: String) -> Node3D:
	var enemy: Enemy = load("res://enemies/types/%s.tscn" % type).instantiate()
	add_child_autofree(enemy)
	return enemy.rig


func _meshes(type: String) -> Array:
	return _rig(type).find_children("*", "MeshInstance3D", true, false)


func test_every_type_has_all_the_joints():
	for type: String in TYPES:
		var rig := _rig(type)
		for joint: String in JOINTS:
			assert_not_null(rig.get_node_or_null(joint), "%s %s" % [type, joint])


func test_no_body_is_too_heavy():
	for type: String in TYPES:
		var triangles := 0
		for part: MeshInstance3D in _meshes(type):
			triangles += (part.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		assert_between(triangles, 5000, 15000, type)


func test_no_red_or_orange_in_the_bodies():
	for type: String in TYPES:
		for part: MeshInstance3D in _meshes(type):
			var worst := 0.0
			for color: Color in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
				worst = maxf(worst, color.r - maxf(color.g, color.b))
			assert_lt(worst, 0.12, "%s %s" % [type, part.get_path()])
