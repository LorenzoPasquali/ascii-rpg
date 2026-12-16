extends GutTest
# Com física de verdade: chão plano e uma parede a 2 m em +X.

const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "dodge", "jump", "attack_left", "attack_right", "lock_target", "switch_target", "use_power", "swap_right"]

var player: Player
var world: Node3D


func before_each():
	world = add_child_autofree(Node3D.new())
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


func _dummy(at: Vector3) -> TrainingDummy:
	var dummy: TrainingDummy = load("res://world/training/dummy.tscn").instantiate()
	dummy.position = at
	world.add_child(dummy)
	return dummy


func _tap(action: String, frames := 2) -> void:
	Input.action_press(action)
	await wait_physics_frames(frames)
	Input.action_release(action)


func _struck(damage: float, direction := Vector3.FORWARD) -> void:
	player.hurtbox.strike(Hit.new(damage, direction, false, null))


func test_the_player_hits_the_dummy_in_front():
	var dummy := _dummy(Vector3(0, 0, 1.5))
	await wait_physics_frames(10)
	player.facing = Vector3.BACK
	watch_signals(player)
	await _tap("attack_right")
	await wait_physics_frames(40)
	assert_eq(dummy.health.current, 100.0)
	assert_signal_emit_count(player, "hit_landed", 1)
	assert_signal_emit_count(player, "impact", 1)


func test_the_player_does_not_hit_behind():
	var dummy := _dummy(Vector3(0, 0, -1.5))
	await wait_physics_frames(10)
	await _tap("attack_right")
	await wait_physics_frames(40)
	assert_eq(dummy.health.current, TrainingDummy.LIFE)


func test_freeze_pauses_the_swing_and_keeps_requests():
	await wait_physics_frames(10)
	await _tap("attack_right")
	var before := player.fighter.progress
	player.freeze(0.1)
	player.freeze(0.1)
	await wait_physics_frames(1)
	await _tap("dodge", 1)
	await wait_physics_frames(2)
	assert_eq(player.fighter.progress, before)
	await wait_physics_frames(6)
	assert_gt(player.fighter.progress, before)


func test_a_dodge_asked_while_frozen_still_happens():
	await wait_physics_frames(10)
	player.freeze(0.1)
	await _tap("dodge", 1)
	await wait_physics_frames(8)
	assert_eq(player.motor.state, PlayerMotor.State.DODGE)


func test_losing_focus_releases_charge_and_block():
	await wait_physics_frames(10)
	await _press_and_lose_focus("attack_right", Fighter.State.CHARGE)
	player.abilities.second_hand = true
	player.progress.gain(&"shield")
	player.wear(Fighter.Hand.LEFT, &"shield")
	await _press_and_lose_focus("attack_left", Fighter.State.BLOCK)


func _press_and_lose_focus(action: String, expected: Fighter.State) -> void:
	Input.action_press(action)
	await wait_physics_frames(20)
	assert_eq(player.fighter.state, expected)
	player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_physics_frames(30)
	assert_eq(player.fighter.state, Fighter.State.FREE)
	assert_eq(player.stamina.current, 100.0)


func test_a_dodge_goes_through_the_blow():
	await wait_physics_frames(10)
	await _tap("dodge")
	await wait_physics_frames(7)
	assert_true(player.motor.is_invulnerable())
	_struck(25.0)
	assert_eq(player.health.current, 100.0)


func test_the_shield_in_front_saves_the_life():
	await wait_physics_frames(10)
	player.abilities.second_hand = true
	player.progress.gain(&"shield")
	player.wear(Fighter.Hand.LEFT, &"shield")
	Input.action_press("attack_left")
	await wait_physics_frames(15)
	_struck(25.0, -player.facing)
	assert_eq(player.health.current, 100.0)
	# O escudo está à frente do peito.
	var shield := player.rig.get_part(&"hand_left").global_position - player.global_position
	assert_gt(shield.dot(player.facing), 0.3)
	assert_between(shield.y, 0.8, 1.45)


func test_he_cannot_act_while_dead_and_revives_whole():
	await wait_physics_frames(10)
	watch_signals(player)
	_struck(500.0)
	_struck(500.0)
	assert_signal_emit_count(player, "died", 1)
	await _tap("dodge")
	await _tap("attack_right")
	await wait_physics_frames(80)
	assert_eq(player.fighter.state, Fighter.State.DEAD)
	assert_lt(player.rig.get_node("Body").basis.y.y, 0.3)
	player.revive(Vector3.ZERO)
	await wait_physics_frames(3)
	assert_eq(player.fighter.state, Fighter.State.FREE)
	assert_eq(player.health.current, 100.0)
	assert_almost_eq(player.rig.get_node("Body").basis.y, Vector3.UP, Vector3.ONE * 0.01)


func test_he_faces_the_locked_target_wherever_the_mouse_is():
	var camera: GameCamera = GameCamera.new()
	camera.target = player
	world.add_child(camera)
	camera.make_current()
	var dummy := _dummy(Vector3(-4, 0, 1))
	await wait_physics_frames(10)
	await _tap("lock_target")
	assert_eq(player.lock.target, dummy)
	for mouse: Vector2 in [Vector2(10, 10), Vector2(900, 500)]:
		get_viewport().warp_mouse(mouse)
		await wait_physics_frames(5)
		assert_gt(player.facing.dot((dummy.global_position - player.global_position).normalized()), 0.99)


func test_the_blade_stays_above_the_ground():
	await wait_physics_frames(30)
	var lowest := 1.0
	var where := ""
	for held: int in [2, 70]:
		for swing in 2:
			Input.action_press("attack_right")
			for i in 90:
				await get_tree().physics_frame
				if i == held:
					Input.action_release("attack_right")
				var hand := player.rig.joint(&"hand_right").global_transform
				var tip := (hand * Vector3(0, 0, 1.3)).y
				if tip < lowest:
					lowest = tip
					where = "%s %s %.2f" % [player.fighter.attack.pose if player.fighter.attack else &"", Fighter.State.keys()[player.fighter.state], player.fighter.progress]
	assert_gt(lowest, -0.02, where)


func test_the_player_makes_noise_when_running_and_swinging():
	await wait_physics_frames(10)
	assert_eq(player.noise_m(), 0.0)
	Input.action_press("move_forward")
	await wait_physics_frames(15)
	assert_eq(player.noise_m(), 2.5)
	Input.action_press("dodge")
	await wait_physics_frames(25)
	assert_eq(player.noise_m(), 6.0)


func test_with_one_hand_both_buttons_use_it():
	await wait_physics_frames(10)
	for action in ["attack_left", "attack_right"]:
		player.fighter.cancel()
		Input.action_press(action)
		await wait_physics_frames(3)
		Input.action_release(action)
		assert_eq(player.fighter.state, Fighter.State.WINDUP, action)
		assert_eq(player.fighter.hand, Fighter.Hand.RIGHT, action)
		await wait_physics_frames(20)


func test_with_two_hands_each_button_uses_its_own():
	player.abilities.second_hand = true
	await wait_physics_frames(10)
	for pair: Array in [["attack_left", Fighter.Hand.LEFT], ["attack_right", Fighter.Hand.RIGHT]]:
		player.fighter.cancel()
		Input.action_press(pair[0])
		await wait_physics_frames(3)
		Input.action_release(pair[0])
		assert_eq(player.fighter.hand, pair[1], pair[0])
		await wait_physics_frames(20)


func test_a_recovered_hand_shows_from_the_start():
	var other: Player = load("res://player/player.tscn").instantiate()
	other.abilities = other.abilities.duplicate()
	other.abilities.second_hand = true
	world.add_child(other)
	assert_eq(other.rig.get_part(&"arm_left").scene_file_path, Player.ARM_DEMON.resource_path)


func test_the_potion_doubles_the_recovery_for_20_s():
	await wait_physics_frames(5)
	player.stamina.drain(100.0)
	player.fighter.item_taken.emit(load("res://items/types/stamina_potion.tres"))
	assert_true(player.stamina.is_boosted())
	assert_eq(player.belt.count(1), 1)


func test_the_saved_life_respects_the_vigor():
	var saved := Progress.new()
	saved.attributes[&"vigor"] = 15
	saved.attributes[&"endurance"] = 15
	saved.life = 130.0
	player.load_progress(saved)
	assert_eq([player.health.current, player.health.maximum], [130.0, 140.0])
	assert_eq([player.stamina.current, player.stamina.maximum], [120.0, 120.0])
	assert_eq(player.fighter.attributes, saved.attributes)


func test_in_a_menu_the_keys_do_not_move_him():
	await wait_physics_frames(10)
	player.in_menu = true
	Input.action_press("move_right")
	Input.action_press("attack_right")
	await wait_physics_frames(20)
	assert_lt(absf(player.global_position.x), 0.05)
	assert_eq(player.fighter.state, Fighter.State.FREE)


func test_no_change_in_the_middle_of_a_blow():
	await wait_physics_frames(10)
	player.progress.gain(&"sword")
	await _tap("attack_right")
	await wait_physics_frames(3)
	assert_false(player.fighter.is_free())
	assert_false(player.wear(Fighter.Hand.RIGHT, &"sword"))
	assert_eq(player.progress.in_right, &"rusty_sword")
	await wait_seconds(1.2)
	assert_true(player.wear(Fighter.Hand.RIGHT, &"sword"))
	assert_eq(player.rig.get_part(&"hand_right").scene_file_path, GearCatalog.find(&"sword").weapon.part.resource_path)


func test_the_shield_works_in_the_right_hand():
	await wait_physics_frames(10)
	player.progress.gain(&"shield")
	assert_true(player.wear(Fighter.Hand.RIGHT, &"shield"))
	Input.action_press("attack_right")
	await wait_physics_frames(15)
	assert_eq(player.fighter.state, Fighter.State.BLOCK)
	_struck(25.0, -player.facing)
	assert_eq(player.health.current, 100.0)


func _launched(direction: Vector3, damage := 35.0) -> void:
	var hit := Hit.new(damage, direction, true, null)
	hit.launch_m = 7.0
	player.hurtbox.strike(hit)


func test_a_launching_hit_throws_him_that_far():
	await wait_physics_frames(10)
	_launched(Vector3.FORWARD)
	await wait_physics_frames(120)
	assert_almost_eq(player.global_position.z, -7.0, 0.5)
	assert_almost_eq(player.global_position.y, 0.0, 0.05)
	assert_eq(player.fighter.state, Fighter.State.FREE)


func test_a_wall_stops_the_flight():
	await wait_physics_frames(10)
	_launched(Vector3.RIGHT)
	await wait_physics_frames(120)
	assert_between(player.global_position.x, 1.4, 2.0)
	assert_eq(player.fighter.state, Fighter.State.FREE)


func test_losing_focus_while_down_still_gets_up():
	await wait_physics_frames(10)
	_launched(Vector3.FORWARD)
	await wait_physics_frames(20)
	player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(player.fighter.state, Fighter.State.DOWN)
	await wait_physics_frames(110)
	assert_eq(player.fighter.state, Fighter.State.FREE)


func test_a_launch_at_the_end_of_a_dodge_stops_the_roll():
	await wait_physics_frames(10)
	_tap("dodge")
	await wait_physics_frames(6)
	player.motor._dodge_time = player.tuning.dodge_safe_to_s + 0.01
	_launched(Vector3.FORWARD)
	assert_eq(player.fighter.state, Fighter.State.DOWN)
	assert_eq(player.motor.state, PlayerMotor.State.GROUND)


func _two_swords() -> void:
	player.progress.gain(&"sword")
	player.equipment.hold(Fighter.Hand.RIGHT, 1, &"sword")


func test_one_swaps_the_right_hand():
	_two_swords()
	await wait_physics_frames(10)
	await _tap("swap_right")
	await wait_seconds(Fighter.SWAP_S + 0.1)
	assert_eq(player.worn(Fighter.Hand.RIGHT).id, &"sword")
	assert_eq(player.fighter.weapon(Fighter.Hand.RIGHT), GearCatalog.find(&"sword").weapon)


func test_swap_waits_for_the_blow():
	_two_swords()
	await wait_physics_frames(10)
	await _tap("attack_right")
	await _tap("swap_right")
	assert_eq(player.worn(Fighter.Hand.RIGHT).id, &"rusty_sword")
	await wait_seconds(1.2)
	assert_eq(player.worn(Fighter.Hand.RIGHT).id, &"sword", "trocou quando o golpe acabou")


func test_swap_is_refused_while_down():
	_two_swords()
	await wait_physics_frames(10)
	var thrown := Hit.new(10.0, Vector3.FORWARD, true, null)
	thrown.launch_m = 4.0
	player.hurtbox.strike(thrown)
	await _tap("swap_right")
	await wait_seconds(Fighter.FLY_S + Fighter.LIE_S + Fighter.GET_UP_S + 0.6)
	assert_eq(player.worn(Fighter.Hand.RIGHT).id, &"rusty_sword")


func test_nothing_happens_without_a_spare():
	await wait_physics_frames(10)
	await _tap("swap_right")
	await wait_physics_frames(3)
	assert_eq(player.fighter.state, Fighter.State.FREE)


func test_the_hand_box_shows_the_spare():
	_two_swords()
	var box := HandBox.new()
	add_child_autofree(box)
	box.watch(player, Fighter.Hand.RIGHT)
	assert_string_contains(box.text, GearCatalog.find(&"sword").glyph)
	assert_string_contains(box.text, GearCatalog.find(&"rusty_sword").glyph)


func test_f_uses_the_chosen_power():
	await wait_physics_frames(10)
	await _tap("use_power")
	await wait_physics_frames(2)
	assert_eq(player.fighter.state, Fighter.State.FREE, "sem parte, sem poder")
	player.progress.altars = [&"boss_0"] as Array[StringName]
	await _tap("use_power")
	await wait_physics_frames(2)
	assert_eq(player.fighter.state, Fighter.State.POWER_WINDUP)
	assert_eq(player.fighter.power.id, &"grab")


func _leap_ready() -> void:
	player.abilities.jump = true
	player.progress.altars = [&"boss_1"] as Array[StringName]
	await wait_physics_frames(10)
	player.facing = Vector3.BACK


func test_the_leap_stops_at_a_wall():
	await _leap_ready()
	player.global_position = Vector3(0.5, 0, 0)
	player.facing = Vector3.RIGHT
	assert_true(player.fighter.use_power(PowerCatalog.find(&"leap")))
	await wait_seconds(1.5)
	assert_lt(player.global_position.x, 2.1, "a parede em 2 m segura")


func test_no_leap_off_the_map():
	await _leap_ready()
	player.global_position = Vector3(0, 0, 7.5)
	assert_true(player.fighter.use_power(PowerCatalog.find(&"leap")))
	await wait_seconds(1.5)
	assert_lt(player.global_position.z, 10.0, "para na beira do chão")
	assert_almost_eq(player.global_position.y, 0.0, 0.1)


func test_the_landing_hurts_everyone_around_once():
	await _leap_ready()
	var near: Enemy = load("res://enemies/types/lost_1.tscn").instantiate()
	near.position = Vector3(0.8, 0, 4.5)
	world.add_child(near)
	var far: Enemy = load("res://enemies/types/lost_1.tscn").instantiate()
	far.position = Vector3(-7, 0, -7)
	world.add_child(far)
	await wait_physics_frames(5)
	var life := near.health.current
	player.global_position = Vector3.ZERO
	assert_true(player.fighter.use_power(PowerCatalog.find(&"leap")))
	await wait_seconds(1.6)
	var damage := PowerCatalog.find(&"leap").damage_for(player.progress.attributes)
	assert_almost_eq(life - near.health.current, minf(damage, life), 0.01)
	assert_eq(far.health.current, far.health.maximum)
	assert_gt(near.global_position.distance_to(Vector3(0, 0, 4)), 2.0, "jogado longe")


func test_bosses_take_the_crush_but_stay():
	await _leap_ready()
	var boss: Boss = load("res://bosses/types/arm_demon.tscn").instantiate()
	boss.position = Vector3(0, 0, 5.5)
	world.add_child(boss)
	await wait_physics_frames(5)
	boss.begin(player)
	var at := boss.global_position
	player.global_position = Vector3.ZERO
	assert_true(player.fighter.use_power(PowerCatalog.find(&"leap")))
	await wait_seconds(1.0)
	assert_lt(boss.health.current, boss.data.life)
	assert_lt(boss.global_position.distance_to(at), 1.5)
