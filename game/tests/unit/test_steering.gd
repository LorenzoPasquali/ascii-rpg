extends GutTest

const NONE: PackedVector3Array = []


func test_goes_straight_when_free():
	assert_almost_eq(Steering.direction(Vector3.BACK, false, false, false, NONE), Vector3.BACK, Vector3.ONE * 0.001)


func test_turns_to_the_free_side():
	# De frente para +Z, a esquerda é +X.
	assert_gt(Steering.direction(Vector3.BACK, false, true, true, NONE).x, 0.5)
	assert_lt(Steering.direction(Vector3.BACK, true, true, false, NONE).x, -0.5)
	assert_lt(Steering.direction(Vector3.BACK, true, false, false, NONE).x, -0.2)


func test_pushes_away_from_neighbours():
	var way := Steering.direction(Vector3.BACK, false, false, false, PackedVector3Array([Vector3(0.6, 0, 0)]))
	assert_lt(way.x, -0.2)
	assert_almost_eq(way.length(), 1.0, 0.001)


func test_standing_still_stays_still_when_alone():
	assert_eq(Steering.direction(Vector3.ZERO, false, false, false, NONE), Vector3.ZERO)
