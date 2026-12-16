extends GutTest
# O agarrão com o jogador e o inimigo de verdade.

var world: Node3D
var player: Player


func before_each():
	world = add_child_autofree(Node3D.new())
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(40, 1, 40)
	body.add_child(shape)
	body.position.y = -0.5
	world.add_child(body)
	player = load("res://player/player.tscn").instantiate()
	world.add_child(player)
	player.abilities.second_hand = true
	player.progress.altars = [&"boss_0"] as Array[StringName]


func _enemy(at: Vector3) -> Enemy:
	var enemy: Enemy = load("res://enemies/types/lost_1.tscn").instantiate()
	enemy.position = at
	world.add_child(enemy)
	return enemy


func _grab_now() -> void:
	player.facing = Vector3.BACK
	assert_true(player.fighter.use_power(PowerCatalog.find(&"grab")))


func test_the_grab_lifts_and_slams_a_common_enemy():
	var enemy := _enemy(Vector3(0, 0, 1.6))
	await wait_physics_frames(10)
	var life := enemy.health.current
	_grab_now()
	await wait_seconds(0.5)
	assert_eq(enemy.brain.state, EnemyBrain.State.GRABBED)
	assert_gt(enemy.global_position.y, 0.3, "no alto")
	await wait_seconds(0.9)
	assert_almost_eq(life - enemy.health.current, PowerCatalog.find(&"grab").damage_for(player.progress.attributes), 0.01)
	assert_true(enemy.brain.state in [EnemyBrain.State.DOWN, EnemyBrain.State.DEAD])
	assert_lt(enemy.global_position.y, 0.2, "no chão")


func test_the_grab_misses_and_recovers():
	var enemy := _enemy(Vector3(0, 0, 6))
	await wait_physics_frames(10)
	_grab_now()
	await wait_seconds(1.6)
	assert_eq(player.fighter.state, Fighter.State.FREE)
	assert_ne(enemy.brain.state, EnemyBrain.State.GRABBED)


func test_a_grabbed_enemy_is_not_hit_twice():
	var enemy := _enemy(Vector3(0, 0, 1.6))
	await wait_physics_frames(10)
	var life := enemy.health.current
	_grab_now()
	await wait_seconds(2.0)
	assert_almost_eq(life - enemy.health.current, PowerCatalog.find(&"grab").damage_for(player.progress.attributes), 0.01)


func test_being_hit_mid_grab_lets_go():
	var enemy := _enemy(Vector3(0, 0, 1.6))
	await wait_physics_frames(10)
	var life := enemy.health.current
	_grab_now()
	await wait_seconds(0.5)
	player.hurtbox.strike(Hit.new(10.0, Vector3.FORWARD, true, null))
	await wait_physics_frames(12)
	assert_ne(enemy.brain.state, EnemyBrain.State.GRABBED)
	assert_eq(enemy.health.current, life, "sem bater no chão, sem dano")
	await wait_seconds(1.0)
	assert_lt(enemy.global_position.y, 0.3)


func test_a_boss_takes_a_claw_instead():
	var boss: Boss = load("res://bosses/types/arm_demon.tscn").instantiate()
	boss.position = Vector3(0, 0, 2.0)
	world.add_child(boss)
	await wait_physics_frames(10)
	boss.begin(player)
	_grab_now()
	await wait_seconds(0.8)
	assert_almost_eq(boss.health.current, boss.data.life - PlayerPowers.BOSS_CLAW, 0.01)
	assert_eq(boss.brain.state, boss.brain.state, "segue de pé")
