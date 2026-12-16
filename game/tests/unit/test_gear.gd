extends GutTest
# O que ele tem e o que está em cada mão.

const L := Fighter.Hand.LEFT
const R := Fighter.Hand.RIGHT

var progress: Progress


func before_each():
	progress = Progress.new()


func _hands() -> Array:
	return [progress.in_left, progress.in_right]


func test_every_gear_is_complete():
	for id in GearCatalog.IDS:
		var gear := GearCatalog.find(id)
		assert_eq(gear.id, id)
		assert_ne(gear.title, "")
		if gear.slot == &"hand":
			assert_not_null(gear.weapon)
		else:
			assert_gt(gear.defense, 0.0, id)
			assert_true(gear.slot in Equipment.BODY, id)
		assert_lte(gear.text.split("\n").size(), InventoryPanel.TEXT_LINES)
		for line in gear.text.split("\n"):
			assert_lte(line.length(), InventoryPanel.INNER - 3, line)
	assert_null(GearCatalog.find(&"nothing"))


func test_a_new_game_has_the_rusty_sword_and_the_claw():
	assert_eq(_hands(), [&"claw", &"rusty_sword"])
	assert_eq(progress.gear.size(), 6)


func test_old_files_get_the_starting_gear():
	var old := progress.to_dict()
	for key in ["gear", "in_right", "in_left"]:
		old.erase(key)
	progress = Progress.from_dict(old)
	assert_eq(_hands(), [&"claw", &"rusty_sword"])


func test_gear_survives_the_round_trip():
	progress.gain(&"sword")
	progress.gain(&"shield")
	progress.equip(R, &"sword")
	progress.equip(L, &"shield")
	progress = Progress.from_dict(JSON.parse_string(JSON.stringify(progress.to_dict())))
	assert_eq(_hands(), [&"shield", &"sword"])
	assert_eq(progress.gear.size(), 8)


func test_broken_gear_in_the_file_is_dropped():
	progress = Progress.from_dict({"gear": ["gone", 3, "sword"], "in_right": "gone", "in_left": "sword"})
	assert_does_not_have(progress.gear, &"gone")
	assert_eq(_hands(), [&"sword", &"rusty_sword"])
	progress = Progress.from_dict({"gear": "x", "in_right": "claw", "in_left": "rusty_sword"})
	assert_eq(_hands(), [&"claw", &"rusty_sword"])


func test_the_same_sword_changes_hands():
	progress.gain(&"shield")
	progress.equip(L, &"shield")
	assert_true(progress.equip(L, &"rusty_sword"))
	assert_eq(_hands(), [&"rusty_sword", &"shield"])
	assert_true(progress.equip(R, &"rusty_sword"))
	assert_eq(_hands(), [&"shield", &"rusty_sword"])


func test_the_right_hand_never_ends_up_empty():
	assert_false(progress.equip(L, &"rusty_sword"), "é a única arma da direita")
	assert_eq(_hands(), [&"claw", &"rusty_sword"])
	progress.gain(&"sword")
	assert_true(progress.equip(L, &"rusty_sword"))
	assert_eq(_hands(), [&"rusty_sword", &"sword"])


func test_the_claw_only_fits_the_left():
	assert_false(progress.equip(R, &"claw"))


func test_only_what_is_owned_can_be_worn():
	assert_false(progress.equip(R, &"sword"))
	assert_eq(progress.in_right, &"rusty_sword")


func test_gaining_twice_counts_once():
	assert_true(progress.gain(&"sword"))
	assert_false(progress.gain(&"sword"))
	assert_false(progress.gain(&"gone"))
	assert_eq(progress.gear.count(&"sword"), 1)
