extends GutTest
# O afogado: enterrado na lama até chegarem perto.

const DT := 1.0 / 60.0
const St := EnemyBrain.State

var brain: EnemyBrain
var data: EnemyData


func before_each():
	data = load("res://enemies/types/drowned.tres")
	brain = EnemyBrain.new(data, Health.new(data.life), RandomNumberGenerator.new())


func _go(seconds: float, distance: float, sees := true) -> void:
	for i in roundi(seconds / DT):
		brain.step(sees, distance, 0.0, true, DT)


func test_buried_until_close():
	assert_eq(brain.state, St.BURIED)
	_go(3.0, data.rise_m + 1.0)
	assert_eq(brain.state, St.BURIED, "longe, nem se mexe")
	_go(DT, data.rise_m - 0.2, false)
	assert_eq(brain.state, St.RISING, "perto, sobe mesmo sem ver")


func test_rising_gives_a_warning():
	_go(DT, 1.0)
	assert_eq(brain.state, St.RISING)
	_go(EnemyBrain.RISE_S * 0.8, 1.0)
	assert_eq(brain.state, St.RISING)
	assert_false(brain.is_attacking())
	_go(EnemyBrain.RISE_S * 0.3, 1.0)
	assert_ne(brain.state, St.RISING)


func test_buried_cannot_be_hit():
	assert_false(brain.receive(Hit.new(30.0, Vector3.BACK, true, null)))
	assert_eq(brain.state, St.BURIED)


func test_going_home_buries_it_again():
	_go(EnemyBrain.RISE_S + 0.1, 1.0)
	brain.forget()
	assert_eq(brain.state, St.RETURN)
	brain.step(false, INF, 0.0, false, DT)
	assert_eq(brain.state, St.BURIED)


func _scene_with_player() -> Array:
	var world: Node3D = add_child_autofree(Node3D.new())
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(40, 1, 40)
	body.add_child(shape)
	body.position.y = -0.5
	world.add_child(body)
	var player: Player = load("res://player/player.tscn").instantiate()
	world.add_child(player)
	var enemy: Enemy = load("res://enemies/types/drowned.tscn").instantiate()
	enemy.position = Vector3(0, 0, 10)
	world.add_child(enemy)
	return [player, enemy]


func test_buried_cannot_be_locked():
	var made := await _scene_with_player()
	await wait_physics_frames(5)
	assert_false(made[1].can_be_locked())


func test_eyes_show_the_outline_at_12_m():
	var made := await _scene_with_player()
	var player: Player = made[0]
	var enemy: Enemy = made[1]
	await wait_physics_frames(5)
	assert_false(enemy.outlined(), "sem olhos")
	player.abilities.eyes = true
	await wait_physics_frames(5)
	assert_true(enemy.outlined(), "a 10 m, com olhos")
	player.global_position = Vector3(0, 0, -5)
	await wait_physics_frames(5)
	assert_false(enemy.outlined(), "a 15 m, longe demais")
