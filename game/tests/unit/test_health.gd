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
