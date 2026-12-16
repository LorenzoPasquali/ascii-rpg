extends GutTest
# O que está vestido e nas mãos, a carga e a defesa.

const R := Fighter.Hand.RIGHT
const L := Fighter.Hand.LEFT
const PATH := "user://test_save.json"

var progress: Progress
var equipment: Equipment


func before_each():
	progress = Progress.new()
	equipment = Equipment.new(progress)


func after_each():
	SaveFile.new(PATH).erase()


func _own(ids: Array) -> void:
	for id: StringName in ids:
		progress.gain(id)


func test_starts_with_the_old_clothes():
	for slot: StringName in Equipment.BODY:
		assert_ne(equipment.in_slot(slot), null, slot)
	assert_eq(equipment.in_slot(&"head").id, &"hood")
	assert_almost_eq(equipment.defense(), 7.0, 0.001)
	assert_almost_eq(equipment.weight(), 2.5 + 0.0 + 3.5, 0.001)
	assert_eq(equipment.band(), LoadRules.Band.LIGHT)


func test_wearing_replaces_what_was_there():
	_own([&"mail_chest"])
	watch_signals(equipment)
	assert_true(equipment.wear(&"mail_chest"))
	assert_eq(equipment.in_slot(&"chest").id, &"mail_chest")
	assert_signal_emitted(equipment, "changed")
	assert_almost_eq(equipment.defense(), 7.0 - 3.0 + 8.0, 0.001)
	assert_true(equipment.take_off(&"chest"))
	assert_null(equipment.in_slot(&"chest"))


func test_a_piece_only_goes_in_its_slot():
	_own([&"plate_helm"])
	assert_false(equipment.wear(&"sword"), "espada não se veste")
	assert_false(equipment.wear(&"mail_chest"), "não tem")
	assert_true(equipment.wear(&"plate_helm"))
	assert_eq(equipment.in_slot(&"head").id, &"plate_helm")
	assert_false(equipment.hold(R, 1, &"plate_helm"), "elmo não vai na mão")


func test_the_same_sword_cannot_be_in_two_places():
	_own([&"sword"])
	assert_true(equipment.hold(R, 1, &"sword"))
	assert_true(equipment.hold(L, 1, &"sword"))
	assert_null(equipment.spare(R))
	assert_eq(equipment.spare(L).id, &"sword")
	assert_eq(equipment.active(R).id, &"rusty_sword")


func test_right_hand_is_never_empty():
	assert_false(equipment.hold(R, 0, &""))
	assert_false(equipment.swap(R), "sem reserva, nada muda")
	assert_eq(equipment.active(R).id, &"rusty_sword")
	assert_false(equipment.hold(R, 0, &"claw"), "a garra é só da esquerda")


func test_swap_goes_to_the_spare_and_back():
	_own([&"sword", &"shield"])
	equipment.hold(R, 1, &"sword")
	equipment.hold(L, 1, &"shield")
	assert_true(equipment.swap(R))
	assert_eq(equipment.active(R).id, &"sword")
	assert_eq(progress.in_right, &"sword")
	assert_true(equipment.swap(L))
	assert_eq(equipment.active(L).id, &"shield")
	assert_true(equipment.swap(R))
	assert_eq(equipment.active(R).id, &"rusty_sword")


func test_the_load_counts_both_weapons_of_each_hand():
	_own([&"sword", &"shield", &"plate_chest", &"plate_helm", &"plate_hands", &"plate_legs"])
	equipment.hold(R, 1, &"sword")
	equipment.hold(L, 1, &"shield")
	for id in [&"plate_chest", &"plate_helm", &"plate_hands", &"plate_legs"]:
		equipment.wear(id)
	assert_almost_eq(equipment.weight(), 2.5 + 3.5 + 0.0 + 5.0 + 26.0, 0.001)
	assert_eq(equipment.band(), LoadRules.Band.HEAVY)
	progress.attributes[&"endurance"] = 20
	assert_eq(equipment.band(), LoadRules.Band.MEDIUM)
	progress.attributes[&"endurance"] = 10
	progress.gain(&"mail_chest")
	equipment.hold(L, 0, &"sword")
	assert_eq(equipment.band(), LoadRules.Band.HEAVY)


func test_old_files_keep_their_hands():
	var old := {"gear": ["rusty_sword", "claw", "sword", "shield"], "in_right": "sword", "in_left": "shield"}
	var read := Progress.from_dict(old)
	var again := Equipment.new(read)
	assert_eq(again.active(R).id, &"sword")
	assert_eq(again.active(L).id, &"shield")
	assert_null(again.spare(R))
	assert_eq(again.in_slot(&"legs").id, &"trousers")


func test_strange_files_fall_back_to_safe_hands():
	var read := Progress.from_dict({"hands": {"right": ["claw", 7], "left": "x"}, "active": {"right": 5}, "worn": {"head": "sword", "chest": 3}})
	var again := Equipment.new(read)
	assert_eq(again.active(R).id, &"rusty_sword")
	assert_eq(again.active(L).id, &"claw")
	assert_null(again.in_slot(&"head"), "espada na cabeça não")


func test_it_survives_saving():
	_own([&"sword", &"mail_legs"])
	equipment.hold(R, 1, &"sword")
	equipment.swap(R)
	equipment.wear(&"mail_legs")
	SaveFile.new(PATH).write(progress)
	var again := Equipment.new(SaveFile.new(PATH).read())
	assert_eq(again.active(R).id, &"sword")
	assert_eq(again.spare(R).id, &"rusty_sword")
	assert_eq(again.in_slot(&"legs").id, &"mail_legs")
