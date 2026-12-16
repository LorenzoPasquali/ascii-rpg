extends GutTest

const DT := 1.0 / 60.0
const L := Fighter.Hand.LEFT
const R := Fighter.Hand.RIGHT

var stamina: Stamina
var health: Health
var fighter: Fighter
var input: PlayerInput
var sword: WeaponData
var swings: Array[float] = []


func before_each():
	stamina = Stamina.new(100.0, 30.0, 0.8)
	health = Health.new(100.0)
	fighter = Fighter.new(stamina, health)
	input = PlayerInput.new()
	sword = load("res://combat/weapons/rusty_sword.tres")
	fighter.set_weapon(R, sword)
	swings = []
	fighter.swung.connect(func(): swings.append(fighter.damage()))


func _go(seconds: float, held := false, button: AttackButton = input.right) -> void:
	for i in roundi(seconds / DT):
		button.update(false, held, DT)
		fighter.step(input, true, DT)


func _click(button: AttackButton = input.right) -> void:
	button.update(true, false, DT)
	fighter.step(input, true, DT)


func _hit(damage: float, direction := Vector3.FORWARD) -> Hit:
	return Hit.new(damage, direction, false, null)


func _raise_shield() -> void:
	fighter.set_weapon(L, load("res://combat/weapons/shield.tres"))
	input.left.update(true, true, DT)
	fighter.step(input, true, DT)
	# Além da janela do aparo: aqui se testa a defesa comum.
	_go(Fighter.PARRY_S + 0.05, true, input.left)
	assert_eq(fighter.state, Fighter.State.BLOCK)


func test_a_tap_is_a_light_attack():
	_click()
	assert_eq(fighter.state, Fighter.State.WINDUP)
	assert_eq(stamina.current, 100.0)
	_go(0.8)
	assert_eq(swings, [20.0] as Array[float])
	assert_eq(stamina.current, 82.0)
	assert_eq(fighter.state, Fighter.State.FREE)


func test_holding_becomes_a_heavy_without_restarting():
	input.right.update(true, true, DT)
	fighter.step(input, true, DT)
	_go(0.3, true)
	assert_eq(fighter.state, Fighter.State.CHARGE)
	# Soltou cedo: espera a carga mínima e sai o pesado mais fraco.
	_go(0.4)
	assert_eq(swings.size(), 1)
	assert_almost_eq(swings[0], 45.0, 1.0)


func test_full_charge_hits_harder_and_releases_alone():
	input.right.update(true, true, DT)
	fighter.step(input, true, DT)
	_go(1.3, true)
	assert_eq(swings, [60.0] as Array[float])


func test_early_click_chains_the_second_light():
	_click()
	_go(0.5)
	_click()
	_go(0.8)
	assert_eq(swings, [20.0, 22.0] as Array[float])


func test_the_combo_resets_after_a_pause():
	_click()
	_go(1.4)
	_click()
	_go(0.8)
	assert_eq(swings, [20.0, 20.0] as Array[float])


func test_holding_after_a_swing_does_not_repeat_it():
	input.right.update(true, true, DT)
	fighter.step(input, true, DT)
	_go(4.0, true)
	assert_eq(swings.size(), 1)


func test_no_attack_without_stamina():
	stamina.drain(100.0)
	_click()
	assert_eq(fighter.state, Fighter.State.FREE)


func test_empty_hand_does_nothing():
	_click(input.left)
	assert_eq(fighter.state, Fighter.State.FREE)


func test_no_attack_in_the_air():
	input.right.update(true, false, DT)
	fighter.step(input, false, DT)
	assert_eq(fighter.state, Fighter.State.FREE)


func test_dodge_cancels_only_the_late_recovery():
	assert_true(fighter.can_dodge())
	_click()
	assert_false(fighter.can_dodge())
	_go(0.22)
	assert_eq(fighter.state, Fighter.State.ACTIVE)
	assert_false(fighter.can_dodge())
	_go(0.15)
	assert_eq(fighter.state, Fighter.State.RECOVER)
	assert_false(fighter.can_dodge())
	_go(0.15)
	assert_eq(fighter.state, Fighter.State.RECOVER)
	assert_true(fighter.can_dodge())


func test_he_turns_before_the_swing_but_not_during():
	_click()
	assert_true(fighter.can_turn())
	_go(0.22)
	assert_false(fighter.can_turn())


func test_block_stops_frontal_damage_and_costs_stamina():
	_raise_shield()
	watch_signals(fighter)
	assert_true(fighter.receive(_hit(25.0), Vector3.BACK, false))
	assert_eq(health.current, 100.0)
	assert_almost_eq(stamina.current, 70.0, 0.001)
	assert_signal_emit_count(fighter, "blocked", 1)
	assert_signal_not_emitted(fighter, "hurt")


func test_block_does_not_cover_the_back():
	_raise_shield()
	fighter.receive(_hit(25.0, Vector3.BACK), Vector3.BACK, false)
	assert_eq(health.current, 75.0)


func test_running_out_of_stamina_breaks_the_guard():
	_raise_shield()
	watch_signals(fighter)
	stamina.drain(90.0)
	fighter.receive(_hit(25.0), Vector3.BACK, false)
	assert_signal_emit_count(fighter, "guard_broken", 1)
	_go(0.8, true, input.left)
	assert_eq(fighter.state, Fighter.State.STAGGER)
	_go(0.2, true, input.left)
	assert_eq(fighter.state, Fighter.State.BLOCK)


func test_he_can_attack_from_behind_the_shield():
	_raise_shield()
	_click()
	assert_eq(fighter.state, Fighter.State.WINDUP)


func test_dodging_ignores_the_hit():
	assert_false(fighter.receive(_hit(25.0), Vector3.BACK, true))
	assert_eq(health.current, 100.0)


func test_stagger_interrupts_the_charge_but_not_the_swing():
	input.right.update(true, true, DT)
	fighter.step(input, true, DT)
	_go(0.4, true)
	fighter.receive(_hit(10.0), Vector3.BACK, false)
	assert_eq(fighter.state, Fighter.State.STAGGER)
	_go(1.0)
	_click()
	_go(0.22)
	assert_eq(fighter.state, Fighter.State.ACTIVE)
	fighter.receive(_hit(10.0), Vector3.BACK, false)
	assert_eq(fighter.state, Fighter.State.ACTIVE)
	assert_eq(health.current, 80.0)


func test_repeated_hits_do_not_lock_him_forever():
	var free := 0
	for i in 60:
		if i % 6 == 0:
			fighter.receive(_hit(1.0), Vector3.BACK, false)
		_go(DT)
		free += int(fighter.state == Fighter.State.FREE)
	assert_gt(free, 15)


func test_the_dead_do_nothing_until_revived():
	fighter.receive(_hit(500.0), Vector3.BACK, false)
	assert_eq(fighter.state, Fighter.State.DEAD)
	_click()
	_go(2.0)
	assert_eq(fighter.state, Fighter.State.DEAD)
	assert_false(fighter.receive(_hit(5.0), Vector3.BACK, false))
	fighter.revive()
	assert_eq(fighter.state, Fighter.State.FREE)
	assert_eq(health.current, 100.0)


func _flask() -> ItemData:
	return load("res://items/types/heal_flask.tres")


func test_the_item_takes_effect_at_06_s_and_ends_at_1_s():
	var taken: Array = []
	fighter.item_taken.connect(func(item: ItemData) -> void: taken.append(item))
	assert_true(fighter.use(_flask()))
	_go(0.55)
	assert_eq(taken.size(), 0)
	_go(0.1)
	assert_eq(taken.size(), 1)
	assert_eq(fighter.state, Fighter.State.USE)
	_go(0.4)
	assert_eq(fighter.state, Fighter.State.FREE)
	assert_eq(taken.size(), 1)


func test_a_hit_interrupts_the_gulp():
	var taken := [0]
	fighter.item_taken.connect(func(_item: ItemData) -> void: taken[0] += 1)
	fighter.use(_flask())
	_go(0.3)
	fighter.receive(_hit(10.0), Vector3.BACK, false)
	_go(1.5)
	assert_eq(taken[0], 0)
	assert_eq(fighter.state, Fighter.State.FREE)


func test_cannot_attack_or_dodge_while_drinking():
	fighter.use(_flask())
	_go(0.1)
	_click()
	assert_eq(fighter.state, Fighter.State.USE)
	assert_false(fighter.can_dodge())
	assert_false(fighter.can_jump())
	assert_almost_eq(fighter.move_scale(), 0.35, 0.001)
	assert_false(fighter.use(_flask()))


func test_resting_ignores_hits_and_waits_before_rising():
	assert_true(fighter.rest())
	assert_false(fighter.receive(_hit(50.0), Vector3.BACK, false))
	_go(0.5)
	fighter.rise()
	assert_eq(fighter.state, Fighter.State.REST)
	_go(Fighter.REST_S)
	assert_eq(fighter.state, Fighter.State.REST)
	fighter.rise()
	assert_eq(fighter.state, Fighter.State.FREE)


func test_the_dead_do_not_rest_or_drink():
	fighter.receive(_hit(500.0), Vector3.BACK, false)
	assert_false(fighter.rest())
	assert_false(fighter.use(_flask()))


func _with(attribute: StringName, value: int) -> void:
	fighter.attributes = LevelRules.starting()
	fighter.attributes[attribute] = value


func _full_heavy() -> void:
	input.right.update(true, true, DT)
	fighter.step(input, true, DT)
	_go(2.5, true)
	_go(1.0)


func test_attributes_at_10_change_nothing():
	fighter.attributes = LevelRules.starting()
	_click()
	_go(0.8)
	assert_eq(swings, [20.0] as Array[float])


func test_strength_12_kills_the_heavy_in_two_full_heavies():
	_with(&"strength", 12)
	_full_heavy()
	assert_eq(swings.size(), 1)
	assert_gte(swings[0] * 2.0, 130.0)


func test_dexterity_18_kills_the_dragger_in_two_lights():
	_with(&"dexterity", 18)
	_click()
	_go(0.45)
	_click()
	_go(0.8)
	assert_eq(swings.size(), 2)
	assert_gte(swings[0] + swings[1], 60.0)


func test_each_attribute_has_its_own_blow():
	_with(&"dexterity", 30)
	_full_heavy()
	assert_almost_eq(swings[0], 60.0, 0.01)


func _launch(damage := 35.0, direction := Vector3.FORWARD) -> Hit:
	var hit := _hit(damage, direction)
	hit.launch_m = 7.0
	return hit


## Anda só pelo que o golpe impõe e devolve quanto foi.
func _carried(seconds: float) -> float:
	var way := Vector3.ZERO
	for i in roundi(seconds / DT):
		fighter.step(input, true, DT)
		var push: Variant = fighter.forced_velocity(DT)
		if push != null:
			way += push * DT
	return way.length()


func test_a_launch_carries_him_the_whole_way():
	assert_true(fighter.receive(_launch(), Vector3.BACK, false))
	assert_eq(fighter.state, Fighter.State.DOWN)
	assert_eq(health.current, 65.0)
	assert_almost_eq(_carried(2.0), 7.0, 0.05)


func test_nothing_hits_him_while_he_is_down():
	fighter.receive(_launch(), Vector3.BACK, false)
	for i in 5:
		_go(0.3)
		assert_true(fighter.is_untouchable())
		assert_false(fighter.receive(_launch(), Vector3.BACK, false))
	assert_eq(health.current, 65.0)


func test_he_gets_up_free():
	fighter.receive(_launch(), Vector3.BACK, false)
	_go(Fighter.FLY_S + Fighter.LIE_S + Fighter.GET_UP_S - 0.05)
	assert_false(fighter.can_dodge())
	_go(0.1)
	assert_eq(fighter.state, Fighter.State.FREE)
	assert_false(fighter.is_untouchable())


func test_a_launch_interrupts_even_the_swing():
	_click()
	_go(0.2)
	assert_eq(fighter.state, Fighter.State.ACTIVE)
	fighter.receive(_launch(), Vector3.BACK, false)
	assert_eq(fighter.state, Fighter.State.DOWN)
	assert_eq(fighter.swing_progress, -1.0)


func test_the_shield_turns_a_launch_into_a_push():
	_raise_shield()
	input.facing = Vector3.BACK
	fighter.receive(_launch(), Vector3.BACK, false)
	assert_eq(fighter.state, Fighter.State.BLOCK)
	assert_eq(health.current, 100.0)
	var way := 0.0
	for i in 40:
		input.left.update(false, true, DT)
		fighter.step(input, true, DT)
		var push: Variant = fighter.forced_velocity(DT)
		way += push.length() * DT if push != null else 0.0
	assert_almost_eq(way, Fighter.SHIELD_PUSH_M, 0.05)
	assert_null(fighter.forced_velocity(DT))


func test_piercing_damage_goes_through_the_shield():
	_raise_shield()
	var fire := _hit(20.0)
	fire.pierces = 0.5
	fighter.receive(fire, Vector3.BACK, false)
	assert_eq(health.current, 90.0)
	assert_eq(fighter.state, Fighter.State.BLOCK)
	health.take(85.0)
	fighter.receive(fire, Vector3.BACK, false)
	assert_eq(fighter.state, Fighter.State.DEAD)


func test_a_killing_launch_still_kills():
	fighter.receive(_launch(200.0), Vector3.BACK, false)
	assert_eq(fighter.state, Fighter.State.DEAD)
	assert_almost_eq(_carried(1.2), 7.0, 0.1)
	_go(3.0)
	assert_eq(fighter.state, Fighter.State.DEAD)
	fighter.revive()
	assert_eq(fighter.state, Fighter.State.FREE)


func test_armor_takes_its_share_of_the_blow():
	fighter.defense = 34.0
	fighter.receive(Hit.new(30.0, Vector3.BACK, false, null), Vector3.FORWARD, false)
	assert_almost_eq(health.current, 100.0 - 19.8, 0.001)


func test_fire_is_reduced_too():
	fighter.defense = 18.0
	var fire := Hit.new(10.0, Vector3.BACK, false, null)
	fire.pierces = 0.5
	fire.staggers = false
	fighter.receive(fire, Vector3.FORWARD, false)
	assert_almost_eq(health.current, 100.0 - 8.2, 0.001)


func test_a_swap_takes_its_time_and_trades_halfway():
	var traded := []
	fighter.weapons_swapped.connect(func(which: Fighter.Hand): traded.append([which, fighter.progress]))
	assert_true(fighter.swap(R))
	assert_eq(fighter.state, Fighter.State.SWAP)
	_go(Fighter.SWAP_S * 0.4)
	assert_eq(traded.size(), 0)
	_go(Fighter.SWAP_S * 0.2)
	assert_eq(traded.size(), 1)
	_go(Fighter.SWAP_S * 0.5)
	assert_eq(fighter.state, Fighter.State.FREE)
	assert_eq(traded.size(), 1)


func test_no_swap_mid_blow_down_or_drinking():
	input.right.update(true, true, DT)
	fighter.step(input, true, DT)
	assert_ne(fighter.state, Fighter.State.FREE)
	assert_false(fighter.swap(R))
	_go(2.0)
	fighter.use(load("res://items/types/heal_flask.tres"))
	assert_false(fighter.swap(R))


func _with_shield() -> void:
	fighter.set_weapon(L, load("res://combat/weapons/shield.tres"))


## Segura o escudo por `seconds` e devolve se o golpe que chega no fim foi aparado.
func _raise_and_get_hit(seconds: float, hit: Hit) -> bool:
	var parried := [false]
	fighter.parried.connect(func(_h: Hit): parried[0] = true, CONNECT_ONE_SHOT)
	_go(seconds, true, input.left)
	fighter.receive(hit, Vector3.FORWARD, false)
	return parried[0]


func _blow() -> Hit:
	return Hit.new(20.0, Vector3.BACK, false, null)


func test_raising_the_shield_in_time_parries():
	_with_shield()
	_go(1.0)
	var before := stamina.current
	assert_true(_raise_and_get_hit(Fighter.PARRY_S * 0.5, _blow()))
	assert_eq(health.current, 100.0)
	assert_eq(stamina.current, before, "aparar não gasta fôlego")


func test_holding_the_shield_does_not_parry():
	_with_shield()
	_go(1.0)
	assert_false(_raise_and_get_hit(Fighter.PARRY_S + 0.2, _blow()))
	assert_eq(health.current, 100.0, "mas defende")


func test_no_parry_twice_in_a_row():
	_with_shield()
	_go(1.0)
	_go(0.1, true, input.left)
	_go(0.1, false, input.left)
	assert_false(_raise_and_get_hit(Fighter.PARRY_S * 0.5, _blow()), "baixou faz pouco")


func test_bosses_and_fire_cannot_be_parried():
	_with_shield()
	_go(1.0)
	var boss := _blow()
	boss.parryable = false
	assert_false(_raise_and_get_hit(Fighter.PARRY_S * 0.5, boss))


func test_the_claw_does_not_parry():
	fighter.set_weapon(L, load("res://combat/weapons/claw.tres"))
	_go(1.0)
	assert_false(_raise_and_get_hit(Fighter.PARRY_S * 0.5, _blow()))


func _grab() -> PowerData:
	return PowerCatalog.find(&"grab")


func test_power_costs_its_stamina_once():
	var struck := [0]
	fighter.power_struck.connect(func(_p: PowerData): struck[0] += 1)
	assert_true(fighter.use_power(_grab()))
	assert_almost_eq(stamina.current, 100.0 - 40.0, 0.001)
	_go(2.0)
	assert_eq(struck[0], 1)
	assert_eq(fighter.state, Fighter.State.FREE)


func test_no_power_without_stamina_air_down_or_drinking():
	stamina.drain(70.0)
	assert_false(fighter.use_power(_grab()), "sem fôlego")
	assert_almost_eq(stamina.current, 30.0, 0.001)
	stamina.refill()
	fighter.step(input, false, DT)
	assert_false(fighter.use_power(_grab()), "no ar")
	fighter.step(input, true, DT)
	fighter.use(load("res://items/types/heal_flask.tres"))
	assert_false(fighter.use_power(_grab()), "bebendo")
	assert_eq(stamina.current, 100.0)


func test_power_has_windup_and_a_slow_recovery():
	var grab := _grab()
	fighter.use_power(grab)
	assert_eq(fighter.state, Fighter.State.POWER_WINDUP)
	_go(grab.windup_s + DT)
	assert_eq(fighter.state, Fighter.State.POWER_ACTIVE)
	_go(grab.active_s + DT)
	assert_eq(fighter.state, Fighter.State.POWER_RECOVER)
	assert_false(fighter.can_dodge(), "a volta é para apanhar")
	_go(grab.recover_s)
	assert_eq(fighter.state, Fighter.State.FREE)


func test_a_hit_in_the_windup_cancels_it_and_returns_the_stamina():
	fighter.use_power(_grab())
	_go(0.1)
	fighter.receive(_hit(10.0), Vector3.BACK, false)
	assert_eq(fighter.state, Fighter.State.STAGGER)
	assert_gt(stamina.current, 95.0)


func test_the_grab_steps_forward_its_distance_only():
	var grab := _grab()
	input.facing = Vector3.BACK
	fighter.use_power(grab)
	var moved := 0.0
	for i in roundi((grab.windup_s + grab.active_s + grab.recover_s) / DT) + 5:
		fighter.step(input, true, DT)
		var push: Variant = fighter.forced_velocity(DT)
		moved += push.length() * DT if push != null else 0.0
	assert_almost_eq(moved, grab.travel_m, 0.05)
