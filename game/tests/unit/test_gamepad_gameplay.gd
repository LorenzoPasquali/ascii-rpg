extends GutTest
# Testa as adaptações de jogabilidade para o controle: RT/LT pesados,
# RB/LB leves (e escudo no LB), câmera orbital no analógico direito e
# troca de alvo travado para os dois lados.

const DT := 1.0 / 60.0


func test_rt_tap_triggers_heavy_attack_and_hold_charges_to_full():
	var stamina := Stamina.new(100.0, 30.0, 0.8)
	var health := Health.new(100.0)
	var fighter := Fighter.new(stamina, health)
	var input := PlayerInput.new()
	fighter.set_weapon(Fighter.Hand.RIGHT, load("res://combat/weapons/rusty_sword.tres"))
	var swings: Array[float] = []
	fighter.swung.connect(func() -> void: swings.append(fighter.damage()))

	# Toque rápido no RT: mesmo solto antes do fim do windup, sai pesado mínimo (45).
	input.right.update(false, false, DT, true, false, true)
	fighter.step(input, true, DT)
	for i in 60:
		input.right.update(false, false, DT, false, false, true)
		fighter.step(input, true, DT)
	assert_eq(swings.size(), 1)
	assert_almost_eq(swings[0], 45.0, 1.0)

	# Segurar RT: carrega até o pesado cheio (60).
	swings.clear()
	for i in 40:
		input.right.update(false, false, DT, false, false, true)
		fighter.step(input, true, DT)
	input.right.update(false, false, DT, true, true, true)
	fighter.step(input, true, DT)
	for i in 90:
		input.right.update(false, false, DT, false, true, true)
		fighter.step(input, true, DT)
	assert_eq(swings.size(), 1)
	assert_almost_eq(swings[0], 60.0, 0.5)


func test_rb_held_slightly_long_stays_light_and_lb_still_blocks_with_shield():
	var stamina := Stamina.new(100.0, 30.0, 0.8)
	var health := Health.new(100.0)
	var fighter := Fighter.new(stamina, health)
	var input := PlayerInput.new()
	fighter.set_weapon(Fighter.Hand.RIGHT, load("res://combat/weapons/rusty_sword.tres"))
	fighter.set_weapon(Fighter.Hand.LEFT, load("res://combat/weapons/shield.tres"))
	var swings: Array[float] = []
	fighter.swung.connect(func() -> void: swings.append(fighter.damage()))

	# RB segurado (light_only = true): continua saindo ataque leve (20), não vira pesado.
	input.right.update(true, true, DT, false, false, true)
	fighter.step(input, true, DT)
	for i in 30:
		input.right.update(false, true, DT, false, false, true)
		fighter.step(input, true, DT)
	assert_eq(swings, [20.0] as Array[float])

	# Esperar ficar livre e segurar LB com escudo -> entra em BLOCK.
	for i in 40:
		input.right.update(false, false, DT, false, false, true)
		input.left.update(false, false, DT, false, false, true)
		fighter.step(input, true, DT)
	input.left.update(true, true, DT, false, false, true)
	fighter.step(input, true, DT)
	assert_eq(fighter.state, Fighter.State.BLOCK)


func test_camera_orbits_and_clamps_pitch():
	var target: Node3D = add_child_autofree(Node3D.new())
	var cam := GameCamera.new()
	cam.target = target
	add_child_autofree(cam)
	var start_yaw := cam.yaw_deg
	cam.orbit(Vector2(1.0, 0.0), 0.5, 1.0, false)
	assert_lt(cam.yaw_deg, start_yaw)
	cam.orbit(Vector2(0.0, -1.0), 5.0, 1.0, false)
	assert_almost_eq(cam.pitch_deg, GameCamera.PITCH_MIN_DEG, 0.01)
	cam.orbit(Vector2(0.0, 1.0), 5.0, 1.0, false)
	assert_almost_eq(cam.pitch_deg, GameCamera.PITCH_MAX_DEG, 0.01)
	cam.reset_orbit()
	assert_almost_eq(cam.yaw_deg, GameCamera.YAW_DEG, 0.01)
	assert_almost_eq(cam.pitch_deg, GameCamera.PITCH_DEG, 0.01)


func test_lock_on_cycles_both_directions():
	var lock := LockOn.new()
	var a: Node3D = add_child_autofree(Node3D.new())
	var b: Node3D = add_child_autofree(Node3D.new())
	var c: Node3D = add_child_autofree(Node3D.new())
	a.global_position = Vector3(0, 0, -4)
	b.global_position = Vector3(4, 0, 0)
	c.global_position = Vector3(-4, 0, 0)
	var list: Array[Node3D] = [a, b, c]
	lock.toggle(Vector3.ZERO, Vector3.FORWARD, list)
	assert_eq(lock.target, a)
	lock.next(Vector3.ZERO, list, true)
	assert_eq(lock.target, b)
	lock.next(Vector3.ZERO, list, false)
	assert_eq(lock.target, a)
	lock.next(Vector3.ZERO, list, false)
	assert_eq(lock.target, c)


func test_sprint_click_keeps_running_until_stick_released():
	var world: Node3D = add_child_autofree(Node3D.new())
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(20, 1, 20)
	body.add_child(shape)
	body.position = Vector3(0, -0.5, 0)
	world.add_child(body)
	var player: Player = load("res://player/player.tscn").instantiate()
	world.add_child(player)
	await wait_physics_frames(10)

	# Anda e dá só um clique no L3 -> continua correndo mesmo depois de soltar o L3.
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await wait_physics_frames(2)
	Input.action_release(&"sprint")
	await wait_physics_frames(15)
	assert_true(player.motor.running)

	# Uma micro-pausa de 3 quadros ao soltar o clique ou trocar de direção não corta a corrida.
	Input.action_release(&"move_forward")
	await wait_physics_frames(3)
	Input.action_press(&"move_forward")
	await wait_physics_frames(10)
	assert_true(player.motor.running)

	# Solta o analógico de verdade (~0.3s) -> para de andar e desliga a corrida.
	Input.action_release(&"move_forward")
	await wait_physics_frames(20)
	assert_false(player.motor.running)

	# Volta a andar sem clicar no L3 -> caminha devagar.
	Input.action_press(&"move_forward")
	await wait_physics_frames(15)
	assert_false(player.motor.running)

	# Clica no L3 de novo -> volta a correr automaticamente.
	Input.action_press(&"sprint")
	await wait_physics_frames(2)
	Input.action_release(&"sprint")
	await wait_physics_frames(15)
	assert_true(player.motor.running)
	Input.action_release(&"move_forward")
