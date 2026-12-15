extends GutTest

var stamina: Stamina


func before_each():
	stamina = Stamina.new(100.0, 30.0, 0.8)


func test_action_goes_through_with_any_stamina_left():
	stamina.drain(90.0)
	assert_true(stamina.try_spend(25.0))
	assert_eq(stamina.current, 0.0)
	assert_false(stamina.try_spend(25.0))


func test_recovers_only_after_the_delay():
	stamina.try_spend(50.0)
	stamina.tick(0.7)
	assert_eq(stamina.current, 50.0)
	stamina.tick(0.1)
	stamina.tick(1.0)
	assert_almost_eq(stamina.current, 80.0, 0.01)


func test_spending_restarts_the_delay():
	stamina.try_spend(50.0)
	stamina.tick(0.7)
	stamina.drain(1.0)
	stamina.tick(0.7)
	assert_eq(stamina.current, 49.0)


func test_never_passes_the_maximum():
	stamina.try_spend(5.0)
	stamina.tick(0.8)
	stamina.tick(10.0)
	assert_eq(stamina.current, 100.0)


func test_changed_fires_only_on_change():
	watch_signals(stamina)
	stamina.tick(1.0)
	assert_signal_emit_count(stamina, "changed", 0)
	stamina.try_spend(10.0)
	assert_signal_emit_count(stamina, "changed", 1)


func test_the_boost_doubles_the_recovery_and_ends():
	var boosted := Stamina.new(1000.0, 30.0, 0.0)
	boosted.drain(1000.0)
	boosted.boost(2.0, 1.0)
	for i in 60:
		boosted.tick(1.0 / 60.0)
	assert_almost_eq(boosted.current, 60.0, 1.1)
	for i in 60:
		boosted.tick(1.0 / 60.0)
	assert_almost_eq(boosted.current, 90.0, 1.1)


func test_a_new_maximum_keeps_the_ratio():
	var body := Stamina.new(100.0, 30.0, 0.8)
	body.drain(50.0)
	body.set_maximum(120.0)
	assert_eq([body.current, body.maximum], [60.0, 120.0])
