extends GutTest


func test_w_goes_up_the_screen():
	var move := Aim.world_move(Vector2(0, -1), deg_to_rad(45.0))
	assert_almost_eq(move, Vector3(-0.7071, 0, -0.7071), Vector3.ONE * 0.001)


func test_faces_the_cursor_on_the_player_height():
	var facing := Aim.facing(Vector3(5, 11, 0), Vector3.DOWN, Vector3(0, 1, 0), Vector3.BACK)
	assert_almost_eq(facing, Vector3.RIGHT, Vector3.ONE * 0.001)


func test_cursor_over_the_player_keeps_the_direction():
	assert_eq(Aim.facing(Vector3(0.2, 10, 0), Vector3.DOWN, Vector3.ZERO, Vector3.BACK), Vector3.BACK)


func test_ray_that_never_reaches_the_ground_keeps_the_direction():
	assert_eq(Aim.facing(Vector3(0, 10, 0), Vector3.RIGHT, Vector3.ZERO, Vector3.BACK), Vector3.BACK)
	assert_eq(Aim.facing(Vector3(0, 10, 0), Vector3.UP, Vector3.ZERO, Vector3.BACK), Vector3.BACK)
