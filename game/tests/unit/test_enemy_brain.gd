extends GutTest

const DT := 1.0 / 60.0
const St := EnemyBrain.State

var health: Health
var brain: EnemyBrain
var swings := 0


func before_each():
	_make("lost_1")


func _make(type: String) -> void:
	var data: EnemyData = load("res://enemies/types/%s.tres" % type)
	health = Health.new(data.life)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	brain = EnemyBrain.new(data, health, rng)
	swings = 0
	brain.swung.connect(func() -> void: swings += 1)


func _go(seconds: float, sees := true, distance := 2.0, may_attack := false, from_home := 0.0) -> void:
	for i in roundi(seconds / DT):
		brain.step(sees, distance, from_home, may_attack, DT)


## Passa o tempo até entrar no estado; devolve quanto levou.
func _until(state: EnemyBrain.State, distance := 1.0, may_attack := true, limit := 6.0) -> float:
	var time := 0.0
	while brain.state != state and time < limit:
		brain.step(true, distance, 0.0, may_attack, DT)
		time += DT
	assert_eq(brain.state, state)
	return time


func _hit(damage: float, heavy := false) -> Hit:
	return Hit.new(damage, Vector3.FORWARD, heavy, null)


func test_patrols_until_it_sees():
	_go(2.0, false)
	assert_eq(brain.state, St.PATROL)
	assert_almost_eq(brain.speed(), 1.2, 0.001)
	_go(DT, true)
	assert_eq(brain.state, St.ALERT)


func test_the_alert_lasts_before_the_chase():
	_go(0.3, true, 8.0)
	assert_eq(brain.state, St.ALERT)
	assert_eq(brain.speed(), 0.0)
	_go(0.1, true, 8.0)
	assert_eq(brain.state, St.CHASE)
	assert_almost_eq(brain.speed(), 2.6, 0.001)


func test_attacks_only_in_range_and_on_its_turn():
	_go(4.0, true, 8.0, true)
	assert_eq(brain.state, St.CHASE)
	_go(4.0, true, 1.0, false)
	assert_eq(brain.state, St.CIRCLE)
	assert_eq(swings, 0)
	_go(DT * 2, true, 1.0, true)
	assert_eq(brain.state, St.WINDUP)


func test_waits_between_attacks():
	for i in 5:
		_until(St.RECOVER)
		_until(St.CIRCLE, 1.0, false)
		assert_between(_until(St.WINDUP), 0.75, 1.85)


func test_turns_only_until_the_last_fifth_of_the_windup():
	_until(St.WINDUP)
	assert_true(brain.can_turn())
	while brain.state == St.WINDUP and brain.progress < 0.82:
		_go(DT)
	assert_eq(brain.state, St.WINDUP)
	assert_false(brain.can_turn())


func test_a_chained_attack_swings_twice():
	_make("lost_2")
	_until(St.WINDUP)
	var guard := 0
	while brain.attack.next == null and guard < 40:
		guard += 1
		_until(St.RECOVER)
		_until(St.CIRCLE, 1.0, false)
		_until(St.WINDUP)
	swings = 0
	_until(St.RECOVER)
	assert_eq(swings, 2)


func test_a_light_hit_staggers_lost_1_but_not_lost_3():
	_until(St.WINDUP)
	assert_true(brain.receive(_hit(5.0)))
	assert_eq(brain.state, St.STAGGER)
	_make("lost_3")
	_until(St.WINDUP)
	brain.receive(_hit(5.0))
	assert_eq(brain.state, St.WINDUP)
	assert_eq(health.current, 125.0)


func test_a_heavy_hit_staggers_lost_3():
	_make("lost_3")
	_until(St.WINDUP)
	brain.receive(_hit(5.0, true))
	assert_eq(brain.state, St.STAGGER)


func test_stagger_has_a_pause():
	_until(St.CIRCLE, 1.0, false)
	brain.receive(_hit(1.0))
	_go(0.45)
	assert_ne(brain.state, St.STAGGER)
	brain.receive(_hit(1.0))
	assert_ne(brain.state, St.STAGGER)
	_go(0.5)
	brain.receive(_hit(1.0))
	assert_eq(brain.state, St.STAGGER)


func test_a_hit_in_the_back_wakes_it():
	brain.receive(_hit(5.0))
	_go(0.5, false, 5.0)
	assert_eq(brain.state, St.CHASE)


func test_forgets_after_four_seconds():
	_go(1.0, true, 8.0)
	_go(3.8, false, 8.0)
	assert_eq(brain.state, St.CHASE)
	_go(0.4, false, 8.0, false, 5.0)
	assert_eq(brain.state, St.RETURN)


func test_too_far_from_home_returns_and_heals():
	brain.receive(_hit(20.0))
	_go(1.0, true, 8.0)
	_go(DT * 2, true, 8.0, false, 16.5)
	assert_eq(brain.state, St.RETURN)
	assert_eq(health.current, 60.0)
	_go(1.0, true, 8.0, false, 5.0)
	assert_eq(brain.state, St.RETURN)
	_go(DT * 2, false, 8.0, false, 0.3)
	assert_eq(brain.state, St.PATROL)


func test_it_ignores_hits_while_returning():
	_go(1.0, true, 8.0)
	brain.forget()
	assert_false(brain.receive(_hit(20.0)))
	assert_eq(health.current, 60.0)


func test_dies_once_from_any_state():
	watch_signals(brain)
	_until(St.ACTIVE)
	brain.receive(_hit(500.0))
	assert_eq(brain.state, St.DEAD)
	assert_eq(brain.swing_progress, -1.0)
	assert_false(brain.receive(_hit(500.0)))
	_go(5.0)
	assert_eq(brain.state, St.DEAD)
	assert_signal_emit_count(brain, "died", 1)


func test_the_light_one_backs_off_after_the_blow():
	_make("lost_2")
	brain.direction = Vector3.BACK
	_until(St.RECOVER)
	_go(DT)
	var moved := 0.0
	while brain.state == St.RECOVER:
		var push: Variant = brain.forced_velocity(DT)
		moved += (push as Vector3).z * DT
		_go(DT)
	assert_almost_eq(moved, -2.0, 0.15)


func test_a_parried_enemy_reels_and_takes_a_riposte():
	_until(St.WINDUP)
	brain.parried()
	assert_eq(brain.state, St.PARRIED)
	_go(EnemyBrain.PARRIED_S * 0.5)
	assert_eq(brain.state, St.PARRIED)
	var before := health.current
	brain.receive(_hit(10.0))
	assert_almost_eq(before - health.current, 10.0 * EnemyBrain.RIPOSTE, 0.001)
	assert_ne(brain.state, St.PARRIED, "o contragolpe acaba com a guarda aberta")
	brain.receive(_hit(10.0))
	assert_almost_eq(before - health.current, 40.0, 0.001)


func test_a_parry_ends_by_itself():
	_until(St.WINDUP)
	brain.parried()
	_go(EnemyBrain.PARRIED_S + 0.05)
	assert_ne(brain.state, St.PARRIED)


func test_grabbed_and_slammed():
	_until(St.CHASE, 2.0, false)
	brain.grabbed()
	assert_eq(brain.state, St.GRABBED)
	assert_false(brain.receive(_hit(10.0)), "pendurado, não apanha de outro")
	_go(3.0)
	assert_eq(brain.state, St.GRABBED, "fica até soltarem")
	var before := health.current
	brain.slammed(20.0)
	assert_almost_eq(before - health.current, 20.0, 0.001)
	assert_eq(brain.state, St.DOWN)
	_go(EnemyBrain.DOWN_S * 0.5)
	assert_eq(brain.state, St.DOWN)
	assert_eq(swings, 0)
	_go(EnemyBrain.DOWN_S * 0.6)
	assert_ne(brain.state, St.DOWN)


func test_released_without_slam_only_reels():
	_until(St.CHASE, 2.0, false)
	brain.grabbed()
	var before := health.current
	brain.released()
	assert_eq(brain.state, St.STAGGER)
	assert_eq(health.current, before)
