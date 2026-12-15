extends GutTest

var walker: LabWalker


func before_each():
	var path := Path3D.new()
	path.curve = Curve3D.new()
	path.curve.add_point(Vector3.ZERO)
	path.curve.add_point(Vector3(20, 0, 0))
	walker = LabWalker.new()
	walker.speed_mps = 2.0
	path.add_child(walker)
	add_child_autofree(path)
	walker.set_process(false)
	watch_signals(walker)


func test_walks_at_the_given_speed():
	walker.advance(1.5)
	assert_almost_eq(walker.progress, 3.0, 0.001)


func test_steps_every_half_meter_only_inside_water():
	walker.advance(1.0)
	assert_signal_emit_count(walker, "stepped_in_water", 0)
	walker.in_water = true
	for i in 10:
		walker.advance(0.11)
	assert_signal_emit_count(walker, "stepped_in_water", 4)
