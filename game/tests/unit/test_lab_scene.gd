extends GutTest
# O laboratório inteiro abre e monta: pega cena ou recurso quebrado.


func test_lab_opens_with_everything_connected():
	var scene: PackedScene = load("res://lab/lab.tscn")
	assert_not_null(scene)
	if scene == null:
		return
	var lab: Node = add_child_autofree(scene.instantiate())
	await wait_physics_frames(5)
	for wire in ["style", "content", "camera", "legend", "stamina_bar", "health_bar", "fade", "lock_ring", "player", "enemies", "rain", "moon", "world_environment", "ascii"]:
		assert_not_null(lab.get(wire), wire)
	assert_false(lab.moon.shadow_enabled, "as letras não usam o mapa de sombra")
	assert_true(lab.player.is_on_floor())
	assert_gt(lab.content.find_children("SolidBodies", "", true, false)[0].get_child_count(), 5)


func test_death_falls_fades_and_returns_to_the_start():
	var lab: Node = add_child_autofree(load("res://lab/lab.tscn").instantiate())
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
	var lab: Node = add_child_autofree(load("res://lab/lab.tscn").instantiate())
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
	var lab: Node = add_child_autofree(load("res://lab/lab.tscn").instantiate())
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
