extends GutTest


func test_pick_nearest_sorted_and_capped():
	var p := PackedVector3Array([Vector3(10, 0, 0), Vector3(1, 0, 0), Vector3(5, 0, 0), Vector3(20, 0, 0), Vector3(2, 0, 0)])
	assert_eq(AsciiLighting.pick_nearest(p, Vector3.ZERO, 4), PackedInt32Array([1, 4, 2, 0]))


func test_pick_nearest_with_fewer_lights():
	assert_eq(AsciiLighting.pick_nearest(PackedVector3Array([Vector3(3, 0, 0)]), Vector3.ZERO, 4), PackedInt32Array([0]))


func test_pick_nearest_without_lights():
	assert_eq(AsciiLighting.pick_nearest(PackedVector3Array(), Vector3.ZERO, 4).size(), 0)
