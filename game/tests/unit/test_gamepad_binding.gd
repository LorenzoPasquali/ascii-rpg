extends GutTest


func test_xbox_labels_match_8bitdo_layout():
	assert_eq(GamepadBinding.button(JOY_BUTTON_RIGHT_SHOULDER).label(), "RB")
	assert_eq(GamepadBinding.button(JOY_BUTTON_LEFT_SHOULDER).label(), "LB")
	assert_eq(GamepadBinding.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0).label(), "RT")
	assert_eq(GamepadBinding.axis(JOY_AXIS_TRIGGER_LEFT, 1.0).label(), "LT")
	assert_eq(GamepadBinding.button(JOY_BUTTON_RIGHT_STICK).label(), "R3")
	assert_eq(GamepadBinding.button(JOY_BUTTON_LEFT_STICK).label(), "L3")
	assert_eq(GamepadBinding.button(JOY_BUTTON_A).label(), "A")
	assert_eq(GamepadBinding.button(JOY_BUTTON_B).label(), "B")
	assert_eq(GamepadBinding.button(JOY_BUTTON_X).label(), "X")
	assert_eq(GamepadBinding.button(JOY_BUTTON_Y).label(), "Y")
	assert_eq(GamepadBinding.axis(JOY_AXIS_LEFT_Y, -1.0).label(), "LS ↑")
	assert_eq(GamepadBinding.axis(JOY_AXIS_RIGHT_X, 1.0).label(), "RS →")


func test_from_event_captures_button_and_strong_axis_only():
	var btn := InputEventJoypadButton.new()
	btn.button_index = JOY_BUTTON_RIGHT_SHOULDER
	btn.pressed = true
	var captured := GamepadBinding.from_event(btn)
	assert_not_null(captured)
	assert_eq(captured.label(), "RB")

	btn.pressed = false
	assert_null(GamepadBinding.from_event(btn))

	var weak_axis := InputEventJoypadMotion.new()
	weak_axis.axis = JOY_AXIS_TRIGGER_RIGHT
	weak_axis.axis_value = 0.2
	assert_null(GamepadBinding.from_event(weak_axis))

	var strong_axis := InputEventJoypadMotion.new()
	strong_axis.axis = JOY_AXIS_TRIGGER_RIGHT
	strong_axis.axis_value = 0.9
	var captured_axis := GamepadBinding.from_event(strong_axis)
	assert_not_null(captured_axis)
	assert_eq(captured_axis.label(), "RT")
	assert_true(captured_axis.is_trigger())


func test_round_trip_dict_and_matching():
	var rt := GamepadBinding.axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	var restored := GamepadBinding.from_dict(rt.to_dict())
	assert_true(rt.matches(restored))
	assert_false(rt.matches(GamepadBinding.axis(JOY_AXIS_TRIGGER_LEFT, 1.0)))

	var rb := GamepadBinding.button(JOY_BUTTON_RIGHT_SHOULDER)
	assert_true(rb.matches(GamepadBinding.from_dict(rb.to_dict())))
	assert_false(rb.matches(rt))
