extends GutTest

const DT := 1.0 / 60.0


func _cloth() -> ClothChain:
	var cloth := ClothChain.new()
	cloth.bones = 4
	cloth.length_m = 1.0
	var mesh := MeshInstance3D.new()
	cloth.add_child(mesh)
	add_child_autofree(cloth)
	return cloth


func test_the_tip_arrives_after_the_top():
	var cloth := _cloth()
	for i in 4:
		cloth.blow(Vector2(0.8, 0.0), 0.0, DT)
	assert_gt(cloth.angle_at(0).x, cloth.angle_at(3).x)


func test_it_settles_on_the_wind():
	var cloth := _cloth()
	for i in 400:
		cloth.blow(Vector2(0.8, 0.0), 0.0, DT)
	assert_gt(cloth.angle_at(3).x, cloth.angle_at(0).x)
	assert_almost_eq(cloth.angle_at(3).x, 0.8 * ClothChain.TIP_SHARE, 0.02)


func test_it_never_enters_the_body():
	var cloth := _cloth()
	for i in 60:
		cloth.blow(Vector2(-1.5, 0.0), 1.0, DT)
		for bone in 4:
			assert_gt(cloth.angle_at(bone).x, -0.1)


func test_the_mesh_follows_the_bones():
	var cloth := _cloth()
	var mesh: MeshInstance3D = cloth.get_child(0)
	assert_eq(cloth.get_bone_count(), 4)
	assert_eq(mesh.skin.get_bind_count(), 4)
