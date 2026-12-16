extends GutTest
# Itens no chão, o cinto que guarda o que se acha e a poção de força.

const PATH := "user://test_save.json"

var progress: Progress
var belt: Belt


func before_each():
	progress = Progress.new()
	belt = Belt.new(progress, [ItemCatalog.find(&"heal_flask"), ItemCatalog.find(&"stamina_potion")] as Array[ItemData])


func after_each():
	SaveFile.new(PATH).erase()


func _ground(id: StringName, gear := &"", item := &"", count := 1) -> GroundItem:
	var made: GroundItem = load("res://world/kit/ground_item.tscn").instantiate()
	made.id = id
	made.gear = gear
	made.item = item
	made.count = count
	add_child_autofree(made)
	made.begin(progress, belt)
	return made


func test_picking_keeps_it_forever():
	var found := _ground(&"test_coif", &"mail_head")
	watch_signals(found)
	assert_true(found.can_interact())
	assert_eq(found.title(), "coifa de malha")
	found.interact(null)
	assert_has(progress.gear, &"mail_head")
	assert_true(progress.is_opened(&"test_coif"))
	assert_signal_emitted(found, "picked")
	var again := _ground(&"test_coif", &"mail_head")
	assert_false(again.can_interact())
	assert_true(again.is_queued_for_deletion())


func test_found_potions_go_past_the_start_count():
	var found := _ground(&"test_potions", &"", &"stamina_potion", 2)
	found.interact(null)
	assert_eq(belt.count(1), 4)
	assert_eq(ItemCatalog.count_of(progress, &"stamina_potion"), 4)


func test_the_flask_never_goes_past_its_doses():
	_ground(&"test_flask", &"", &"heal_flask", 2).interact(null)
	assert_eq(belt.count(0), 3)


func test_strength_potion_is_kept_until_placed_in_a_slot():
	_ground(&"test_strength", &"", &"strength_potion", 1).interact(null)
	assert_eq(ItemCatalog.count_of(progress, &"strength_potion"), 1)
	assert_true(belt.assign(1, &"strength_potion"))
	assert_eq(belt.item(1).id, &"strength_potion")
	assert_eq(belt.count(1), 1)
	assert_eq(progress.belt, [&"heal_flask", &"strength_potion"] as Array[StringName])


func test_picked_before_saving_stays_picked():
	_ground(&"test_coif", &"mail_head").interact(null)
	SaveFile.new(PATH).write(progress)
	var read := SaveFile.new(PATH).read()
	assert_has(read.gear, &"mail_head")
	assert_true(read.is_opened(&"test_coif"))


func test_the_name_shows_when_close():
	var found := _ground(&"test_coif", &"mail_head")
	var watcher := Node3D.new()
	add_child_autofree(watcher)
	watcher.add_to_group("player")
	watcher.global_position = found.global_position + Vector3(6, 0, 0)
	await wait_seconds(0.1)
	assert_false(found.name_label.visible)
	watcher.global_position = found.global_position + Vector3(2, 0, 0)
	await wait_seconds(0.1)
	assert_true(found.name_label.visible)
	assert_eq(found.name_label.text, "coifa de malha")


func test_a_drop_without_id_is_not_saved():
	var found := _ground(&"", &"", &"stamina_potion", 1)
	found.interact(null)
	assert_eq(progress.opened.size(), 0)


func test_strength_lasts_30_seconds():
	var potion := ItemCatalog.find(&"strength_potion")
	assert_almost_eq(potion.damage_boost, 0.25, 0.001)
	assert_almost_eq(potion.boost_s, 30.0, 0.001)
	var fighter := Fighter.new(Stamina.new(100.0, 30.0, 0.8), Health.new(100.0))
	fighter.set_weapon(Fighter.Hand.RIGHT, load("res://combat/weapons/sword.tres"))
	fighter.attack = fighter.weapon(Fighter.Hand.RIGHT).light[0]
	var plain := fighter.damage()
	fighter.strengthen(potion.damage_boost, potion.boost_s)
	assert_almost_eq(fighter.damage(), plain * 1.25, 0.001)
	fighter.tick_boost(29.0)
	assert_almost_eq(fighter.damage(), plain * 1.25, 0.001)
	fighter.tick_boost(1.5)
	assert_almost_eq(fighter.damage(), plain, 0.001)


func _area() -> GameArea:
	var area: GameArea = load("res://tests/areas/test_b.tscn").instantiate()
	add_child_autofree(area)
	area.begin(progress)
	return area


func test_dropped_potions_vanish_at_rest():
	var area := _area()
	var drop := area.drop(Vector3(1, 0, 1), &"", &"stamina_potion", &"")
	assert_true(drop.can_interact())
	area.reset_enemies()
	await wait_physics_frames(2)
	assert_false(is_instance_valid(drop))


func test_a_gift_falls_once_and_stays_until_taken():
	var area := _area()
	var spot := area.pieces().filter(func(n: Node) -> bool: return n is EnemySpot)[0] as EnemySpot
	spot.gift = &"mail_legs"
	spot.gift_id = &"test_gift"
	var drop := area.drop_from(StringName(str(area.get_path_to(spot))), Vector3.ZERO, RandomNumberGenerator.new())
	assert_eq(drop.gear, &"mail_legs")
	area.reset_enemies()
	await wait_physics_frames(2)
	assert_true(is_instance_valid(drop), "presente fica até pegar")
	drop.interact(null)
	assert_null(area.drop_from(StringName(str(area.get_path_to(spot))), Vector3.ZERO, RandomNumberGenerator.new()))


func test_problems_name_a_loose_item_without_id():
	var area := GameArea.new()
	autofree(area)
	var loose: GroundItem = load("res://world/kit/ground_item.tscn").instantiate()
	loose.item = &"strength_potion"
	area.add_child(loose)
	assert_string_contains("\n".join(area.problems()), "está sem id")
