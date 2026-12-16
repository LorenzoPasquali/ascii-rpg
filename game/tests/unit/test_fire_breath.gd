extends GutTest
# O fogo do dragão contra um alvo parado e contra o jogador de verdade.

var world: Node3D
var source: Node3D
var fire: FireBreath
var attack: AttackData


func before_each():
	world = add_child_autofree(Node3D.new())
	source = Node3D.new()
	world.add_child(source)
	fire = load("res://bosses/fire_breath.tscn").instantiate()
	source.add_child(fire)
	for move in (load("res://bosses/types/dragon.tres") as BossData).moves:
		if move.id == &"fire":
			attack = move.attack


func _mouth() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 2.0, 2.5))


func _target(at: Vector3) -> Hurtbox:
	var box := Hurtbox.new()
	box.collision_layer = 2
	box.position = at + Vector3.UP * 0.95
	world.add_child(box)
	return box


func _way(progress: float) -> Vector3:
	return Vector3.BACK.rotated(Vector3.UP, DragonAnimator.fire_angle(attack, progress))


## O sopro inteiro; devolve quantas vezes queimou.
func _breathe(fps: float) -> int:
	fire.start(attack, source)
	var burned := 0
	var frames := int(attack.active_s * fps)
	for i in frames:
		burned += fire.burn(_mouth(), _way(0.5), 1.0 / fps).size()
	fire.stop()
	return burned


func test_the_fire_sweeps_from_side_to_side():
	_target(Vector3(0, 0, 6))
	await wait_physics_frames(2)
	fire.start(attack, source)
	var left := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(25)) * 4.0 + Vector3(0, 0, 2.5)
	var right := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(-25)) * 4.0 + Vector3(0, 0, 2.5)
	fire.burn(_mouth(), _way(0.0), 0.01)
	var first := [fire.covers(left), fire.covers(right)]
	fire.burn(_mouth(), _way(1.0), 0.01)
	assert_eq([fire.covers(left), fire.covers(right)], [first[1], first[0]])
	assert_ne(first[0], first[1])


func test_it_burns_at_a_steady_rate():
	_target(Vector3(0, 0, 6))
	await wait_physics_frames(2)
	var slow := _breathe(30.0)
	assert_eq(slow, 9)
	assert_eq(_breathe(144.0), slow)


func test_walls_and_columns_stop_it():
	_target(Vector3(0, 0, 7))
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.5, 4, 0.5)
	wall.add_child(shape)
	wall.position = Vector3(0, 2, 5)
	world.add_child(wall)
	await wait_physics_frames(2)
	assert_eq(_breathe(60.0), 0)
	assert_almost_eq(fire.length_m, 2.25, 0.05)


func test_the_flank_is_safe():
	await wait_physics_frames(2)
	fire.start(attack, source)
	for i in 21:
		fire.burn(_mouth(), _way(i / 20.0), 0.1)
		assert_false(fire.covers(Vector3(3.2, 0, 1.0)))
		assert_false(fire.covers(Vector3(-3.2, 0, 1.0)))
		assert_false(fire.covers(Vector3(0, 0, -3)))


func test_it_does_not_reach_past_its_range():
	fire.start(attack, source)
	fire.burn(_mouth(), _way(0.5), 0.01)
	assert_true(fire.covers(Vector3(0, 0, 8.8)))
	assert_false(fire.covers(Vector3(0, 0, 9.3)))


func _player() -> Player:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(40, 1, 40)
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	var player: Player = load("res://player/player.tscn").instantiate()
	player.position = Vector3(0, 0, 6)
	world.add_child(player)
	return player


func test_the_fire_burns_without_locking_the_player():
	var player := _player()
	await wait_physics_frames(3)
	fire.start(attack, source)
	assert_eq(fire.burn(_mouth(), _way(0.5), 0.01).size(), 1)
	assert_almost_eq(player.health.current, player.health.maximum - LoadRules.absorbed(attack.damage, player.fighter.defense), 0.01)
	assert_eq(player.fighter.state, Fighter.State.FREE)


func test_dodging_through_it_works():
	var player := _player()
	await wait_physics_frames(10)
	Input.action_press("dodge")
	await wait_physics_frames(2)
	Input.action_release("dodge")
	await wait_physics_frames(4)
	fire.start(attack, source)
	fire.burn(_mouth(), (player.global_position - _mouth().origin), 0.01)
	assert_eq(player.health.current, player.health.maximum)


func test_killing_the_dragon_puts_it_out():
	var dragon: Boss = load("res://bosses/types/dragon.tscn").instantiate()
	world.add_child(dragon)
	dragon.brain.wake()
	dragon.fire.start(attack, dragon)
	dragon.brain.phase = 2
	dragon.hurtboxes[0].strike(Hit.new(9999.0, Vector3.FORWARD, true, null))
	assert_false(dragon.fire.burning)
	assert_false(dragon.fire.light.visible)
