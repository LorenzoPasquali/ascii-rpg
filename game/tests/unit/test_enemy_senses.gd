extends GutTest

const EYE := Vector3(0, 1.4, 0)
var data: EnemyData


func before_each():
	data = load("res://enemies/types/lost_1.tres")


func _notices(at: Vector3, noise := 0.0) -> bool:
	return EnemySenses.notices(EYE, Vector3.BACK, at + Vector3.UP, noise, data)


func test_sees_in_front():
	assert_true(_notices(Vector3(0, 0, 8)))
	assert_true(_notices(Vector3(4, 0, 4)))


func test_does_not_see_behind_or_beyond_nine_meters():
	assert_false(_notices(Vector3(0, 0, -2)))
	assert_false(_notices(Vector3(0, 0, 9.5)))


func test_hears_running_behind_but_not_standing():
	assert_true(_notices(Vector3(0, 0, -5), 6.0))
	assert_false(_notices(Vector3(0, 0, -5), 2.5))
	assert_false(_notices(Vector3(0, 0, -2), 0.0))


func test_walls_block_the_sight():
	var world: Node3D = add_child_autofree(Node3D.new())
	var senses := EnemySenses.new()
	await wait_physics_frames(2)
	var space := world.get_world_3d().direct_space_state
	assert_true(senses.sees(space, EYE, Vector3.BACK, Vector3(0, 1, 6), 0.0, data))
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(4, 4, 0.3)
	wall.add_child(shape)
	wall.position = Vector3(0, 1, 3)
	world.add_child(wall)
	await wait_physics_frames(2)
	assert_false(senses.sees(space, EYE, Vector3.BACK, Vector3(0, 1, 6), 0.0, data))
