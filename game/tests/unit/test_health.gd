extends GutTest

var health: Health


func before_each():
	health = Health.new(100.0)
	watch_signals(health)


func test_damage_never_goes_below_zero():
	health.take(30.0)
	assert_eq(health.current, 70.0)
	health.take(999.0)
	assert_eq(health.current, 0.0)


func test_dies_only_once():
	health.take(999.0)
	health.take(999.0)
	assert_signal_emit_count(health, "died", 1)


func test_the_dead_take_no_damage():
	health.take(999.0)
	health.take(10.0)
	assert_signal_emit_count(health, "changed", 1)


func test_refill_revives():
	health.take(999.0)
	health.refill()
	assert_false(health.is_dead())
	assert_eq(health.ratio(), 1.0)


func test_heal_stops_at_the_maximum():
	var health := Health.new(100.0)
	health.take(30.0)
	health.heal(10.0)
	assert_eq(health.current, 80.0)
	health.heal(45.0)
	assert_eq(health.current, 100.0)


func test_the_dead_do_not_heal():
	var health := Health.new(100.0)
	health.take(100.0)
	health.heal(45.0)
	assert_true(health.is_dead())


func test_restoring_never_kills_nor_exceeds():
	var health := Health.new(100.0)
	for pair in [[40.0, 40.0], [0.0, 1.0], [500.0, 100.0]]:
		health.restore(pair[0])
		assert_eq(health.current, pair[1])


func test_a_new_maximum_keeps_the_ratio():
	var body := Health.new(100.0)
	body.take(50.0)
	body.set_maximum(120.0)
	assert_eq([body.current, body.maximum], [60.0, 120.0])
