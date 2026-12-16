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
			lowest[&"leg_right"] = minf(lowest[&"leg_right"], _sole(&"leg_right", ^"Shin", RigAnimator.PEG_SHIN_M))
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


## Antebraço e lâmina da mão direita, no espaço do boneco.
func _sword_lines() -> Array[Vector3]:
	var hand := rig.joint(&"hand_right")
	var elbow := hand.get_parent() as Node3D
	var to_rig := rig.global_basis.inverse()
	return [(to_rig * (elbow.global_basis * Vector3.DOWN)).normalized(), (to_rig * (hand.global_basis * Vector3.BACK)).normalized()]


func test_sword_follows_the_forearm_without_breaking_the_wrist():
	for speed: float in [0.0, 4.0, 6.5]:
		_run(90, speed)
		for i in 40:
			_run(1, speed)
			var lines := _sword_lines()
			assert_between(rad_to_deg(lines[0].angle_to(lines[1])), 25.0, 68.0, "pulso a %s m/s" % speed)


func test_running_sword_and_body_do_not_tip_sideways():
	_run(90, 6.5)
	for i in 40:
		_run(1, 6.5)
		assert_lt(absf(_sword_lines()[1].x), 0.3, "lâmina")
		assert_lt(absf(rad_to_deg(animator.torso.rotation.z)), 6.0, "tronco")


func test_running_sideways_hardly_tips_the_body():
	motor.velocity = Vector3(6.5, 0, 0)
	for i in 120:
		animator.advance(motor, Vector3.BACK, DT)
	assert_lt(absf(rad_to_deg(animator.torso.rotation.z)), 9.0)


func test_guard_turns_the_shield_to_the_front():
	_arm_left_with("res://combat/weapons/shield.tres")
	input.left.update(true, true, DT)
	for i in 40:
		animator.fighter.step(input, true, DT)
		input.left.update(false, true, DT)
		animator.advance(motor, Vector3.BACK, DT)
	assert_eq(animator.fighter.state, Fighter.State.BLOCK)
	var front := rig.global_basis.inverse() * (rig.joint(&"hand_left").global_basis * Vector3.UP)
	assert_gt(front.normalized().z, 0.85)


func test_flask_reaches_the_mouth():
	_arm_left_with("res://combat/weapons/claw.tres")
	animator.fighter.use(load("res://items/types/heal_flask.tres"), Fighter.Hand.RIGHT)
	var nearest := 1.0
	for i in 120:
		animator.fighter.step(input, true, DT)
		animator.advance(motor, Vector3.BACK, DT)
		var neck := rig.joint(&"hand_right").global_transform * Vector3(0, 0, 0.06)
		nearest = minf(nearest, neck.distance_to(rig.joint(&"head").global_transform * Vector3(0, 0.12, 0.12)))
	assert_lt(nearest, 0.12)


func _arm_left_with(path: String) -> void:
	var stamina := Stamina.new(100.0, 30.0, 0.8)
	var fighter := Fighter.new(stamina, Health.new(100.0))
	fighter.set_weapon(Fighter.Hand.RIGHT, load("res://combat/weapons/rusty_sword.tres"))
	var weapon: WeaponData = load(path)
	fighter.set_weapon(Fighter.Hand.LEFT, weapon)
	animator.fighter = fighter
	rig.set_part(&"arm_left", load("res://player/rig/parts/arm_left_demon.tscn"))
	rig.set_part(&"hand_left", weapon.part)


func test_sword_stays_clear_of_the_raised_shield():
	_arm_left_with("res://combat/weapons/shield.tres")
	input.left.update(true, true, DT)
	for i in 40:
		animator.fighter.step(input, true, DT)
		input.left.update(false, true, DT)
		animator.advance(motor, Vector3.BACK, DT)
	var shield: Node3D = rig.get_part(&"hand_left").get_child(0)
	var sword := rig.joint(&"hand_right").global_transform
	for i in 12:
		var point := shield.global_transform.affine_inverse() * (sword * Vector3(0, 0, i * 0.11))
		assert_false(absf(point.z) < 0.12 and Vector2(point.x, point.y).length() < 0.34, "lâmina a %.2f m" % (i * 0.11))


## Roda o golpe da mão direita e devolve, por quadro, estado e lâmina.
func _record_attack(held_s: float, dedicated: bool) -> Array:
	_arm_left_with("res://combat/weapons/claw.tres")
	for i in 60:
		animator.advance(motor, Vector3.BACK, DT)
	var frames := []
	for i in 50:
		var down := i * DT < held_s
		input.right.update(i == 0 and not dedicated, down and not dedicated, DT, i == 0 and dedicated, down and dedicated)
		animator.fighter.step(input, true, DT)
		animator.advance(motor, Vector3.BACK, DT)
		frames.append([animator.fighter.state, _sword_lines()[1]])
	return frames


func _biggest_jump(frames: Array, state: Fighter.State) -> float:
	var biggest := 0.0
	for i in range(1, frames.size()):
		if frames[i][0] == state:
			biggest = maxf(biggest, rad_to_deg(frames[i][1].angle_to(frames[i - 1][1])))
	return biggest


func test_charging_does_not_snap_from_the_light_windup():
	assert_lt(_biggest_jump(_record_attack(1.0, false), Fighter.State.CHARGE), 18.0)


func test_heavy_button_raises_the_sword_straight_away():
	var frames := _record_attack(1.0, true)
	assert_lt(_biggest_jump(frames, Fighter.State.CHARGE), 18.0)
	for frame: Array in frames:
		if frame[0] == Fighter.State.WINDUP:
			assert_gt(frame[1].y, 0.3, "nunca deita a lâmina de lado")


func test_holding_already_raises_the_sword_before_the_charge():
	var last := Vector3.ZERO
	for frame: Array in _record_attack(1.0, false):
		if frame[0] == Fighter.State.WINDUP:
			last = frame[1]
	assert_gt(last.y, 0.5)


func test_a_tap_still_winds_up_to_the_side():
	var last := Vector3.ZERO
	for frame: Array in _record_attack(0.08, false):
		assert_ne(frame[0], Fighter.State.CHARGE)
		if frame[0] == Fighter.State.WINDUP:
			last = frame[1]
	assert_lt(last.y, 0.35)


func test_thrown_he_lies_on_the_ground_and_stands_again():
	var fighter := Fighter.new(Stamina.new(100.0, 30.0, 0.8), Health.new(100.0))
	animator.fighter = fighter
	motor.fighter = fighter
	var body: Node3D = rig.get_node("Body")
	var hit := Hit.new(10.0, Vector3.FORWARD, true, null)
	hit.launch_m = 7.0
	fighter.receive(hit, Vector3.BACK, false)
	var highest := 0.0
	var flattest := 1.0
	var lowest_head := 2.0
	for i in 130:
		fighter.step(input, true, DT)
		motor.step(input, true, DT)
		animator.advance(motor, Vector3.BACK, DT)
		highest = maxf(highest, body.position.y)
		flattest = minf(flattest, body.basis.y.y)
		lowest_head = minf(lowest_head, rig.joint(&"head").global_position.y)
	assert_gt(highest, 0.5, "sai do chão")
	assert_lt(flattest, 0.2, "deita")
	assert_gt(lowest_head, -0.05, "não entra no chão")
	assert_almost_eq(body.basis.y.y, 1.0, 0.001)
	assert_almost_eq(body.position.length(), 0.0, 0.001)
