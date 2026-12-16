extends GutTest


func after_each():
	ControlProfile.dark_souls_default().apply_to_input_map()


func test_dark_souls_defaults_for_8bitdo_xbox():
	var p := ControlProfile.dark_souls_default()
	assert_eq(p.label_for(&"attack_right"), "RB")
	assert_eq(p.label_for(&"attack_right_heavy"), "RT")
	assert_eq(p.label_for(&"attack_left"), "LB")
	assert_eq(p.label_for(&"attack_left_heavy"), "LT")
	assert_eq(p.label_for(&"lock_target"), "R3")
	assert_eq(p.label_for(&"sprint"), "L3")
	assert_eq(p.label_for(&"jump"), "A")
	assert_eq(p.label_for(&"dodge"), "B")
	assert_eq(p.label_for(&"interact"), "Y")
	assert_eq(p.label_for(&"use_slot_1"), "X")
	assert_eq(p.label_for(&"use_slot_2"), "D-Pad ↓")
	assert_eq(p.label_for(&"move_forward"), "LS ↑")
	assert_eq(p.label_for(&"camera_right"), "RS →")


func test_rebinding_swaps_conflicting_action():
	var p := ControlProfile.dark_souls_default()
	var swapped := p.set_binding(&"jump", GamepadBinding.button(JOY_BUTTON_Y))
	assert_eq(swapped, &"interact")
	assert_eq(p.label_for(&"jump"), "Y")
	assert_eq(p.label_for(&"interact"), "A")


func test_apply_to_input_map_keeps_keyboard_and_mouse_intact():
	var p := ControlProfile.dark_souls_default()
	p.apply_to_input_map()

	# Teclado e mouse continuam respondendo normalmente.
	var key_q := InputEventKey.new()
	key_q.physical_keycode = KEY_Q
	key_q.pressed = true
	assert_true(InputMap.event_is_action(key_q, &"lock_target"))

	var mouse_r := InputEventMouseButton.new()
	mouse_r.button_index = MOUSE_BUTTON_RIGHT
	mouse_r.pressed = true
	assert_true(InputMap.event_is_action(mouse_r, &"attack_right"))

	# E o controle (8BitDo / Xbox) dispara as mesmas ações + pesados + câmera.
	var r3 := InputEventJoypadButton.new()
	r3.button_index = JOY_BUTTON_RIGHT_STICK
	r3.pressed = true
	assert_true(InputMap.event_is_action(r3, &"lock_target"))

	var rb := InputEventJoypadButton.new()
	rb.button_index = JOY_BUTTON_RIGHT_SHOULDER
	rb.pressed = true
	assert_true(InputMap.event_is_action(rb, &"attack_right"))

	var rt := InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 0.9
	assert_true(InputMap.event_is_action(rt, &"attack_right_heavy"))

	var lt := InputEventJoypadMotion.new()
	lt.axis = JOY_AXIS_TRIGGER_LEFT
	lt.axis_value = 0.9
	assert_true(InputMap.event_is_action(lt, &"attack_left_heavy"))


func test_sensitivity_is_clamped_and_serialized():
	var p := ControlProfile.dark_souls_default()
	p.step_sensitivity(50)
	assert_almost_eq(p.camera_sensitivity, ControlProfile.SENSITIVITY_MAX, 0.001)
	p.step_sensitivity(-50)
	assert_almost_eq(p.camera_sensitivity, ControlProfile.SENSITIVITY_MIN, 0.001)
	p.toggle_invert_y()
	var restored := ControlProfile.from_dict(p.to_dict())
	assert_almost_eq(restored.camera_sensitivity, ControlProfile.SENSITIVITY_MIN, 0.001)
	assert_true(restored.invert_camera_y)


func test_the_pad_uses_up_and_left_to_swap():
	var p := ControlProfile.dark_souls_default()
	assert_eq(p.label_for(&"swap_right"), "D-Pad ↑")
	assert_eq(p.label_for(&"swap_left"), "D-Pad ←")
	assert_true(InputMap.has_action(&"swap_right"))
	assert_true(InputMap.has_action(&"swap_left"))
