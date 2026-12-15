extends GutTest

const SPEEDS: Array[float] = [1.0, 4.0, 6.5]


func test_the_planted_foot_stays_still_on_the_ground():
	for speed in SPEEDS:
		var stride := Gait.stride_m(speed)
		var duty := Gait.duty(speed)
		var first := Gait.step(0.2 * duty, speed)
		for i in 10:
			var p := lerpf(0.2, 0.95, i / 9.0) * duty
			var foot := Gait.step(p, speed)
			# O corpo andou stride * p; o pé recuou o mesmo tanto.
			assert_almost_eq(foot.z + stride * p, first.z + stride * 0.2 * duty, 0.001)
			assert_almost_eq(foot.y, 0.0, 0.001)


func test_the_foot_leaves_the_ground_to_come_forward():
	for speed in SPEEDS:
		var duty := Gait.duty(speed)
		assert_gt(Gait.step(lerpf(duty, 1.0, 0.5), speed).y, 0.05)


func test_the_cycle_closes_without_a_jump():
	for speed in SPEEDS:
		assert_almost_eq(Gait.step(0.9999, speed), Gait.step(0.0, speed), Vector3.ONE * 0.01)
		var duty := Gait.duty(speed)
		assert_almost_eq(Gait.step(duty - 0.0001, speed), Gait.step(duty + 0.0001, speed), Vector3.ONE * 0.01)


func test_running_has_a_moment_with_both_feet_in_the_air():
	assert_lt(Gait.duty(6.5), 0.5)
	assert_gt(Gait.stride_m(6.5), Gait.stride_m(4.0))


func test_two_bones_reach_the_target():
	var target := Vector2(0.2, -0.7)
	var angles := Gait.bend(target, 0.45, 0.4)
	var knee := Vector2(sin(angles.x), -cos(angles.x)) * 0.45
	var shin := angles.x - angles.y
	assert_almost_eq(knee + Vector2(sin(shin), -cos(shin)) * 0.4, target, Vector2.ONE * 0.001)
	assert_gt(angles.y, 0.0)


func test_a_target_out_of_reach_only_stretches_the_leg():
	var angles := Gait.bend(Vector2(0.0, -3.0), 0.45, 0.4)
	assert_almost_eq(angles.x, 0.0, 0.2)
	assert_between(angles.y, 0.0, 0.35)
