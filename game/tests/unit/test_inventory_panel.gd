extends GutTest

const PATH := "user://test_save.json"
const L := Fighter.Hand.LEFT
const R := Fighter.Hand.RIGHT

var world: World
var player: Player
var panel: InventoryPanel


func before_each():
	SaveFile.new(PATH).erase()
	world = load("res://world/world.tscn").instantiate()
	world.save_path = PATH
	world.areas = {&"test_a": "res://tests/areas/test_a.tscn", &"test_b": "res://tests/areas/test_b.tscn"}
	world.first_area = &"test_a"
	add_child_autofree(world)
	await wait_physics_frames(3)
	player = world.player
	panel = world.inventory
	player.progress.gain(&"sword")
	player.progress.gain(&"shield")


func after_each():
	get_node("/root/Controls").close_panel()
	SaveFile.new(PATH).erase()


func _press(action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	panel._unhandled_input(press)


func _pad(button: JoyButton) -> void:
	var press := InputEventJoypadButton.new()
	press.button_index = button
	press.pressed = true
	panel._unhandled_input(press)


func _text() -> String:
	return panel.text_label.get_parsed_text()


func test_menu_key_opens_and_closes_it():
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key)
	assert_true(panel.is_open())
	assert_true(player.in_menu)
	get_viewport().push_input(key)
	assert_false(panel.is_open())
	assert_false(player.in_menu)
	assert_false(get_node("/root/Controls").is_open())


func test_choosing_a_hand_then_gear_wears_it():
	world.open_inventory()
	_press("interact")
	_press("move_back")
	_press("interact")
	assert_eq(player.progress.in_right, &"sword")
	assert_eq(player.fighter.weapon(R), GearCatalog.find(&"sword").weapon)
	assert_true(panel.is_open())
	_press("menu")
	assert_false(panel.is_open())


func test_gamepad_and_mouse_do_the_same():
	world.open_inventory()
	_pad(JOY_BUTTON_A)
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_A)
	assert_eq(player.progress.in_right, &"sword")
	panel._on_meta_clicked("0")
	panel._on_meta_clicked("0")
	assert_eq(player.progress.in_right, &"rusty_sword")
	_pad(JOY_BUTTON_B)
	assert_false(panel.is_open())


func test_without_the_arm_the_left_cannot_be_chosen():
	world.open_inventory()
	_press("move_back")
	_press("interact")
	assert_string_contains(_text(), "só tem a mão direita")
	assert_null(player.worn(L))


func test_every_line_has_the_same_width():
	player.abilities.second_hand = true
	world.open_inventory()
	for step in ["", "interact", "move_back", "move_back", "menu", "move_back", "interact", "move_back", "interact"]:
		if step != "":
			_press(step)
		var widths := {}
		for line in _text().split("\n"):
			widths[line.length()] = line
		assert_eq(widths.size(), 1, str(widths))
		var font := panel.text_label.get_theme_font("normal_font")
		for ch in _text():
			assert_true(ch == "\n" or font.has_char(ch.unicode_at(0)), ch)


func test_being_hit_closes_it():
	world.open_inventory()
	player.hurtbox.strike(Hit.new(10.0, Vector3.BACK, true, null))
	assert_false(panel.is_open())
	assert_false(player.in_menu)


func test_dying_with_it_open_still_revives():
	world.open_inventory()
	player.hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))
	assert_false(panel.is_open())
	assert_false(world.open_inventory())
	await wait_seconds(Fighter.DEATH_S + Fade.FADE_S * 2.0 + Fade.DARK_S + 0.2)
	assert_eq(player.fighter.state, Fighter.State.FREE)
	assert_false(player.in_menu)


func test_it_does_not_open_over_other_things():
	player.in_menu = true
	assert_false(world.open_inventory())
	player.in_menu = false
	world.go_to(&"test_b", &"back")
	assert_false(world.open_inventory())


func test_changing_area_closes_it():
	world.open_inventory()
	world.go_to(&"test_b", &"back")
	assert_false(panel.is_open())
	assert_true(player.in_menu)


func test_the_controls_line_opens_the_controls():
	world.open_inventory()
	_press("move_forward")
	_press("interact")
	assert_false(panel.is_open())
	assert_true(get_node("/root/Controls").is_open())
	assert_false(world.open_inventory())


func test_hand_boxes_show_what_is_worn():
	assert_string_contains(world.hands[1].text, GearCatalog.find(&"rusty_sword").glyph)
	player.wear(R, &"sword")
	assert_string_contains(world.hands[1].text, GearCatalog.find(&"sword").glyph)
	player.abilities.second_hand = true
	assert_string_contains(world.hands[0].text, GearCatalog.find(&"claw").glyph)
