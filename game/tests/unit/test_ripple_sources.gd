extends GutTest


func test_unused_slots_are_far_in_the_past():
	var r := RippleSources.new()
	r.add(Vector2(1, 2), 5.0)
	var u := r.to_uniform()
	assert_eq(u.size(), 8)
	assert_eq(u[0], Vector3(1, 2, 5.0))
	assert_eq(u[7], Vector3(0, 0, -1000.0))


func test_oldest_is_replaced_when_full():
	var r := RippleSources.new()
	for i in 10:
		r.add(Vector2(i, 0), float(i))
	var times := []
	for v in r.to_uniform():
		times.append(v.z)
	times.sort()
	assert_eq(times, [2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0])
