extends GutTest

var player: Player
var point: RestPoint
var rested := 0


func before_each():
	var world: Node3D = add_child_autofree(Node3D.new())
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(20, 1, 20)
	shape.position.y = -0.5
	floor_body.add_child(shape)
	world.add_child(floor_body)
	point = load("res://world/interact/rest_point.tscn").instantiate()
	point.id = &"here"
	world.add_child(point)
	player = load("res://player/player.tscn").instantiate()
	player.position = Vector3(0, 0, 1.4)
	world.add_child(player)
	rested = 0
	point.rested.connect(func(_p: RestPoint) -> void: rested += 1)


func after_each():
	for action in ["interact", "move_forward", "move_back", "use_slot_1", "attack_right"]:
		Input.action_release(action)


func _press(action: String) -> void:
	Input.action_press(action)
	await wait_physics_frames(2)
	Input.action_release(action)
	await wait_physics_frames(2)


func test_the_seat_is_on_free_ground():
	var hit := player.get_world_3d().direct_space_state
	await wait_physics_frames(2)
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.32
	query.shape = body
	query.transform.origin = point.seat() + Vector3.UP * 1.1
	query.collision_mask = 1
	assert_eq(hit.intersect_shape(query).size(), 0)
	assert_lt(point.seat().distance_to(point.global_position), Interactor.REACH_M)


func test_rest_fills_life_stamina_and_flask():
	await wait_physics_frames(5)
	player.health.take(60.0)
	player.stamina.drain(90.0)
	player.belt.spend(0)
	player.belt.spend(1)
	assert_false(point.lit)
	await _press("interact")
	assert_eq(player.fighter.state, Fighter.State.REST)
	assert_eq(player.health.current, 100.0)
	assert_eq(player.stamina.current, 100.0)
	assert_eq([player.belt.count(0), player.belt.count(1)], [3, 1])
	assert_true(point.lit)
	assert_eq(rested, 1)


func test_nothing_hurts_while_resting():
	await wait_physics_frames(5)
	await _press("interact")
	player.hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))
	assert_eq(player.health.current, 100.0)
	assert_eq(player.fighter.state, Fighter.State.REST)


func test_pressing_twice_rests_once_and_then_stands_up():
	await wait_physics_frames(5)
	await _press("interact")
	await _press("interact")
	assert_eq(player.fighter.state, Fighter.State.REST)
	await wait_seconds(Fighter.REST_S)
	await _press("interact")
	assert_eq(player.fighter.state, Fighter.State.FREE)
	assert_eq(rested, 1)


func test_moving_stands_up():
	await wait_physics_frames(5)
	await _press("interact")
	await wait_seconds(Fighter.REST_S)
	Input.action_press("move_back")
	await wait_physics_frames(10)
	assert_eq(player.fighter.state, Fighter.State.FREE)
	assert_gt(player.global_position.z, 1.42)


func test_the_dead_cannot_rest():
	await wait_physics_frames(5)
	player.hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))
	await _press("interact")
	assert_eq(rested, 0)
	assert_null(player.interactor.target)


func test_no_prompt_in_the_air_or_mid_swing():
	await wait_physics_frames(5)
	assert_eq(player.interactor.target, point)
	player.abilities.jump = true
	await _press("jump")
	assert_null(player.interactor.target)
	await wait_seconds(1.2)
	assert_eq(player.interactor.target, point)
	Input.action_press("attack_right")
	await wait_physics_frames(4)
	assert_null(player.interactor.target)


func test_the_flask_heals_and_the_dose_leaves_only_with_the_effect():
	await wait_physics_frames(5)
	player.health.take(60.0)
	await _press("use_slot_1")
	assert_eq(player.fighter.state, Fighter.State.USE)
	assert_eq(player.belt.count(0), 3)
	await wait_seconds(0.65)
	assert_eq(player.health.current, 85.0)
	assert_eq(player.belt.count(0), 2)


func test_a_hit_mid_drink_keeps_the_dose():
	await wait_physics_frames(5)
	player.health.take(60.0)
	await _press("use_slot_1")
	player.hurtbox.strike(Hit.new(10.0, Vector3.BACK, false, null))
	await wait_seconds(1.2)
	assert_eq(player.belt.count(0), 3)
	assert_almost_eq(player.health.current, 40.0 - LoadRules.absorbed(10.0, player.fighter.defense), 0.001)


func test_an_empty_flask_does_nothing():
	await wait_physics_frames(5)
	for i in 3:
		player.belt.spend(0)
	await _press("use_slot_1")
	assert_eq(player.fighter.state, Fighter.State.FREE)


func test_the_sword_goes_to_the_waist_while_drinking_and_comes_back():
	await wait_physics_frames(5)
	var sword := player.rig.get_part(&"hand_right").scene_file_path
	await _press("use_slot_1")
	assert_ne(player.rig.get_part(&"hand_right").scene_file_path, sword)
	assert_eq(player.rig.get_part(&"waist").scene_file_path, sword)
	await wait_seconds(1.1)
	assert_eq(player.rig.get_part(&"hand_right").scene_file_path, sword)
	assert_null(player.rig.get_part(&"waist"))


func test_the_kneeling_pose_joins_without_a_jump():
	await wait_physics_frames(10)
	var hips := player.animator.hips
	var before := hips.position.y
	var lowest := before
	Input.action_press("interact")
	for i in 70:
		await get_tree().physics_frame
		assert_lt(absf(hips.position.y - before), 0.05, "ajoelhar, quadro %d" % i)
		before = hips.position.y
		lowest = minf(lowest, before)
	Input.action_release("interact")
	assert_lt(lowest, 0.6)
	await wait_seconds(Fighter.REST_S)
	before = hips.position.y
	Input.action_press("move_back")
	for i in 40:
		await get_tree().physics_frame
		assert_lt(absf(hips.position.y - before), 0.07, "levantar, quadro %d" % i)
		before = hips.position.y
	assert_gt(before, 0.8)
