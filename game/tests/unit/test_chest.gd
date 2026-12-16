extends GutTest

const PATH := "user://test_save.json"

var progress: Progress


func before_each():
	progress = Progress.new()


func after_each():
	SaveFile.new(PATH).erase()


func _chest(money: int, gear: StringName) -> Chest:
	var chest: Chest = load("res://world/kit/chest.tscn").instantiate()
	chest.id = &"test_chest"
	chest.money = money
	chest.gear = gear
	add_child_autofree(chest)
	chest.begin(progress)
	return chest


func test_the_chest_pays_once():
	var chest := _chest(150, &"sword")
	watch_signals(chest)
	assert_true(chest.can_interact())
	chest.interact(null)
	chest.interact(null)
	assert_eq(progress.money, 150)
	assert_has(progress.gear, &"sword")
	assert_signal_emit_count(chest, "looted", 1)
	assert_eq(chest.prize(), "espada + %s 150" % MoneyLabel.SYMBOL)


func test_an_opened_chest_stays_open_and_empty():
	_chest(150, &"").interact(null)
	var again := _chest(150, &"")
	assert_false(again.can_interact())
	again.interact(null)
	assert_eq(progress.money, 150)
	assert_almost_eq(again.lid.rotation_degrees.x, Chest.OPEN_DEG, 0.1)
	assert_false(again.glow.visible)


func test_area_names_the_broken_chest():
	var area: GameArea = autofree(load("res://tests/areas/test_a.tscn").instantiate())
	var chest: Chest = load("res://world/kit/chest.tscn").instantiate()
	area.add_child(chest)
	var found := "\n".join(area.problems([&"test_a", &"test_b"]))
	assert_string_contains(found, "Chest está sem id")
	assert_string_contains(found, "Chest está vazio")
	chest.gear = &"gone"
	assert_string_contains("\n".join(area.problems([&"test_a", &"test_b"])), "não existe (gone)")


func test_the_prize_is_saved_at_once_and_shown():
	var world: World = load("res://world/world.tscn").instantiate()
	world.save_path = PATH
	world.first_area = &"main_1"
	add_child_autofree(world)
	await wait_physics_frames(3)
	var chest: Chest = world.area.find_child("ChestSword", true, false)
	chest.interact(world.player)
	var saved := SaveFile.new(PATH).read()
	assert_has(saved.gear, &"sword")
	assert_true(saved.is_opened(&"main_1_sword"))
	assert_string_contains(world.gain.text, "espada")
	assert_true(world.gain.visible)
