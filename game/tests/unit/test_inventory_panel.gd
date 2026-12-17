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
	for id in [&"sword", &"shield", &"mail_chest", &"plate_chest"]:
		player.progress.gain(id)


func after_each():
	get_node("/root/Controls").close_panel()
	SaveFile.new(PATH).erase()


func _press(action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	panel._unhandled_input(press)


func _key(code: Key) -> void:
	var press := InputEventKey.new()
	press.physical_keycode = code
	press.pressed = true
	panel._unhandled_input(press)


func _pad(button: JoyButton) -> void:
	var press := InputEventJoypadButton.new()
	press.button_index = button
	press.pressed = true
	panel._unhandled_input(press)


func _text() -> String:
	return panel.text_label.get_parsed_text()


## Desce até a linha do corpo com este nome.
func _go_to_row(key: StringName) -> void:
	while InventoryPanel.PLACES[panel._row].key != key:
		_press("move_back")


func _pick(id: StringName) -> void:
	while panel._cells()[panel._cell] != id:
		_press("move_right")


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


func test_choosing_a_place_then_an_item_wears_it():
	world.open_inventory()
	_go_to_row(&"right_0")
	_press("interact")
	assert_true(panel._in_grid)
	_pick(&"sword")
	_press("interact")
	assert_eq(player.progress.in_right, &"sword")
	assert_eq(player.fighter.weapon(R), GearCatalog.find(&"sword").weapon)
	assert_false(panel._in_grid, "volta ao corpo")
	assert_true(panel.is_open())
	_press("menu")
	assert_false(panel.is_open())


func test_wearing_from_the_grid():
	world.open_inventory()
	_go_to_row(&"chest")
	_press("interact")
	assert_eq(panel._tab, InventoryPanel.Tab.ARMOR)
	_pick(&"mail_chest")
	_press("interact")
	assert_eq(player.equipment.in_slot(&"chest").id, &"mail_chest")
	assert_almost_eq(player.fighter.defense, player.equipment.defense(), 0.001)


func test_tabs_filter_the_grid():
	world.open_inventory()
	_key(KEY_R)
	assert_eq(panel._tab, InventoryPanel.Tab.SHIELDS)
	assert_eq(panel._cells(), [&"shield"] as Array[StringName])
	_key(KEY_R)
	assert_has(panel._cells(), &"mail_chest")
	assert_does_not_have(panel._cells(), &"sword")
	_key(KEY_R)
	assert_has(panel._cells(), &"heal_flask")
	_key(KEY_Q)
	_key(KEY_Q)
	_key(KEY_Q)
	assert_eq(panel._tab, InventoryPanel.Tab.WEAPONS)
	assert_has(panel._cells(), &"sword")


func test_details_compare_with_what_is_worn():
	world.open_inventory()
	_go_to_row(&"chest")
	_press("interact")
	_pick(&"mail_chest")
	assert_string_contains(_text(), "cota de malha")
	assert_string_contains(_text(), "defesa   8 (+5)")
	assert_string_contains(_text(), "peso     5 (+3,5)")


func test_the_load_line_warns_when_over():
	for id in [&"plate_helm", &"plate_hands", &"plate_legs"]:
		player.progress.gain(id)
		player.equipment.wear(id)
	player.equipment.wear(&"plate_chest")
	player.equipment.hold(R, 1, &"sword")
	world.open_inventory()
	assert_eq(player.equipment.band(), LoadRules.Band.HEAVY)
	player.progress.gain(&"mail_head")
	_key(KEY_R)
	_key(KEY_R)
	assert_string_contains(_text(), "carga")
	player.abilities.second_hand = true
	player.equipment.hold(L, 1, &"shield")
	assert_string_contains(_text(), "carga 37/40 pesada")
	# Com o que existe hoje não se passa do limite; a palavra já está pronta.
	assert_eq(LoadRules.BAND_NAMES[LoadRules.Band.OVER], "pesada demais")


func test_works_with_mouse_keys_and_pad():
	world.open_inventory()
	_go_to_row(&"right_0")
	_pad(JOY_BUTTON_A)
	_pick(&"sword")
	_pad(JOY_BUTTON_A)
	assert_eq(player.progress.in_right, &"sword")
	panel._on_meta_clicked("b%d" % panel._row)
	panel._on_meta_clicked("g%d" % panel._cells().find(&"rusty_sword"))
	assert_eq(player.progress.in_right, &"rusty_sword")
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(panel._tab, InventoryPanel.Tab.SHIELDS)
	_pad(JOY_BUTTON_B)
	_pad(JOY_BUTTON_B)
	assert_false(panel.is_open())


func test_without_the_arm_the_left_cannot_be_chosen():
	world.open_inventory()
	_go_to_row(&"left_0")
	_press("interact")
	assert_string_contains(_text(), "só tem a mão direita")
	assert_null(player.worn(L))


func test_every_line_has_the_same_width():
	player.abilities.second_hand = true
	world.open_inventory()
	for step in ["", "move_back", "interact", "move_right", "menu", "move_back", "move_back", "interact", "move_right", "interact"]:
		if step != "":
			_press(step)
		var widths := {}
		for line in _text().split("\n"):
			widths[line.length()] = line
		assert_eq(widths.size(), 1, str(widths))
		var font := panel.text_label.get_theme_font("normal_font")
		for ch in _text():
			assert_true(ch == "\n" or font.has_char(ch.unicode_at(0)), ch)


func test_it_fits_small_screens():
	world.open_inventory()
	var font := panel.text_label.get_theme_font("normal_font")
	var size := panel.text_label.get_theme_font_size("normal_font_size")
	var wide := font.get_string_size(_text().split("\n")[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	assert_lt(wide + 16.0, 1366.0)
	assert_lt(wide, panel.size.x)


func test_closing_keeps_the_choice():
	world.open_inventory()
	_go_to_row(&"chest")
	_press("interact")
	_pick(&"plate_chest")
	_press("interact")
	_press("menu")
	assert_false(panel.is_open())
	assert_eq(player.progress.worn[&"chest"], &"plate_chest")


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


func test_choosing_a_power():
	player.progress.altars = [&"boss_0", &"boss_1"] as Array[StringName]
	world.open_inventory()
	_go_to_row(&"power")
	assert_string_contains(_text(), "agarrão")
	_press("interact")
	assert_eq(panel._cells(), [&"grab", &"leap"] as Array[StringName])
	_pick(&"leap")
	assert_string_contains(_text(), "fôlego 45")
	_press("interact")
	assert_eq(player.progress.chosen_power(), &"leap")


func test_without_parts_there_is_no_power():
	world.open_inventory()
	_go_to_row(&"power")
	_press("interact")
	assert_eq(panel._cells().size(), 0)


func test_choosing_a_spell():
	player.progress.altars = [&"boss_catacombs"] as Array[StringName]
	world.open_inventory()
	_go_to_row(&"spell")
	_press("interact")
	assert_eq(panel._cells(), [&"shout", &"lament", &"hush"] as Array[StringName])
	_pick(&"lament")
	assert_string_contains(_text(), "magia · fôlego 35")
	_press("interact")
	assert_eq(player.progress.chosen_spell(), &"lament")
