extends GutTest
# Cada tecla do design (seção 6) dispara a ação certa, e só ela.

const KEYS := {
	"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
	"dodge": KEY_SHIFT, "jump": KEY_SPACE, "use_slot_1": KEY_C, "use_slot_2": KEY_V,
	"lock_target": KEY_Q, "switch_target": KEY_TAB, "interact": KEY_E, "menu": KEY_ESCAPE,
	"lab_second_hand": KEY_H, "lab_jump": KEY_J, "lab_left_hand": KEY_K,
	"lab_enemies": KEY_N, "lab_erase_progress": KEY_P, "lab_money": KEY_M,
	"open_lab": KEY_F4, "restart_game": KEY_F8,
}


func test_each_key_triggers_only_its_action():
	for action in KEYS:
		assert_true(InputMap.has_action(action), action)
		if not InputMap.has_action(action):
			continue
		var event := InputEventKey.new()
		event.physical_keycode = KEYS[action]
		event.pressed = true
		assert_true(InputMap.event_is_action(event, action), action)
		for other in InputMap.get_actions():
			if other != action and not other.begins_with("ui_"):
				assert_false(InputMap.event_is_action(event, other), "%s em %s" % [action, other])


func test_walking_works_with_shift_held():
	var event := InputEventKey.new()
	event.physical_keycode = KEY_W
	event.shift_pressed = true
	event.pressed = true
	assert_true(InputMap.has_action("move_forward") and InputMap.event_is_action(event, "move_forward"))


func test_mouse_buttons_attack():
	for pair in [["attack_left", MOUSE_BUTTON_LEFT], ["attack_right", MOUSE_BUTTON_RIGHT]]:
		var event := InputEventMouseButton.new()
		event.button_index = pair[1]
		event.pressed = true
		assert_true(InputMap.has_action(pair[0]) and InputMap.event_is_action(event, pair[0]), pair[0])
