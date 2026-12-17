extends GutTest

var progress: Progress


func before_each():
	progress = Progress.new()


func test_everything_survives_the_round_trip():
	progress.earn(120)
	progress.drop(&"lab", Vector3(1.5, 0.25, -3))
	progress.earn(40)
	progress.rest_id = &"lab_rest"
	progress.life = 37.5
	progress.counts = {&"heal_flask": 1, &"stamina_potion": 0}
	progress.second_hand = true
	progress.jump = true
	progress.attributes[&"strength"] = 17
	var back := Progress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	assert_eq(back.to_dict(), progress.to_dict())
	assert_eq(back.money, 40)
	assert_eq(back.dropped_money, 120)
	assert_eq(back.dropped_at, Vector3(1.5, 0.25, -3))
	assert_eq(back.counts[&"heal_flask"], 1)


func test_drop_moves_all_the_money_to_the_ground():
	progress.earn(50)
	progress.drop(&"lab", Vector3.ONE)
	assert_eq(progress.money, 0)
	assert_eq(progress.dropped_money, 50)


func test_a_second_death_replaces_the_dropped_money():
	progress.earn(50)
	progress.drop(&"lab", Vector3.ONE)
	progress.earn(7)
	progress.drop(&"lab", Vector3.ZERO)
	assert_eq(progress.dropped_money, 7)


func test_dying_with_empty_pockets_still_erases_the_old_drop():
	progress.earn(50)
	progress.drop(&"lab", Vector3.ONE)
	progress.drop(&"lab", Vector3.ZERO)
	assert_eq(progress.dropped_money, 0)


func test_recover_gives_it_back_once():
	progress.earn(50)
	progress.drop(&"lab", Vector3.ONE)
	assert_eq(progress.recover(), 50)
	assert_eq(progress.recover(), 0)
	assert_eq(progress.money, 50)


func test_negative_or_missing_numbers_become_safe_values():
	var odd := Progress.from_dict({"money": -5, "life": "x", "counts": [1], "dropped_at": ["a"], "dropped_money": 9, "rest_id": 3})
	assert_eq(odd.money, 0)
	assert_eq(odd.life, Progress.FULL_LIFE)
	assert_eq(odd.counts, {})
	assert_eq(odd.rest_id, &"")
	# Sem lugar válido não há como recuperar: não inventa um.
	assert_eq(odd.dropped_money, 0)


func test_spend_never_goes_below_zero():
	progress.earn(50)
	assert_false(progress.spend(51))
	assert_false(progress.spend(-5))
	assert_true(progress.spend(50))
	assert_eq(progress.money, 0)


func test_old_files_start_at_10():
	assert_eq(Progress.from_dict({"money": 5}).attributes, LevelRules.starting())


func test_strange_attributes_are_limited():
	var odd := Progress.from_dict({"attributes": {"vigor": -3, "endurance": 1000, "strength": "x", "luck": 40}})
	assert_eq(odd.attributes, {&"vigor": 10, &"endurance": 50, &"strength": 10, &"dexterity": 10, &"voice": 10})
	assert_eq(Progress.from_dict({"attributes": [1]}).attributes, LevelRules.starting())


func test_old_files_keep_money_and_start_without_area():
	var made := Progress.from_dict({"money": 340.0, "second_hand": true, "rest_id": "lab_rest"})
	assert_eq(made.money, 340)
	assert_eq([made.area, made.place, made.rest_area], [&"", &"", &""])
	assert_eq([made.opened, made.pieces, made.altars], [[], [], []])


func test_the_world_survives_the_file():
	var made := Progress.new()
	made.area = &"main_1"
	made.place = &"start"
	made.rest_area = &"hub"
	made.open(&"gate_a")
	made.take_piece(&"boss_0")
	made.take_piece(&"boss_1")
	made.offer(&"boss_0")
	var read := Progress.from_dict(JSON.parse_string(JSON.stringify(made.to_dict())))
	assert_eq([read.area, read.place, read.rest_area], [&"main_1", &"start", &"hub"])
	assert_true(read.is_opened(&"gate_a"))
	assert_eq(read.pieces, [&"boss_1"] as Array[StringName])
	assert_eq(read.altars, [&"boss_0"] as Array[StringName])


func test_opening_twice_counts_once():
	var made := Progress.new()
	made.open(&"gate_a")
	made.open(&"gate_a")
	assert_eq(made.opened.size(), 1)


func test_offering_moves_the_piece_to_the_altar():
	var made := Progress.new()
	made.take_piece(&"boss_0")
	assert_true(made.offer(&"boss_0"))
	assert_eq([made.pieces.size(), made.altars], [0, [&"boss_0"]])
	assert_true(made.has_had_piece(&"boss_0"))
	made.take_piece(&"boss_0")
	assert_eq(made.pieces.size(), 0, "entregue, não se pega de novo")


func test_offering_without_the_piece_changes_nothing():
	var made := Progress.new()
	watch_signals(made)
	assert_false(made.offer(&"boss_0"))
	assert_eq(made.altars.size(), 0)
	assert_signal_not_emitted(made, "changed")


func test_strange_lists_become_empty():
	var made := Progress.from_dict({"opened": 4, "pieces": "boss_0", "altars": [1, null, "boss_0", "boss_0"]})
	assert_eq([made.opened, made.pieces, made.altars], [[], [], [&"boss_0"]])
