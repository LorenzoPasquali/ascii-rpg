extends GutTest
# O inimigo num chão de verdade, com física e com o jogador de verdade.

const St := EnemyBrain.State

var world: Node3D
var player: Player


func before_each():
	world = add_child_autofree(Node3D.new())
	_solid(Vector3(0, -0.5, 0), Vector3(80, 1, 80))


func after_each():
	for action in ["dodge", "attack_left"]:
		Input.action_release(action)


func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	world.add_child(body)


func _player(at: Vector3) -> void:
	player = load("res://player/player.tscn").instantiate()
	player.position = at
	world.add_child(player)


func _enemy(type: String, at: Vector3, turns: AttackTurns = null) -> Enemy:
	var enemy: Enemy = load("res://enemies/types/%s.tscn" % type).instantiate()
	enemy.position = at
	if turns != null:
		enemy.turns = turns
		enemy.owns_turns = false
	world.add_child(enemy)
	return enemy


## Espera até `check` valer, no máximo `limit` segundos.
func _until(check: Callable, limit := 8.0) -> bool:
	for i in int(limit * 60.0):
		if check.call():
			return true
		await get_tree().physics_frame
	return check.call()


func test_patrols_between_points():
	var enemy := _enemy("lost_1", Vector3.ZERO)
	enemy.patrol_points = PackedVector3Array([Vector3(2, 0, 0), Vector3.ZERO])
	assert_true(await _until(func() -> bool: return enemy.global_position.x > 1.5, 5.0), "foi")
	assert_true(await _until(func() -> bool: return enemy.global_position.x < 0.5, 8.0), "voltou")


func test_walks_around_a_rock_to_reach_the_player():
	_player(Vector3(0, 0, 8))
	var enemy := _enemy("lost_2", Vector3.ZERO)
	_solid(Vector3(0, 0.4, 4), Vector3(1.6, 0.8, 1.6))
	assert_true(await _until(func() -> bool: return enemy.global_position.distance_to(player.global_position) < 2.0))


func test_follows_him_around_a_long_wall():
	_player(Vector3(0, 0, 5))
	var enemy := _enemy("lost_2", Vector3.ZERO)
	# Vê por cima da mureta, mas tem de dar a volta: em linha reta não chega.
	_solid(Vector3(0, 0.35, 2.5), Vector3(12, 0.7, 0.6))
	AreaPaths.build(world)
	assert_true(await _until(func() -> bool: return enemy.global_position.distance_to(player.global_position) < 2.2, 12.0))


func test_a_wall_hides_the_player():
	_player(Vector3(0, 0, 5))
	var enemy := _enemy("lost_1", Vector3.ZERO)
	_solid(Vector3(0, 1.5, 2.5), Vector3(8, 3, 0.4))
	await wait_physics_frames(60)
	assert_eq(enemy.brain.state, St.PATROL)


func test_gives_up_when_stuck():
	_player(Vector3(0, 0, 6))
	var enemy := _enemy("lost_1", Vector3.ZERO)
	# Vê por cima, mas não passa.
	_solid(Vector3(0, 0.35, 3), Vector3(30, 0.7, 0.4))
	assert_true(await _until(func() -> bool: return enemy.brain.state == St.CHASE, 2.0))
	assert_true(await _until(func() -> bool: return enemy.brain.state == St.RETURN, 25.0))


func test_two_enemies_do_not_overlap():
	_player(Vector3(0, 0, 7))
	player.health.maximum = 100000.0
	player.health.refill()
	var turns := AttackTurns.new()
	var a := _enemy("lost_1", Vector3(-0.5, 0, 0), turns)
	var b := _enemy("lost_1", Vector3(0.5, 0, 0), turns)
	var nearest := INF
	for i in 360:
		await get_tree().physics_frame
		nearest = minf(nearest, a.global_position.distance_to(b.global_position))
	assert_gt(nearest, 0.6)


func test_its_blow_hurts_the_player_once():
	_player(Vector3(0, 0, 1.3))
	var enemy := _enemy("lost_1", Vector3.ZERO)
	var hits := [0]
	player.hurtbox.struck.connect(func(_hit: Hit) -> void: hits[0] += 1)
	assert_true(await _until(func() -> bool: return enemy.brain.state == St.RECOVER))
	assert_eq(hits[0], 1)
	assert_almost_eq(player.health.current, 100.0 - LoadRules.absorbed(enemy.brain.attack.damage, player.fighter.defense), 0.01)


func test_a_dodge_goes_through_it():
	_player(Vector3(0, 0, 1.3))
	var enemy := _enemy("lost_1", Vector3.ZERO)
	assert_true(await _until(func() -> bool: return enemy.brain.state == St.WINDUP and enemy.brain.progress > 0.85))
	Input.action_press("dodge")
	await wait_physics_frames(3)
	Input.action_release("dodge")
	assert_true(await _until(func() -> bool: return enemy.brain.state == St.RECOVER))
	assert_eq(player.health.current, 100.0)


func test_dying_cancels_its_blow_and_frees_the_turn():
	_player(Vector3(0, 0, 1.3))
	var enemy := _enemy("lost_1", Vector3.ZERO)
	assert_true(await _until(func() -> bool: return enemy.brain.state == St.WINDUP and enemy.brain.progress > 0.9))
	player.lock.toggle(player.global_position, Vector3.FORWARD, [enemy] as Array[Node3D])
	enemy.hurtbox.strike(Hit.new(500.0, Vector3.FORWARD, false, null))
	await wait_physics_frames(40)
	assert_eq(player.health.current, 100.0)
	assert_null(player.lock.target, "a trava solta")
	assert_true(enemy.turns.ask(self))


func test_it_leaves_a_dead_player_alone():
	_player(Vector3(0, 0, 1.3))
	var enemy := _enemy("lost_1", Vector3.ZERO)
	assert_true(await _until(func() -> bool: return enemy.brain.is_hunting()))
	player.hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))
	await wait_physics_frames(60)
	assert_true(enemy.brain.state in [St.RETURN, St.PATROL])


func test_enemies_do_not_hit_each_other():
	_player(Vector3(0, 0, 1.6))
	var turns := AttackTurns.new()
	var a := _enemy("lost_1", Vector3.ZERO, turns)
	var b := _enemy("lost_3", Vector3(0.9, 0, 0.8), turns)
	for i in 400:
		turns.tick(1.0 / 60.0)
		await get_tree().physics_frame
	assert_eq(a.health.current, 60.0)
	assert_eq(b.health.current, 130.0)


func test_only_one_of_three_attacks_at_a_time():
	_player(Vector3(0, 0, 3))
	player.health.maximum = 100000.0
	player.health.refill()
	var turns := AttackTurns.new()
	var three := [_enemy("lost_1", Vector3(-1.5, 0, 0), turns), _enemy("lost_2", Vector3(0, 0, 0), turns), _enemy("lost_3", Vector3(1.5, 0, 0), turns)]
	var most := 0
	var attacked := {}
	# Os tempos são sorteados: espera até todos terem a vez, com folga.
	for i in 3600:
		if i >= 1200 and attacked.size() == three.size():
			break
		turns.tick(1.0 / 60.0)
		await get_tree().physics_frame
		var now := 0
		for enemy: Enemy in three:
			if enemy.brain.is_attacking():
				now += 1
				attacked[enemy] = true
		most = maxi(most, now)
	assert_eq(most, 1)
	assert_eq(attacked.size(), 3, "todos tiveram a vez")


func test_the_shield_stops_it():
	_player(Vector3(0, 0, 1.3))
	player.abilities.second_hand = true
	player.progress.gain(&"shield")
	player.wear(Fighter.Hand.LEFT, &"shield")
	var enemy := _enemy("lost_1", Vector3.ZERO)
	player.lock.toggle(player.global_position, Vector3.FORWARD, [enemy] as Array[Node3D])
	Input.action_press("attack_left")
	assert_true(await _until(func() -> bool: return enemy.brain.state == St.RECOVER))
	assert_eq(player.health.current, 100.0)
	assert_lt(player.stamina.current, 100.0)


func test_enemies_forget_who_is_resting():
	_player(Vector3(0, 0, 3))
	var enemy := _enemy("lost_1", Vector3.ZERO)
	assert_true(await _until(func() -> bool: return enemy.brain.is_hunting()))
	player.fighter.cancel()
	assert_true(player.fighter.rest())
	await wait_physics_frames(60)
	assert_false(enemy.brain.is_hunting())
	assert_true(player.is_resting())
