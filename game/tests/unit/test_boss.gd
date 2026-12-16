extends GutTest
# O chefe num chão de verdade, com o jogador de verdade.

const St := BossBrain.State

var world: Node3D
var player: Player
var boss: Boss


func before_each():
	world = add_child_autofree(Node3D.new())
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(80, 1, 80)
	body.add_child(shape)
	body.position.y = -0.5
	world.add_child(body)
	player = load("res://player/player.tscn").instantiate()
	player.position = Vector3(0, 0, 5)
	world.add_child(player)
	boss = load("res://bosses/types/arm_demon.tscn").instantiate()
	world.add_child(boss)


func after_each():
	Input.action_release("attack_right")


func _until(check: Callable, limit := 12.0) -> bool:
	for i in int(limit * 60.0):
		if check.call():
			return true
		await get_tree().physics_frame
	return check.call()


func test_a_sleeping_boss_does_nothing():
	await wait_physics_frames(120)
	assert_eq(boss.brain.state, St.SLEEP)
	assert_lt(Vector2(boss.global_position.x, boss.global_position.z).length(), 0.05)
	assert_false(boss.can_be_locked())


func test_the_boss_comes_and_hits_the_player_in_reach():
	boss.begin(player)
	assert_true(await _until(func() -> bool: return player.health.current < player.health.maximum))


func test_one_swing_hits_a_boss_once():
	player.global_position = Vector3(0, 0, 1.6)
	player.facing = Vector3.FORWARD
	boss.begin(player)
	var hits := [0]
	player.hit_landed.connect(func(_box, _hit): hits[0] += 1)
	Input.action_press("lock_target")
	await wait_physics_frames(2)
	Input.action_release("lock_target")
	Input.action_press("attack_right")
	await wait_physics_frames(2)
	Input.action_release("attack_right")
	await wait_physics_frames(40)
	assert_eq(hits[0], 1)
	assert_almost_eq(boss.health.current, boss.data.life - 20.0, 0.01)


func test_the_boss_can_be_locked_until_it_dies():
	boss.begin(player)
	assert_true(boss.can_be_locked())
	assert_true(boss.is_in_group("lock_target"))
	watch_signals(boss)
	boss.hurtboxes[0].strike(Hit.new(9999.0, Vector3.FORWARD, true, player))
	assert_false(boss.can_be_locked())
	assert_signal_emit_count(boss, "slain", 1)
	assert_eq(boss.collision_layer, 0)


func test_the_boss_stays_inside_the_arena():
	boss.roam_m = 3.0
	player.global_position = Vector3(0, 0, 20)
	boss.begin(player)
	await wait_physics_frames(400)
	assert_lt(boss.global_position.length(), 3.3)


func test_putting_it_to_sleep_sends_it_home_whole():
	boss.begin(player)
	await wait_physics_frames(120)
	boss.hurtboxes[0].strike(Hit.new(50.0, Vector3.FORWARD, true, player))
	boss.sleep()
	assert_eq(boss.health.current, boss.data.life)
	assert_lt(boss.global_position.length(), 0.1)
	assert_eq(boss.brain.state, St.SLEEP)


func test_it_waits_when_the_player_is_dead():
	boss.begin(player)
	player.hurtbox.strike(Hit.new(9999.0, Vector3.BACK, true, null))
	await wait_physics_frames(200)
	assert_ne(boss.brain.state, St.ACTIVE)
	assert_lt(boss.velocity.length(), 0.1)


func test_a_demon_is_light_enough():
	var triangles := 0
	for part: MeshInstance3D in boss.find_children("*", "MeshInstance3D", true, false):
		triangles += (part.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	assert_between(triangles, 8000, 22000)


func test_the_huge_arm_never_sinks_in_the_ground():
	boss.begin(player)
	var lowest := 9.0
	var hand: MeshInstance3D = boss.find_child("Hand", true, false).get_node("Mesh")
	for i in 900:
		await get_tree().physics_frame
		player.health.refill()
		if boss.brain.state != St.DEAD:
			lowest = minf(lowest, (hand.global_transform * hand.get_aabb().get_center()).y)
	assert_gt(lowest, -0.1)
