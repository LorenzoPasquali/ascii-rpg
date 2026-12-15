extends GutTest
# Com física de verdade: chão plano e uma parede a 2 m em +X.

const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "dodge", "jump"]

var player: Player


func before_each():
	var world: Node3D = add_child_autofree(Node3D.new())
	_add_box(world, Vector3(20, 1, 20), Vector3(0, -0.5, 0))
	_add_box(world, Vector3(1, 4, 20), Vector3(2.5, 2, 0))
	player = load("res://player/player.tscn").instantiate()
	world.add_child(player)


func after_each():
	for action in ACTIONS:
		Input.action_release(action)


func _add_box(world: Node3D, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	world.add_child(body)


func test_stands_on_the_floor():
	await wait_physics_frames(30)
	assert_true(player.is_on_floor())
	assert_almost_eq(player.global_position.y, 0.0, 0.05)


func test_wall_stops_the_player():
	Input.action_press("move_right")
	await wait_physics_frames(90)
	assert_between(player.global_position.x, 1.5, 2.0)
	assert_almost_eq(player.motor.velocity.x, 0.0, 0.7)


func test_falling_returns_to_the_last_safe_ground():
	await wait_physics_frames(30)
	player.global_position = Vector3(500, -30, 0)
	await wait_physics_frames(3)
	assert_lt(player.global_position.length(), 1.0)
	assert_eq(player.motor.velocity.x, 0.0)


func test_losing_focus_forgets_keys_and_shift():
	await wait_physics_frames(10)
	Input.action_press("dodge")
	await wait_physics_frames(2)
	player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_false(Input.is_action_pressed("dodge"))
	await wait_physics_frames(3)
	assert_eq(player.motor.state, PlayerMotor.State.GROUND)


func test_shift_tap_dodges():
	await wait_physics_frames(10)
	Input.action_press("dodge")
	await wait_physics_frames(2)
	Input.action_release("dodge")
	await wait_physics_frames(3)
	assert_eq(player.motor.state, PlayerMotor.State.DODGE)


func test_second_hand_swaps_the_arm():
	var before := player.rig.get_part(&"arm_left").scene_file_path
	player.abilities.second_hand = true
	assert_ne(player.rig.get_part(&"arm_left").scene_file_path, before)
	player.abilities.second_hand = false
	assert_eq(player.rig.get_part(&"arm_left").scene_file_path, before)


func test_starts_without_the_recovered_abilities():
	assert_false(player.abilities.second_hand)
	assert_false(player.abilities.jump)


func test_jumping_does_not_move_the_aim_height():
	await wait_physics_frames(30)
	player.abilities.jump = true
	Input.action_press("jump")
	await wait_physics_frames(15)
	assert_gt(player.global_position.y, 0.4)
	assert_almost_eq(player.aim_center().y, Player.AIM_HEIGHT_M, 0.05)


func test_landing_raises_dust():
	await wait_physics_frames(30)
	player.abilities.jump = true
	Input.action_press("jump")
	await wait_physics_frames(2)
	Input.action_release("jump")
	assert_false(player.dust.puffing())
	# Olha no instante do pouso: o sopro é curto.
	var puffs: Array[bool] = []
	player.motor.landed.connect(func() -> void: puffs.append(player.dust.puffing()))
	await wait_physics_frames(60)
	assert_eq(puffs, [true] as Array[bool])


func test_only_running_leaves_a_trail():
	await wait_physics_frames(10)
	Input.action_press("move_forward")
	await wait_physics_frames(5)
	assert_false(player.dust.trail.emitting)
	Input.action_press("dodge")
	await wait_physics_frames(25)
	assert_true(player.motor.running)
	assert_true(player.dust.trail.emitting)
