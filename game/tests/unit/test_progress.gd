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
	assert_eq(odd.attributes, {&"vigor": 10, &"endurance": 50, &"strength": 10, &"dexterity": 10})
	assert_eq(Progress.from_dict({"attributes": [1]}).attributes, LevelRules.starting())
