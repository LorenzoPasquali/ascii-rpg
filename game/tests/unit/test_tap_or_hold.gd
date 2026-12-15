extends GutTest


func test_short_press_is_a_tap_on_release():
	var key := TapOrHold.new()
	key.update(true, false, 0.016)
	assert_false(key.tapped)
	key.update(false, true, 0.1)
	assert_true(key.tapped)
	key.update(false, false, 0.016)
	assert_false(key.tapped)


func test_long_press_holds_and_is_not_a_tap():
	var key := TapOrHold.new()
	key.update(true, false, 0.016)
	key.update(false, false, 0.2)
	assert_true(key.holding)
	key.update(false, true, 0.016)
	assert_false(key.holding)
	assert_false(key.tapped)


func test_press_and_release_in_the_same_frame_is_a_tap():
	var key := TapOrHold.new()
	key.update(true, true, 0.016)
	assert_true(key.tapped)


func test_reset_forgets_the_press():
	var key := TapOrHold.new()
	key.update(true, false, 0.016)
	key.reset()
	key.update(false, true, 0.016)
	assert_false(key.tapped)
