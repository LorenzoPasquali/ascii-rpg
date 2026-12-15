extends GutTest


func _stretched_box(in_group: bool) -> Node3D:
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.scale = Vector3(4, 1, 1)
	mesh.position = Vector3(10, 0, 0)
	if in_group:
		mesh.add_to_group("solid")
	root.add_child(mesh)
	add_child_autofree(root)
	return root


func test_body_has_the_stretched_size_and_no_scale():
	var root := _stretched_box(true)
	assert_eq(SolidCollision.build(root), 1)
	var shape: CollisionShape3D = root.find_children("*", "CollisionShape3D", true, false)[0]
	assert_almost_eq(shape.global_basis.get_scale(), Vector3.ONE, Vector3.ONE * 0.001)
	await wait_physics_frames(2)
	var space := root.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 0, 0), Vector3(20, 0, 0))
	assert_almost_eq(space.intersect_ray(ray).position.x, 8.0, 0.1)


func test_ignores_what_is_not_solid():
	assert_eq(SolidCollision.build(_stretched_box(false)), 0)


func test_building_twice_does_not_duplicate():
	var root := _stretched_box(true)
	SolidCollision.build(root)
	SolidCollision.build(root)
	assert_eq(root.find_children("*", "CollisionShape3D", true, false).size(), 1)
