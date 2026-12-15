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
	motor.velocity = Vector3(0, 0, 1.7)
	for i in 30:
		animator.advance(motor, Vector3.BACK, DT)
	assert_almost_eq(animator.phase, 0.5, 0.02)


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
	assert_between(lowest, 0.62, 0.78)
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
