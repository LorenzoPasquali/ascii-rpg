extends GutTest
# Áreas escuras: sem luar, luz em volta do personagem e névoa além da vista.

const PATH := "user://test_save.json"

var world: World


func before_each():
	SaveFile.new(PATH).erase()
	world = load("res://world/world.tscn").instantiate()
	world.save_path = PATH
	world.areas = {&"test_a": "res://tests/areas/test_a.tscn", &"test_dark": "res://tests/areas/test_dark.tscn"}
	world.first_area = &"test_dark"
	add_child_autofree(world)
	await wait_physics_frames(3)


func after_each():
	SaveFile.new(PATH).erase()


func _view() -> Vector4:
	return world.view_now


func test_dark_area_turns_off_the_moon_and_lights_the_player():
	assert_false(world.moon.visible)
	assert_true(world.player.lantern.visible)
	assert_eq(world.world_environment.environment.ambient_light_energy, 0.0)
	await wait_seconds(0.1)
	assert_almost_eq(_view().w, 8.0, 0.01)


func test_leaving_restores_the_sky():
	world.go_to(&"test_a", &"back")
	await wait_seconds(Fade.FADE_S * 2.0 + Fade.DARK_S + 0.2)
	assert_true(world.moon.visible)
	assert_false(world.player.lantern.visible)
	await wait_seconds(0.1)
	assert_eq(_view().w, 0.0, "sem névoa")


func test_view_reaches_eight_then_twenty_with_eyes():
	assert_eq(world.view_m(), 8.0)
	world.player.abilities.eyes = true
	assert_eq(world.view_m(), World.EYES_VIEW_M)
	await wait_seconds(0.1)
	assert_almost_eq(_view().w, 20.0, 0.01)
	assert_almost_eq(world.player.lantern.omni_range, 20.0 + 2.0, 0.01)


func test_the_eyes_come_from_the_swamp_altar():
	var saved := Progress.new()
	saved.altars = [&"boss_swamp"] as Array[StringName]
	world.player.progress = saved
	world._give_back()
	assert_true(world.player.abilities.eyes)


func test_dying_in_the_mist_restores_the_view():
	world.player.blind(4.0)
	assert_eq(world.view_m(), World.BLIND_VIEW_M)
	world.player.hurtbox.strike(Hit.new(9999.0, Vector3.BACK, true, null))
	await wait_seconds(Fighter.DEATH_S + Fade.FADE_S * 2.0 + Fade.DARK_S + 0.3)
	assert_eq(world.player.blind_s, 0.0)
	assert_eq(world.view_m(), 8.0)


func test_the_ears_come_from_the_ruins_altar():
	var saved := Progress.new()
	saved.altars = [&"boss_optional_3"] as Array[StringName]
	world.player.progress = saved
	world._give_back()
	assert_true(world.player.abilities.ears)
	assert_false(world.player.abilities.eyes)
