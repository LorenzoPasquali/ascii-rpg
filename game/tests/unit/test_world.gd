extends GutTest
# O mundo que troca de área, com duas áreas pequenas só de teste.

const PATH := "user://test_save.json"
const CROSS_S := Fade.FADE_S * 2.0 + Fade.DARK_S + 0.2

var world: World


func before_each():
	SaveFile.new(PATH).erase()


func after_each():
	SaveFile.new(PATH).erase()


func _open(progress: Progress = null) -> void:
	if progress != null:
		SaveFile.new(PATH).write(progress)
	world = load("res://world/world.tscn").instantiate()
	world.save_path = PATH
	world.areas = {&"test_a": "res://tests/areas/test_a.tscn", &"test_b": "res://tests/areas/test_b.tscn"}
	world.first_area = &"test_a"
	add_child_autofree(world)
	await wait_physics_frames(3)


func _saved() -> Progress:
	return SaveFile.new(PATH).read()


func _kill() -> void:
	world.player.hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))


func _enemy() -> Enemy:
	return get_tree().get_first_node_in_group("enemy")


func test_going_to_another_area_puts_him_at_the_entrance():
	await _open()
	assert_true(world.go_to(&"test_b", &"back"))
	await wait_seconds(CROSS_S)
	assert_eq(world.area.id, &"test_b")
	assert_lt(world.player.global_position.distance_to(Vector3(5, 0, -5)), 0.2)
	assert_false(world.player.in_menu)
	assert_eq([_saved().area, _saved().place], [&"test_b", &"back"])
	assert_eq(world.stage.get_child_count(), 1)


func test_walking_into_the_exit_changes_once():
	await _open()
	world.player.place(Vector3(10, 0, -10))
	await wait_seconds(CROSS_S)
	assert_eq(world.area.id, &"test_b")
	await wait_seconds(CROSS_S)
	assert_eq(world.area.id, &"test_b")


func test_two_exits_at_once_change_once():
	await _open()
	assert_true(world.go_to(&"test_b", &"back"))
	assert_false(world.go_to(&"test_a", &"back"))
	await wait_seconds(CROSS_S)
	assert_eq(world.area.id, &"test_b")


func test_dying_returns_to_the_rest_in_another_area():
	var saved := Progress.new()
	saved.area = &"test_b"
	saved.place = &"start"
	saved.rest_area = &"test_a"
	saved.rest_id = &"rest_a"
	saved.earn(70)
	await _open(saved)
	_kill()
	assert_eq([_saved().dropped_money, _saved().dropped_area], [70, &"test_b"])
	await wait_seconds(Fighter.DEATH_S + CROSS_S)
	assert_eq(world.area.id, &"test_a")
	assert_lt(world.player.global_position.distance_to(world.area.rest_point(&"rest_a").seat()), 0.2)
	assert_false(world.dropped.visible, "a moeda ficou na outra área")
	world.go_to(&"test_b", &"start")
	await wait_seconds(CROSS_S)
	assert_true(world.dropped.visible)


func test_dying_while_leaving_still_revives():
	await _open()
	world.go_to(&"test_b", &"back")
	_kill()
	await wait_seconds(Fighter.DEATH_S + CROSS_S)
	assert_eq(world.area.id, &"test_a")
	assert_eq(world.player.fighter.state, Fighter.State.FREE)
	assert_false(world.player.in_menu)


func test_unknown_area_goes_to_the_first():
	var saved := Progress.new()
	saved.area = &"gone"
	saved.place = &"nowhere"
	await _open(saved)
	assert_eq(world.area.id, &"test_a")
	assert_lt(world.player.global_position.distance_to(Vector3(1, 0, 8)), 0.2)


func test_old_files_start_over_without_the_arm_but_keep_the_money():
	var saved := Progress.new()
	saved.earn(340)
	saved.second_hand = true
	saved.jump = true
	await _open(saved)
	assert_eq(world.player.progress.money, 340)
	assert_false(world.player.abilities.second_hand)
	assert_false(world.player.abilities.jump)


func test_player_keeps_life_and_belt_between_areas():
	await _open()
	world.player.health.take(30.0)
	world.player.belt.spend(0)
	var left := world.player.belt.count(0)
	world.go_to(&"test_b", &"back")
	await wait_seconds(CROSS_S)
	assert_eq([world.player.health.current, world.player.belt.count(0)], [70.0, left])


func test_the_fallen_stay_down_until_he_rests():
	await _open()
	_enemy().hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))
	for area: StringName in [&"test_b", &"test_a"]:
		world.go_to(area, &"back")
		await wait_seconds(CROSS_S)
	assert_eq(world.area.groups[0].count(), 0)
	world.area.rest_point(&"rest_a").interact(world.player)
	await wait_seconds(world.SEE_KNEEL_S + CROSS_S)
	assert_eq(world.area.groups[0].count(), 1)


func test_reopening_returns_to_the_last_place():
	await _open()
	world.area.rest_point(&"rest_a").interact(world.player)
	await wait_physics_frames(2)
	assert_eq([_saved().rest_area, _saved().place], [&"test_a", &"rest_a"])


func test_restart_needs_two_presses():
	await _open()
	world.player.progress.earn(50)
	var press := InputEventAction.new()
	press.action = "restart_game"
	press.pressed = true
	world._unhandled_input(press)
	await wait_seconds(CROSS_S)
	assert_eq(world.player.progress.money, 50)
	assert_true(world.notice.visible)
	world._unhandled_input(press)
	await wait_seconds(CROSS_S)
	assert_eq(world.player.progress.money, 0)


func test_area_names_the_broken_piece():
	var area: GameArea = autofree(load("res://tests/areas/test_a.tscn").instantiate())
	assert_eq(area.problems([&"test_a", &"test_b"]).size(), 0)
	area.get_node("Back").id = &"start"
	area.get_node("Exit").target_area = &""
	var found := "\n".join(area.problems([&"test_a"]))
	assert_string_contains(found, "Start e Back têm o mesmo id")
	assert_string_contains(found, "Exit não diz para qual área leva")
