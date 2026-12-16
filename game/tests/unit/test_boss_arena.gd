extends GutTest
# A luta inteira no jogo de verdade, no prólogo.

const PATH := "user://test_save.json"
const CROSS_S := Fade.FADE_S * 2.0 + Fade.DARK_S + 0.3
const WON := &"slain_boss_0"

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
	add_child_autofree(world)
	await wait_physics_frames(3)


func _saved() -> Progress:
	return SaveFile.new(PATH).read()


func _arena() -> BossArena:
	return world.area.arenas()[0]


func _enter() -> void:
	world.player.place(_arena().global_position + Vector3(0, 0, 8))
	await wait_physics_frames(3)


func _slay() -> void:
	var boss := _arena().boss
	while not boss.health.is_dead():
		boss.brain.state = BossBrain.State.WALK
		boss.hurtboxes[0].strike(Hit.new(9999.0, Vector3.FORWARD, true, world.player))


func _die() -> void:
	world.player.hurtbox.strike(Hit.new(9999.0, Vector3.BACK, true, null))


func test_the_boss_waits_behind_an_open_door():
	await _open()
	await wait_physics_frames(30)
	assert_true(_arena().door.is_open)
	assert_false(world.boss_bar.visible)
	assert_eq(_arena().boss.brain.state, BossBrain.State.SLEEP)
	assert_false(_arena().piece.visible)


func test_entering_closes_the_door_and_shows_the_bar():
	await _open()
	await _enter()
	assert_false(_arena().door.is_open)
	assert_true(world.boss_bar.visible)
	assert_eq(world.boss_bar.title.text, "DEMÔNIO")
	assert_eq(world.boss_bar.bar.text.length(), 40)
	assert_true(_arena().boss.brain.is_fighting())
	await wait_seconds(World.FIGHT_ZOOM_S + 0.2)
	assert_almost_eq(world.camera.zoom, World.FIGHT_ZOOM, 0.01)


func test_the_closed_door_holds_him_inside():
	await _open()
	await _enter()
	var door := _arena().door.global_position
	await wait_seconds(0.5)
	var ray := PhysicsRayQueryParameters3D.create(door + Vector3(0, 1, -2), door + Vector3(0, 1, 2), 1)
	assert_false(world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty())


func test_dying_opens_the_door_and_heals_the_boss():
	await _open()
	await _enter()
	_arena().boss.hurtboxes[0].strike(Hit.new(100.0, Vector3.FORWARD, true, world.player))
	_die()
	await wait_seconds(Fighter.DEATH_S + CROSS_S)
	assert_true(_arena().door.is_open)
	assert_eq(_arena().boss.health.current, _arena().boss.data.life)
	assert_eq(_arena().boss.brain.state, BossBrain.State.SLEEP)
	assert_false(world.boss_bar.visible)
	assert_eq(world.camera.zoom, 1.0)
	await _enter()
	assert_true(_arena().fighting, "pode tentar de novo")


func test_winning_is_saved_before_the_piece_is_taken():
	await _open()
	await _enter()
	_slay()
	assert_true(_saved().is_opened(WON))
	assert_eq(_saved().money, 300)
	assert_true(_arena().door.is_open)
	assert_false(_arena().piece.visible)
	await wait_seconds(BossBrain.DEAD_S + 0.3)
	assert_true(_arena().piece.visible)
	assert_false(_saved().has_had_piece(&"boss_0"))


func test_a_slain_boss_never_returns_and_the_piece_waits():
	var saved := Progress.new()
	saved.open(WON)
	await _open(saved)
	assert_null(_arena().boss)
	assert_true(_arena().piece.visible)
	await _enter()
	assert_false(world.boss_bar.visible)
	assert_true(_arena().door.is_open)
	_die()
	await wait_seconds(Fighter.DEATH_S + CROSS_S)
	assert_null(_arena().boss)


func test_old_files_that_have_the_piece_count_as_won():
	var saved := Progress.new()
	saved.take_piece(&"boss_0")
	await _open(saved)
	assert_null(_arena().boss)
	assert_false(_arena().piece.visible)


func test_dying_together_counts_as_a_win():
	await _open()
	await _enter()
	_die()
	_slay()
	await wait_seconds(Fighter.DEATH_S + CROSS_S)
	assert_true(_saved().is_opened(WON))
	assert_eq(world.player.fighter.state, Fighter.State.FREE)
	assert_true(_arena().door.is_open)
	await wait_seconds(BossBrain.DEAD_S)
	assert_true(_arena().piece.visible)


func test_erasing_everything_in_the_middle_of_the_fight():
	await _open()
	await _enter()
	world._erase_progress()
	await wait_seconds(CROSS_S)
	assert_false(world.boss_bar.visible)
	assert_eq(world.camera.zoom, 1.0)
	assert_eq(_arena().boss.brain.state, BossBrain.State.SLEEP)


func test_area_names_the_arena_without_boss_or_piece():
	var area := GameArea.new()
	autofree(area)
	var arena: BossArena = load("res://bosses/boss_arena.tscn").instantiate()
	area.add_child(arena)
	var text := "\n".join(area.problems())
	assert_string_contains(text, "BossArena está sem chefe.")
	assert_string_contains(text, "BossArena não diz qual pedaço o chefe deixa.")
	assert_string_contains(text, "BossArena não diz de qual demônio é.")
	assert_string_contains(text, "Da arena")
