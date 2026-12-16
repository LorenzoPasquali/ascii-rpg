extends GutTest

const DT := 1.0 / 60.0

var data: BossData
var health: Health
var brain: BossBrain
var started: Array[StringName] = []
var swings := 0
var changes := 0
var deaths := 0


func _move(id: StringName, kind: BossMove.Kind, from_m: float, to_m: float, front: float) -> BossMove:
	var move := BossMove.new()
	move.id = id
	move.kind = kind
	move.range_min_m = from_m
	move.range_max_m = to_m
	move.front_deg = front
	move.attack = AttackData.new()
	move.attack.windup_s = 0.6
	move.attack.active_s = 0.2
	move.attack.recover_s = 0.8
	return move


func before_each():
	data = BossData.new()
	data.life = 1000.0
	data.phase_2_at = 0.5
	data.head_bonus = 0.3
	data.wait_min_s = 0.4
	data.wait_max_s = 0.6
	data.moves = [
		_move(&"claw", BossMove.Kind.SWING, 0.0, 3.5, 120.0),
		_move(&"bite", BossMove.Kind.SWING, 0.0, 4.0, 50.0),
		_move(&"fire", BossMove.Kind.FIRE, 3.0, 9.0, 80.0),
		_move(&"tail", BossMove.Kind.SPIN, 0.0, 5.5, 360.0),
	]
	data.moves[3].follow = &"fire"
	_wake(7)


func _wake(dice: int) -> void:
	health = Health.new(data.life)
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	brain = BossBrain.new(data, health, rng)
	started = []
	swings = 0
	changes = 0
	deaths = 0
	brain.move_started.connect(func(move): started.append(move.id))
	brain.swung.connect(func(): swings += 1)
	brain.phase_changed.connect(func(): changes += 1)
	brain.died.connect(func(): deaths += 1)
	brain.wake()


func _go(seconds: float, distance := 2.0, angle := 0.0) -> void:
	for i in roundi(seconds / DT):
		brain.step(distance, angle, DT)


func _hit(damage: float) -> Hit:
	return Hit.new(damage, Vector3.FORWARD, false, null)


func test_a_sleeping_boss_does_nothing():
	brain.sleep()
	_go(5.0)
	assert_eq(started.size(), 0)
	assert_false(brain.receive(_hit(50.0), false))
	assert_eq(health.current, 1000.0)


func test_moves_respect_distance_and_side():
	_go(40.0, 8.0)
	assert_gt(started.size(), 0)
	assert_eq(started.filter(func(id): return id != &"fire"), [] as Array[StringName])
	_wake(7)
	_go(40.0, 2.0, 45.0)
	assert_false(&"bite" in started, "a mordida é estreita")
	assert_false(&"fire" in started, "perto demais")
	_wake(7)
	_go(20.0, 12.0)
	assert_eq(started.size(), 0, "longe demais: só anda")
	assert_gt(brain.speed(), 0.0)


func test_never_the_same_move_three_times():
	for dice in 10:
		_wake(dice)
		_go(60.0, 3.2)
		assert_gt(started.size(), 15)
		for i in range(2, started.size()):
			assert_false(started[i] == started[i - 1] and started[i] == started[i - 2])


func test_staying_behind_brings_the_tail():
	for dice in 10:
		_wake(dice)
		_go(BossBrain.BEHIND_S + 0.7, 2.0, 170.0)
		assert_eq(started[0], &"tail")


func test_no_fire_right_after_the_tail_in_the_first_phase():
	for dice in 10:
		_wake(dice)
		_go(60.0, 3.2)
		for i in range(1, started.size()):
			assert_false(started[i] in [&"fire", &"tail"] and started[i - 1] in [&"fire", &"tail"]
					and started[i] != started[i - 1])


func test_in_the_second_phase_the_fire_follows_the_tail():
	brain.receive(_hit(600.0), false)
	_go(60.0, 3.2)
	var at := started.find(&"tail")
	assert_gt(at, -1)
	assert_eq(started[at + 1], &"fire")


func test_half_life_roars_once_and_takes_no_damage_meanwhile():
	_go(1.0)
	brain.receive(_hit(499.0), false)
	assert_eq(changes, 0)
	brain.receive(_hit(20.0), false)
	assert_eq(brain.state, BossBrain.State.ROAR)
	assert_eq(brain.phase, 2)
	assert_false(brain.receive(_hit(50.0), false))
	var left := health.current
	_go(BossBrain.ROAR_S + 0.05)
	assert_ne(brain.state, BossBrain.State.ROAR)
	assert_true(brain.receive(_hit(50.0), false))
	assert_eq(health.current, left - 50.0)
	assert_eq(changes, 1)


func test_one_huge_hit_still_passes_through_the_roar():
	brain.receive(_hit(5000.0), false)
	assert_eq(health.current, 500.0)
	assert_eq(brain.state, BossBrain.State.ROAR)
	_go(BossBrain.ROAR_S + 0.05)
	brain.receive(_hit(5000.0), false)
	assert_eq(brain.state, BossBrain.State.DEAD)
	assert_eq(deaths, 1)
	assert_false(brain.receive(_hit(5.0), false))
	_go(10.0)
	assert_eq(deaths, 1)


func test_without_a_second_phase_there_is_no_roar():
	data.phase_2_at = 0.0
	_wake(1)
	brain.receive(_hit(999.0), false)
	assert_eq(brain.phase, 1)
	brain.receive(_hit(1.0), false)
	assert_eq(deaths, 1)


func test_windups_never_get_too_short():
	data.moves[0].attack.windup_s = 0.5
	brain.receive(_hit(600.0), false)
	var time := 0.0
	var shortest := 9.0
	for i in 3600:
		var before := brain.state
		brain.step(2.0, 0.0, DT)
		if brain.state == BossBrain.State.WINDUP:
			time += DT
		elif before == BossBrain.State.WINDUP:
			shortest = minf(shortest, time)
			time = 0.0
	assert_gte(shortest, BossBrain.MIN_WINDUP_S - DT)
	assert_lt(shortest, 0.5)


func test_the_head_takes_more():
	brain.receive(_hit(100.0), true)
	assert_almost_eq(health.current, 870.0, 0.01)


func test_every_move_leaves_an_opening():
	for i in 1800:
		var before := brain.state
		brain.step(2.0, 0.0, DT)
		if before == BossBrain.State.ACTIVE and brain.state != BossBrain.State.ACTIVE:
			assert_eq(brain.state, BossBrain.State.RECOVER)
	assert_gt(swings, 5)


func test_a_double_blow_swings_twice():
	data.moves[0].attack.next = data.moves[1].attack
	data.moves = [data.moves[0]]
	_wake(1)
	_go(2.6)
	assert_eq(started.size(), 1)
	assert_eq(swings, 2)


func test_it_aims_until_the_blow_is_near():
	while brain.state != BossBrain.State.WINDUP:
		brain.step(2.0, 0.0, DT)
	assert_true(brain.can_turn() or brain.move.kind == BossMove.Kind.SPIN)
	while brain.state == BossBrain.State.WINDUP:
		brain.step(2.0, 0.0, DT)
	assert_false(brain.can_turn())


func test_sleeping_again_heals_and_forgets_the_phase():
	brain.receive(_hit(600.0), false)
	brain.sleep()
	assert_eq(health.current, 1000.0)
	assert_eq(brain.phase, 1)
