extends GutTest

const DT := 1.0 / 60.0
var tuning: PlayerTuning
var abilities: PlayerAbilities
var stamina: Stamina
var motor: PlayerMotor
var input: PlayerInput


func before_each():
	tuning = PlayerTuning.new()
	abilities = PlayerAbilities.new()
	abilities.jump = true
	stamina = Stamina.new(100.0, 30.0, 0.8)
	motor = PlayerMotor.new(tuning, abilities, stamina)
	input = PlayerInput.new()
	input.facing = Vector3.BACK


## Anda `seconds` no chão e devolve o deslocamento.
func _run(seconds: float, on_floor := true) -> Vector3:
	var moved := Vector3.ZERO
	for i in roundi(seconds / DT):
		moved += motor.step(input, on_floor, DT) * DT
		input.dodge = false
		input.jump = false
	return moved


func test_walks_and_runs_at_the_tuned_speed():
	input.move = Vector3.RIGHT
	_run(0.5)
	assert_almost_eq(motor.velocity.x, 4.0, 0.01)
	input.run = true
	_run(0.5)
	assert_almost_eq(motor.velocity.x, 6.5, 0.01)


func test_stops_quickly_without_input():
	input.move = Vector3.RIGHT
	_run(0.5)
	input.move = Vector3.ZERO
	_run(0.15)
	assert_eq(motor.velocity.x, 0.0)


func test_running_out_of_stamina_walks_until_20():
	input.move = Vector3.RIGHT
	input.run = true
	stamina.drain(99.0)
	_run(0.5)
	assert_false(motor.running)
	var switches := 0
	var before: bool = motor.running
	while stamina.current < 19.0:
		_run(DT)
		switches += int(motor.running != before)
		before = motor.running
	assert_eq(switches, 0)
	_run(0.2)
	assert_true(motor.running)


func test_standing_still_with_shift_spends_nothing():
	input.run = true
	_run(1.0)
	assert_eq(stamina.current, 100.0)


func test_dodge_distance_cost_and_direction():
	input.move = Vector3.LEFT
	input.dodge = true
	var moved := _run(tuning.dodge_s)
	assert_almost_eq(moved.x, -4.0, 0.2)
	assert_eq(stamina.current, 75.0)


func test_dodge_without_keys_goes_where_it_looks():
	input.dodge = true
	assert_almost_eq(_run(tuning.dodge_s).z, 4.0, 0.2)


func test_invulnerable_only_in_the_window():
	input.dodge = true
	_run(0.033)
	assert_false(motor.is_invulnerable())
	_run(0.1)
	assert_true(motor.is_invulnerable())
	_run(0.25)
	assert_false(motor.is_invulnerable())


func test_no_dodge_in_the_air_or_without_stamina():
	_run(0.2, false)
	input.dodge = true
	_run(DT, false)
	assert_eq(motor.state, PlayerMotor.State.AIR)
	stamina.drain(100.0)
	_run(DT)
	input.dodge = true
	_run(DT)
	assert_eq(motor.state, PlayerMotor.State.GROUND)


func test_jump_reaches_the_tuned_height():
	input.jump = true
	var height := motor.step(input, true, DT).y * DT
	input.jump = false
	var peak := height
	while motor.velocity.y > 0.0:
		height += motor.step(input, false, DT).y * DT
		peak = maxf(peak, height)
	assert_almost_eq(peak, 1.2, 0.1)
	assert_eq(stamina.current, 85.0)


func test_jump_needs_the_ability():
	abilities.jump = false
	input.jump = true
	_run(DT)
	assert_eq(motor.state, PlayerMotor.State.GROUND)
	assert_eq(stamina.current, 100.0)


func test_jump_just_after_the_edge_and_just_before_landing():
	_run(0.1)
	_run(0.08, false)
	input.jump = true
	watch_signals(motor)
	_run(DT, false)
	assert_signal_emit_count(motor, "jumped", 1)
	_run(0.6, false)
	input.jump = true
	_run(0.05, false)
	_run(DT)
	assert_signal_emit_count(motor, "jumped", 2)


func test_stop_clears_everything():
	input.dodge = true
	_run(0.1)
	motor.stop()
	assert_eq(motor.velocity, Vector3.ZERO)
	assert_eq(motor.state, PlayerMotor.State.GROUND)
	assert_eq(motor.dodge_progress, 0.0)


func _armed() -> Fighter:
	var fighter := Fighter.new(stamina, Health.new(100.0))
	fighter.set_weapon(Fighter.Hand.RIGHT, load("res://combat/weapons/rusty_sword.tres"))
	motor.fighter = fighter
	return fighter


func test_attacking_slows_the_walk():
	var fighter := _armed()
	input.move = Vector3.RIGHT
	_run(0.5)
	input.right.update(true, true, DT)
	for i in 30:
		fighter.step(input, true, DT)
		motor.step(input, true, DT)
	assert_almost_eq(motor.velocity.x, 1.0, 0.01)


func test_the_swing_steps_forward():
	var fighter := _armed()
	input.right.update(true, false, DT)
	input.right.held = false
	var moved := Vector3.ZERO
	for i in 60:
		fighter.step(input, true, DT)
		var velocity := motor.step(input, true, DT)
		if fighter.state == Fighter.State.ACTIVE or fighter.state == Fighter.State.RECOVER:
			moved += velocity * DT
	assert_almost_eq(moved.z, 0.5, 0.025)


func test_a_dodge_asked_too_early_waits_for_the_recovery():
	var fighter := _armed()
	input.right.update(true, false, DT)
	for i in 32:
		fighter.step(input, true, DT)
	input.dodge = true
	for i in 8:
		fighter.step(input, true, DT)
		motor.step(input, true, DT)
		input.dodge = false
	assert_eq(motor.state, PlayerMotor.State.DODGE)
	assert_eq(fighter.state, Fighter.State.FREE)


func test_shift_held_does_not_run_while_blocking():
	var fighter := _armed()
	fighter.set_weapon(Fighter.Hand.LEFT, load("res://combat/weapons/shield.tres"))
	input.left.update(true, true, DT)
	input.move = Vector3.RIGHT
	input.run = true
	for i in 30:
		fighter.step(input, true, DT)
		motor.step(input, true, DT)
	assert_false(motor.running)
	assert_almost_eq(motor.velocity.x, 4.0 * 0.45, 0.01)


## Distância e tempo de uma esquiva inteira, na faixa pedida.
func _dodge_in(band: LoadRules.Band) -> Vector2:
	motor.band = band
	input.dodge = true
	var moved := Vector3.ZERO
	var time := 0.0
	moved += motor.step(input, true, DT) * DT
	input.dodge = false
	while motor.state == PlayerMotor.State.DODGE:
		time += DT
		var step := motor.step(input, true, DT) * DT
		# O quadro em que ela acaba já é passo de andar.
		if motor.state == PlayerMotor.State.DODGE:
			moved += step
	return Vector2(moved.length(), time)


func test_light_dodge_goes_further():
	var light := _dodge_in(LoadRules.Band.LIGHT)
	assert_almost_eq(light.x, tuning.dodge_light.x, 0.08)
	assert_almost_eq(light.y, tuning.dodge_light.y, DT * 1.5)
	stamina.refill()
	var medium := _dodge_in(LoadRules.Band.MEDIUM)
	assert_almost_eq(medium.x, tuning.dodge_m, 0.08)
	assert_gt(light.x, medium.x)


func test_heavy_dodge_is_short_and_safe_less_long():
	var heavy := _dodge_in(LoadRules.Band.HEAVY)
	assert_almost_eq(heavy.x, tuning.dodge_heavy.x, 0.08)
	assert_almost_eq(heavy.y, tuning.dodge_heavy.y, DT * 1.5)
	motor.band = LoadRules.Band.HEAVY
	stamina.refill()
	input.dodge = true
	var safe := 0.0
	motor.step(input, true, DT)
	input.dodge = false
	while motor.state == PlayerMotor.State.DODGE:
		if motor.is_invulnerable():
			safe += DT
		motor.step(input, true, DT)
	assert_almost_eq(safe, tuning.dodge_heavy.w - tuning.dodge_heavy.z, DT * 1.5)


func test_overloaded_cannot_dodge_nor_run():
	motor.band = LoadRules.Band.OVER
	input.dodge = true
	motor.step(input, true, DT)
	assert_ne(motor.state, PlayerMotor.State.DODGE)
	assert_eq(stamina.current, 100.0)
	input.dodge = false
	input.move = Vector3.RIGHT
	input.run = true
	_run(0.5)
	assert_false(motor.running)
	assert_almost_eq(motor.velocity.x, tuning.walk_mps * PlayerMotor.OVER_WALK, 0.01)


func _leap_run(distance: float, seconds: float, wall_at := INF) -> Vector3:
	var moved := Vector3.ZERO
	var height := 0.0
	var landed := [false]
	motor.leap_landed.connect(func(): landed[0] = true, CONNECT_ONE_SHOT)
	motor.leap(Vector3.BACK, distance, seconds)
	for i in roundi(seconds / DT) + 20:
		var on_floor := height <= 0.0 and i > 0
		var step := motor.step(input, on_floor, DT) * DT
		if moved.z + step.z > wall_at:
			step.z = wall_at - moved.z
		moved += Vector3(step.x, 0, step.z)
		height = maxf(height + step.y, 0.0)
		if landed[0]:
			break
	assert_true(landed[0], "caiu")
	return moved


func test_the_leap_travels_four_metres():
	var moved := _leap_run(4.0, 0.5)
	assert_almost_eq(moved.z, 4.0, 0.15)


func test_the_leap_is_safe_only_up_high():
	motor.leap(Vector3.BACK, 4.0, 0.5)
	var safe := 0.0
	var height := 0.0
	for i in 30:
		if motor.is_invulnerable():
			safe += DT
		height = maxf(height + motor.step(input, height <= 0.0 and i > 0, DT).y * DT, 0.0)
	assert_almost_eq(safe, PlayerMotor.LEAP_SAFE.y - PlayerMotor.LEAP_SAFE.x, DT * 1.5)
