extends GutTest

const DT := 1.0 / 60.0

var rig: PlayerRig
var animator: RigAnimator
var motor: PlayerMotor
var input: PlayerInput


func before_each():
	rig = add_child_autofree(load("res://player/rig/player_rig.tscn").instantiate())
	animator = rig.get_node("Animator")
	motor = PlayerMotor.new(PlayerTuning.new(), PlayerAbilities.new(), Stamina.new(100.0, 30.0, 0.8))
	input = PlayerInput.new()


func test_legs_follow_the_movement():
	assert_almost_eq(RigAnimator.legs_yaw(Vector3.BACK, Vector3.BACK), 0.0, 0.001)
	assert_almost_eq(RigAnimator.legs_yaw(Vector3.BACK, Vector3.RIGHT), PI / 2, 0.001)
	assert_false(RigAnimator.is_backward(Vector3.BACK, Vector3.RIGHT))


func test_walking_away_from_the_cursor_steps_backward():
	assert_true(RigAnimator.is_backward(Vector3.BACK, Vector3.FORWARD))
	assert_almost_eq(RigAnimator.legs_yaw(Vector3.BACK, Vector3.FORWARD), 0.0, 0.001)


func test_no_movement_keeps_the_legs_straight():
	assert_eq(RigAnimator.legs_yaw(Vector3.BACK, Vector3.ZERO), 0.0)


func test_phase_advances_with_distance():
	motor.velocity = Vector3(0, 0, 4.0)
	for i in 60:
		animator.advance(motor, Vector3.BACK, DT)
	var before := animator.phase
	for i in 6:
		animator.advance(motor, Vector3.BACK, DT)
	assert_almost_eq(fposmod(animator.phase - before, 1.0), 0.4 / Gait.stride_m(4.0), 0.01)


func test_phase_is_still_when_blocked_by_a_wall():
	motor.velocity = Vector3.ZERO
	var before := animator.phase
	for i in 30:
		animator.advance(motor, Vector3.BACK, DT)
	assert_eq(animator.phase, before)


func test_roll_turns_over_and_ends_upright():
	var body: Node3D = rig.get_node("Body")
	var lowest := 1.0
	input.dodge = true
	for i in 40:
		motor.step(input, true, DT)
		input.dodge = false
		animator.advance(motor, Vector3.BACK, DT)
		lowest = minf(lowest, body.basis.y.y)
	assert_lt(lowest, -0.9)
	assert_almost_eq(body.basis.y, Vector3.UP, Vector3.ONE * 0.001)
	assert_almost_eq(body.position, Vector3.ZERO, Vector3.ONE * 0.001)


func _land_from(fall_mps: float) -> void:
	motor.state = PlayerMotor.State.AIR
	motor.velocity = Vector3(0, -fall_mps, 0)
	for i in 5:
		animator.advance(motor, Vector3.BACK, DT)
	motor.state = PlayerMotor.State.GROUND
	motor.velocity = Vector3.ZERO


func test_landing_bends_the_body_and_recovers():
	var torso: Node3D = rig.get_node("Body/Torso")
	_land_from(7.0)
	var lowest := 1.0
	for i in 20:
		animator.advance(motor, Vector3.BACK, DT)
		lowest = minf(lowest, torso.position.y)
	assert_between(lowest, 0.6, 0.82)
	for i in 60:
		animator.advance(motor, Vector3.BACK, DT)
	assert_almost_eq(torso.position.y, RigAnimator.HIP_HEIGHT_M, 0.015)


func test_a_huge_fall_does_not_fold_the_body():
	var torso: Node3D = rig.get_node("Body/Torso")
	_land_from(60.0)
	for i in 20:
		animator.advance(motor, Vector3.BACK, DT)
		assert_gt(torso.position.y, 0.5)


func test_braking_leans_back():
	var torso: Node3D = rig.get_node("Body/Torso")
	motor.velocity = Vector3(0, 0, 6.5)
	for i in 60:
		animator.advance(motor, Vector3.BACK, DT)
	var running := torso.rotation.x
	motor.velocity = Vector3.ZERO
	var most_back := running
	for i in 20:
		animator.advance(motor, Vector3.BACK, DT)
		most_back = minf(most_back, torso.rotation.x)
	assert_lt(most_back, -0.02)


func test_roll_follows_the_dodge_even_if_the_aim_flips():
	var body: Node3D = rig.get_node("Body")
	input.dodge = true
	input.facing = Vector3.BACK
	motor.step(input, true, DT)
	input.dodge = false
	for i in 8:
		motor.step(input, true, DT)
	# O boneco ainda não girou, mas a mira já virou para trás.
	animator.advance(motor, Vector3.FORWARD, DT)
	assert_gt((body.basis * Vector3.UP).z, 0.2)


func _run(frames: int, speed: float) -> void:
	motor.velocity = Vector3(0, 0, speed)
	for i in frames:
		animator.advance(motor, Vector3.BACK, DT)


func test_feet_stay_near_the_ground_and_touch_it():
	for speed: float in [4.0, 6.5]:
		_run(60, speed)
		var lowest := {&"leg_left": 1.0, &"leg_right": 1.0}
		for i in 40:
			_run(1, speed)
			lowest[&"leg_left"] = minf(lowest[&"leg_left"], _sole(&"leg_left", ^"Shin/Foot", 0.07))
			lowest[&"leg_right"] = minf(lowest[&"leg_right"], _sole(&"leg_right", ^".", RigAnimator.PEG_M))
		for slot: StringName in lowest:
			assert_between(lowest[slot], -0.07, 0.05, "%s a %s m/s" % [slot, speed])


func _sole(slot: StringName, path: NodePath, down: float) -> float:
	var joint: Node3D = rig.get_part(slot).get_node(path)
	return (joint.global_transform * Vector3(0, -down, 0)).y


func test_running_bends_the_elbows():
	rig.set_part(&"arm_left", load("res://player/rig/parts/arm_left_demon.tscn"))
	_run(60, 6.5)
	assert_lt(rig.get_part(&"arm_left").get_node("Forearm").rotation.x, deg_to_rad(-50))


func test_the_hand_follows_the_forearm():
	_run(60, 6.5)
	var forearm: Node3D = rig.get_part(&"arm_right").get_node("Forearm")
	assert_almost_eq(rig.joint(&"hand_right").get_parent().global_transform.origin, forearm.global_transform.origin, Vector3.ONE * 0.001)


func test_the_skirt_opens_for_the_legs():
	_run(60, 6.5)
	var widest := 0.0
	for i in 40:
		_run(1, 6.5)
		widest = minf(widest, (rig.get_part(&"chest").get_node("Skirt/Front") as Node3D).rotation.x)
	assert_lt(widest, deg_to_rad(-15))
