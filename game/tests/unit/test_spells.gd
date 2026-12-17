extends GutTest
# A voz: as magias em números, o botão e o atributo.

const VOICE := [&"boss_catacombs"]


func _altars(ids: Array) -> Array[StringName]:
	var made: Array[StringName] = []
	made.assign(ids)
	return made


func test_spells_come_with_the_voice_only():
	assert_eq(PowerCatalog.spells(_altars([&"boss_0", &"boss_1"])).size(), 0)
	assert_eq(PowerCatalog.spells(_altars(VOICE)), _altars([&"shout", &"lament", &"hush"]))
	assert_eq(PowerCatalog.unlocked(_altars(VOICE)).size(), 0, "magia não é poder de parte")


func test_every_spell_is_complete():
	for id in PowerCatalog.SPELLS:
		var spell := PowerCatalog.find(id)
		assert_eq(spell.id, id)
		assert_true(spell.spell)
		assert_eq(spell.scales_with, &"voice")
		assert_true(AttackPoses.POWER_POSES.has(spell.pose), id)


func test_damage_grows_with_the_voice():
	var lament := PowerCatalog.find(&"lament")
	var now := LevelRules.starting()
	assert_almost_eq(lament.damage_for(now), 45.0, 0.001)
	now[&"strength"] = 30
	assert_almost_eq(lament.damage_for(now), 45.0, 0.001)
	now[&"voice"] = 20
	assert_almost_eq(lament.damage_for(now), 67.5, 0.001)


func test_the_chosen_spell_follows_the_altar():
	var progress := Progress.new()
	assert_eq(progress.chosen_spell(), &"")
	assert_false(progress.choose_spell(&"lament"))
	progress.altars = _altars(VOICE)
	assert_eq(progress.chosen_spell(), &"shout")
	assert_true(progress.choose_spell(&"lament"))
	var again := Progress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	assert_eq(again.chosen_spell(), &"lament")


func test_old_files_get_the_voice_at_10_and_keep_the_level():
	var read := Progress.from_dict({"attributes": {"vigor": 12, "endurance": 10, "strength": 11, "dexterity": 10}})
	assert_eq(read.attributes[&"voice"], 10)
	assert_eq(LevelRules.level(read.attributes), 4)


func test_keys():
	var key := InputMap.action_get_events(&"use_spell").filter(func(e: InputEvent) -> bool: return e is InputEventKey)[0] as InputEventKey
	assert_eq(key.physical_keycode, KEY_R)
	assert_eq(ControlProfile.dark_souls_default().label_for(&"use_spell"), "LT + RT")
	var rain := InputMap.action_get_events(&"lab_rain")[0] as InputEventKey
	assert_eq(rain.physical_keycode, KEY_B)


func test_the_level_screen_hides_the_voice_until_it_returns():
	var player: Player = load("res://player/player.tscn").instantiate()
	add_child_autofree(player)
	var panel: LevelPanel = load("res://ui/level_panel.tscn").instantiate()
	add_child_autofree(panel)
	panel.open(player)
	assert_false(panel.text_label.get_parsed_text().contains("Voz"))
	panel.close()
	player.progress.altars = _altars(VOICE)
	panel.open(player)
	assert_string_contains(panel.text_label.get_parsed_text(), "Voz")
