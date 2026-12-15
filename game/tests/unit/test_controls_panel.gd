extends GutTest

var panel: ControlsPanel
var profile: ControlProfile


func before_each():
	profile = ControlProfile.dark_souls_default()
	panel = add_child_autofree(load("res://controls/controls_panel.tscn").instantiate())
	panel.open(profile)


func test_every_line_has_the_same_width_across_all_rows():
	for i in ControlProfile.ACTIONS.size() + 3:
		var widths := {}
		for line in panel.text_label.get_parsed_text().split("\n"):
			widths[line.length()] = line
		assert_eq(widths.size(), 1, "row %d: %s" % [i, str(widths)])
		var down := InputEventKey.new()
		down.physical_keycode = KEY_DOWN
		down.pressed = true
		panel._input(down)


func test_the_font_has_every_character():
	var font := panel.text_label.get_theme_font("normal_font")
	for i in ControlProfile.ACTIONS.size() + 3:
		for ch in panel.text_label.get_parsed_text():
			assert_true(ch == "\n" or font.has_char(ch.unicode_at(0)), "missing glyph: %s" % ch)
		var down := InputEventKey.new()
		down.physical_keycode = KEY_DOWN
		down.pressed = true
		panel._input(down)


func test_remapping_captures_gamepad_button_and_swaps():
	watch_signals(panel)
	# Linha 0 é attack_right (RB). Ativa remapeamento com A.
	var press_a := InputEventJoypadButton.new()
	press_a.button_index = JOY_BUTTON_A
	press_a.pressed = true
	panel._input(press_a)
	assert_true(panel.is_capturing())

	# Aperta X no controle -> attack_right vira X e use_slot_1 troca para RB.
	var press_x := InputEventJoypadButton.new()
	press_x.button_index = JOY_BUTTON_X
	press_x.pressed = true
	panel._input(press_x)
	assert_false(panel.is_capturing())
	assert_eq(profile.label_for(&"attack_right"), "X")
	assert_eq(profile.label_for(&"use_slot_1"), "RB")
	assert_signal_emit_count(panel, "changed", 1)


func test_escape_cancels_capture_without_closing():
	panel.text_label.meta_clicked.emit("bind:0")
	assert_true(panel.is_capturing())
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	panel._input(esc)
	assert_false(panel.is_capturing())
	assert_true(panel.is_open())


func test_reset_restores_dark_souls_defaults():
	profile.set_binding(&"attack_right", GamepadBinding.button(JOY_BUTTON_Y))
	profile.step_sensitivity(3)
	panel.text_label.meta_clicked.emit("reset")
	assert_eq(profile.label_for(&"attack_right"), "RB")
	assert_almost_eq(profile.camera_sensitivity, 1.0, 0.001)
