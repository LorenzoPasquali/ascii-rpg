extends GutTest
# Os poderes: de onde vêm, qual fica escolhido e o botão.


func test_powers_come_from_the_altars():
	assert_eq(PowerCatalog.unlocked([] as Array[StringName]), [] as Array[StringName])
	assert_eq(PowerCatalog.unlocked([&"boss_0"] as Array[StringName]), [&"grab"] as Array[StringName])
	assert_eq(PowerCatalog.unlocked([&"boss_1", &"boss_0"] as Array[StringName]), [&"grab", &"leap"] as Array[StringName])


func test_every_power_is_complete():
	for id in PowerCatalog.IDS:
		var power := PowerCatalog.find(id)
		assert_eq(power.id, id)
		assert_ne(power.title, "")
		assert_gt(power.stamina_cost, 0.0)
		assert_gt(power.windup_s, 0.0)
		assert_gt(power.recover_s, 0.0)
		assert_true(AttackPoses.POWER_POSES.has(power.pose), id)
	assert_eq(PowerCatalog.find(&"grab").stamina_cost, 40.0)
	assert_eq(PowerCatalog.find(&"leap").stamina_cost, 45.0)


func test_damage_grows_with_strength():
	var grab := PowerCatalog.find(&"grab")
	var start := {&"strength": 10}
	var strong := {&"strength": 20}
	assert_almost_eq(grab.damage_for(start), 60.0, 0.001)
	assert_almost_eq(grab.damage_for(strong), 60.0 * 1.5, 0.001)


func test_the_chosen_power_follows_the_altars():
	var progress := Progress.new()
	assert_eq(progress.chosen_power(), &"")
	progress.altars = [&"boss_0"] as Array[StringName]
	assert_eq(progress.chosen_power(), &"grab", "a primeira que tiver")
	assert_false(progress.choose_power(&"leap"), "ainda sem joelho")
	progress.altars.append(&"boss_1")
	assert_true(progress.choose_power(&"leap"))
	assert_eq(progress.chosen_power(), &"leap")


func test_old_and_strange_files_fall_back():
	var read := Progress.from_dict({"altars": ["boss_0"]})
	assert_eq(read.chosen_power(), &"grab")
	read = Progress.from_dict({"altars": ["boss_0"], "power": "leap"})
	assert_eq(read.chosen_power(), &"grab", "sem joelho, o salto não vale")
	read = Progress.from_dict({"altars": ["boss_0", "boss_1"], "power": "leap"})
	assert_eq(read.chosen_power(), &"leap")
	var again := Progress.from_dict(JSON.parse_string(JSON.stringify(read.to_dict())))
	assert_eq(again.chosen_power(), &"leap")


func test_keyboard_f_and_pad_lb_rb():
	assert_true(InputMap.has_action(&"use_power"))
	var key := InputMap.action_get_events(&"use_power").filter(func(e: InputEvent) -> bool: return e is InputEventKey)[0] as InputEventKey
	assert_eq(key.physical_keycode, KEY_F)
	var profile := ControlProfile.dark_souls_default()
	assert_eq(profile.label_for(&"use_power"), "LB + RB")
	assert_eq(ControlProfile.KEYBOARD_HINTS[&"use_power"], "F")
