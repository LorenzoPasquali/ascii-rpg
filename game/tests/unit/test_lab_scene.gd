extends GutTest
# O laboratório inteiro abre e monta: pega cena ou recurso quebrado.
# Nunca com o progresso de quem joga: o arquivo aqui é outro.

const PATH := "user://test_save.json"


func before_each():
	SaveFile.new(PATH).erase()


func after_each():
	for action in ["interact", "use_slot_1", "move_right"]:
		Input.action_release(action)
	SaveFile.new(PATH).erase()


func _open() -> Node:
	var lab: Node = load("res://lab/lab.tscn").instantiate()
	lab.save_path = PATH
	return add_child_autofree(lab)


func _saved() -> Progress:
	return SaveFile.new(PATH).read()


func _kill_player(lab: Node) -> void:
	lab.player.hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))


func _press(lab: Node, action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	lab._unhandled_input(press)


func test_lab_opens_with_everything_connected():
	var scene: PackedScene = load("res://lab/lab.tscn")
	assert_not_null(scene)
	if scene == null:
		return
	var lab := _open()
	await wait_physics_frames(5)
	for wire in ["style", "content", "camera", "legend", "stamina_bar", "health_bar", "fade", "lock_ring", "prompt", "money", "slots", "notice", "level_panel", "dropped", "letters", "player", "area", "enemies", "rain", "moon", "world_environment", "ascii"]:
		assert_not_null(lab.get(wire), wire)
	assert_false(lab.moon.shadow_enabled, "as letras não usam o mapa de sombra")
	assert_true(lab.player.is_on_floor())
	assert_gt(lab.content.find_children("SolidBodies", "", true, false)[0].get_child_count(), 5)


func test_death_falls_fades_and_returns_to_the_start():
	var lab := _open()
	await wait_physics_frames(5)
	var player: Player = lab.player
	var start := player.global_position
	player.global_position += Vector3(1, 0, 1)
	player.stamina.drain(80.0)
	player.hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))
	assert_eq(player.fighter.state, Fighter.State.DEAD)
	await wait_seconds(Fighter.DEATH_S + Fade.FADE_S * 0.5)
	assert_gt(lab.fade.color.a, 0.1)
	await wait_seconds(Fade.FADE_S + 0.2)
	assert_eq(player.fighter.state, Fighter.State.FREE)
	assert_eq(player.health.current, 100.0)
	assert_eq(player.stamina.current, 100.0)
	assert_lt(player.global_position.distance_to(start), 0.1)


func test_the_key_cycles_the_groups():
	var lab := _open()
	await wait_physics_frames(2)
	var counts := [lab.enemies.count()]
	for i in 5:
		var press := InputEventAction.new()
		press.action = "lab_enemies"
		press.pressed = true
		lab._unhandled_input(press)
		await wait_physics_frames(2)
		counts.append(lab.enemies.count())
		for dummy: TrainingDummy in get_tree().get_nodes_in_group("lab_dummies"):
			assert_eq(dummy.can_be_locked(), counts[-1] == 0, "bonecos só sem inimigos")
	assert_eq(counts, [0, 1, 1, 1, 3, 0])
	assert_eq(get_tree().get_nodes_in_group("enemy").size(), 0)


func test_player_death_resets_the_group():
	var lab := _open()
	await wait_physics_frames(2)
	lab._set_enemies(1)
	await wait_physics_frames(2)
	var first: Enemy = get_tree().get_first_node_in_group("enemy")
	first.hurtbox.strike(Hit.new(10.0, Vector3.BACK, false, null))
	lab.player.hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))
	await wait_seconds(Fighter.DEATH_S + Fade.FADE_S + 0.4)
	assert_false(is_instance_valid(first))
	assert_eq(lab.enemies.count(), 1)
	assert_eq((get_tree().get_first_node_in_group("enemy") as Enemy).health.current, 60.0)


func test_killing_pays_and_is_saved():
	var lab := _open()
	lab._set_enemies(1)
	await wait_physics_frames(2)
	(get_tree().get_first_node_in_group("enemy") as Enemy).hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))
	assert_eq(lab.player.progress.money, 30)
	await wait_seconds(0.2)
	assert_eq(_saved().money, 30)


func test_the_money_is_on_the_ground_in_the_file_right_after_death():
	var lab := _open()
	await wait_physics_frames(40)
	lab.player.progress.earn(120)
	var firm: Vector3 = lab.player.safe_position()
	lab.player.global_position += Vector3(0.5, 2.0, 0)
	_kill_player(lab)
	var saved := _saved()
	assert_eq([saved.money, saved.dropped_money], [0, 120])
	assert_lt(saved.dropped_at.distance_to(firm), 0.01)
	assert_eq(saved.life, 100.0)
	assert_true(lab.dropped.visible)


func test_recovering_gives_everything_back_and_removes_the_pile():
	var lab := _open()
	await wait_physics_frames(5)
	lab.player.progress.earn(120)
	_kill_player(lab)
	await wait_seconds(Fighter.DEATH_S + Fade.FADE_S + Fade.DARK_S + 0.3)
	lab.player.place(lab.dropped.global_position)
	await wait_physics_frames(3)
	Input.action_press("interact")
	await wait_physics_frames(4)
	assert_eq(lab.player.progress.money, 120)
	assert_false(lab.dropped.visible)
	assert_eq([_saved().money, _saved().dropped_money], [120, 0])


func test_resting_saves_the_place_and_brings_the_enemies_back():
	var lab := _open()
	lab._set_enemies(1)
	await wait_physics_frames(5)
	var point: RestPoint = get_tree().get_first_node_in_group("rest_point")
	(get_tree().get_first_node_in_group("enemy") as Enemy).hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))
	await wait_seconds(EnemyBrain.DEAD_S + 0.3)
	assert_eq(lab.enemies.count(), 0)
	lab.player.place(point.seat())
	await wait_physics_frames(5)
	Input.action_press("interact")
	await wait_physics_frames(4)
	assert_eq(_saved().rest_id, point.id)
	await wait_seconds(lab.SEE_KNEEL_S + Fade.FADE_S + 0.3)
	assert_eq(lab.enemies.count(), 1)
	_wake(lab)
	await wait_seconds(Fade.DARK_S + Fade.FADE_S)
	_kill_player(lab)
	await wait_seconds(Fighter.DEATH_S + Fade.FADE_S + Fade.DARK_S + 0.2)
	assert_lt(lab.player.global_position.distance_to(point.seat()), 0.2)


func _wake(lab: Node) -> void:
	Input.action_release("interact")
	lab.player.fighter.cancel()


func test_resting_during_a_fade_still_brings_the_enemies_back():
	var lab := _open()
	lab._set_enemies(1)
	await wait_physics_frames(3)
	var first: Enemy = get_tree().get_first_node_in_group("enemy")
	(get_tree().get_first_node_in_group("rest_point") as RestPoint).interact(lab.player)
	lab.fade.cross(func() -> void: pass)
	await wait_seconds(lab.SEE_KNEEL_S + 0.2)
	assert_false(is_instance_valid(first))
	assert_eq(lab.enemies.count(), 1)


func test_reopening_the_lab_restores_everything():
	var wanted := Progress.new()
	wanted.earn(77)
	wanted.drop(&"lab", Vector3(2, 0, 2))
	wanted.earn(12)
	wanted.rest_id = &"lab_rest"
	wanted.area = &"lab"
	wanted.place = &"lab_rest"
	wanted.life = 40.0
	wanted.counts = {&"heal_flask": 1}
	wanted.second_hand = true
	SaveFile.new(PATH).write(wanted)
	var lab := _open()
	await wait_physics_frames(3)
	var player: Player = lab.player
	var point: RestPoint = get_tree().get_first_node_in_group("rest_point")
	assert_eq(player.progress.money, 12)
	assert_eq(player.health.current, 40.0)
	assert_eq(player.belt.count(0), 1)
	assert_false(player.abilities.jump)
	assert_lt(player.global_position.distance_to(point.seat()), 0.2)
	assert_true(point.lit)
	assert_eq(lab.dropped.global_position, Vector3(2, 0, 2))
	assert_true(lab.dropped.visible)
	assert_eq(player.rig.get_part(&"arm_left").scene_file_path, Player.ARM_DEMON.resource_path)


func test_an_unknown_rest_place_returns_to_the_start():
	var wanted := Progress.new()
	wanted.rest_id = &"not_here"
	SaveFile.new(PATH).write(wanted)
	var lab := _open()
	await wait_physics_frames(3)
	assert_lt(lab.player.global_position.distance_to(Vector3(0, 0, 3)), 0.2)


func test_hiding_the_tab_saves():
	var lab := _open()
	await wait_physics_frames(3)
	lab.player.abilities.second_hand = true
	lab.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(_saved().second_hand)


func test_the_erase_key_starts_over():
	var lab := _open()
	await wait_physics_frames(3)
	lab.player.progress.earn(50)
	lab.player.progress.drop(&"lab", Vector3.ZERO)
	lab.player.progress.earn(50)
	lab.player.health.take(30.0)
	_press(lab, "lab_erase_progress")
	await wait_seconds(Fade.FADE_S + 0.3)
	assert_eq(lab.player.progress.money, 0)
	assert_eq(lab.player.health.current, 100.0)
	assert_false(lab.dropped.visible)
	assert_eq(_saved().money, 0)


func test_enemies_do_not_come_back_on_top_of_who_rests():
	var lab := _open()
	await wait_physics_frames(2)
	var point: RestPoint = get_tree().get_first_node_in_group("rest_point")
	for post: Vector3 in lab.ENEMY_POSTS:
		assert_gt(post.distance_to(point.seat()), 5.0)


func test_dying_in_the_lake_leaves_the_money_where_he_can_walk():
	var lab := _open()
	await wait_physics_frames(5)
	lab.player.progress.earn(10)
	lab.player.place(Vector3(6.5, 0.1, 3.5))
	await wait_physics_frames(40)
	_kill_player(lab)
	var at: Vector3 = lab.player.progress.dropped_at
	assert_between(at.y, -0.2, 0.3)
	lab.player.revive(at)
	await wait_physics_frames(5)
	assert_true(lab.player.is_on_floor())
	assert_eq(lab.player.interactor.target, lab.dropped)


## Descansa e espera a tela de nível abrir.
func _rest(lab: Node) -> RestPoint:
	await wait_physics_frames(5)
	var point: RestPoint = get_tree().get_first_node_in_group("rest_point")
	lab.player.place(point.seat())
	await wait_physics_frames(3)
	point.interact(lab.player)
	await wait_seconds(lab.SEE_KNEEL_S + Fade.FADE_S + Fade.DARK_S + Fade.FADE_S + 0.2)
	return point


func test_the_panel_opens_after_resting_and_walking_keys_do_not_stand_up():
	var lab := _open()
	await _rest(lab)
	assert_true(lab.level_panel.is_open())
	Input.action_press("move_right")
	await wait_physics_frames(30)
	assert_true(lab.player.is_resting())


func test_closing_stands_up_without_resting_again():
	var lab := _open()
	await _rest(lab)
	Input.action_press("interact")
	_press_panel(lab, "interact")
	await wait_physics_frames(20)
	assert_false(lab.level_panel.is_open())
	assert_eq(lab.player.fighter.state, Fighter.State.FREE)
	assert_false(lab.player.in_menu)


func test_leveling_is_felt_and_saved():
	var lab := _open()
	lab.player.progress.earn(100)
	await _rest(lab)
	_press_panel(lab, "move_right")
	_press_panel(lab, "interact")
	assert_eq([lab.player.health.current, lab.player.health.maximum], [108.0, 108.0])
	assert_gt(lab.letters.flying(), 0)
	await wait_seconds(0.2)
	assert_eq([_saved().money, _saved().attributes[&"vigor"], _saved().life], [0, 11, 108.0])


func test_erasing_closes_the_panel_and_resets_the_attributes():
	var lab := _open()
	lab.player.progress.earn(100)
	await _rest(lab)
	_press_panel(lab, "move_right")
	_press_panel(lab, "interact")
	_press(lab, "lab_erase_progress")
	assert_false(lab.level_panel.is_open())
	await wait_seconds(Fade.FADE_S + 0.3)
	assert_eq([lab.player.health.current, lab.player.health.maximum], [100.0, 100.0])
	assert_eq(_saved().attributes, LevelRules.starting())
	assert_false(lab.player.in_menu)


func test_erasing_before_the_panel_opens_leaves_him_free():
	var lab := _open()
	await wait_physics_frames(5)
	(get_tree().get_first_node_in_group("rest_point") as RestPoint).interact(lab.player)
	await wait_seconds(0.1)
	_press(lab, "lab_erase_progress")
	await wait_seconds(lab.SEE_KNEEL_S + Fade.FADE_S * 2.0 + Fade.DARK_S + 0.4)
	assert_false(lab.level_panel.is_open())
	assert_false(lab.player.in_menu)


func test_the_money_key_gives_500():
	var lab := _open()
	await wait_physics_frames(2)
	_press(lab, "lab_money")
	assert_eq(lab.player.progress.money, 500)


func _press_panel(lab: Node, action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	lab.level_panel._unhandled_input(press)
