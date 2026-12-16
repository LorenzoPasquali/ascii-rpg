extends GutTest
# O cavaleiro do sino: golpes que se aparam e a badalada em volta.

const St := BossBrain.State

var world: Node3D
var player: Player
var boss: BellKnight


func before_each():
	world = add_child_autofree(Node3D.new())
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	player = load("res://player/player.tscn").instantiate()
	player.position = Vector3(0, 0, 3)
	world.add_child(player)
	boss = load("res://bosses/types/bell_knight.tscn").instantiate()
	world.add_child(boss)
	await wait_physics_frames(10)


func _box(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	world.add_child(body)


func _move(id: StringName) -> BossMove:
	for move in boss.data.moves:
		if move.id == id:
			return move
	return null


func _force(id: StringName) -> void:
	boss.begin(player)
	boss.brain.state = St.WALK
	boss.brain._start(_move(id))


func test_cuts_can_be_parried_and_the_rest_cannot():
	assert_true(_move(&"cuts").attack.parryable)
	assert_true(_move(&"thrust").attack.parryable)
	assert_false(_move(&"overhead").attack.parryable)
	assert_false(_move(&"toll").attack.parryable)


func test_a_parry_stops_the_combo_and_opens_it():
	_force(&"cuts")
	await wait_physics_frames(5)
	boss.parried()
	assert_eq(boss.brain.state, St.STAGGER)
	var before := boss.health.current
	boss.hurtboxes[0].strike(Hit.new(20.0, Vector3.FORWARD, false, player))
	assert_almost_eq(before - boss.health.current, 20.0 * BossBrain.RIPOSTE, 0.01)
	boss.hurtboxes[0].strike(Hit.new(20.0, Vector3.FORWARD, false, player))
	assert_almost_eq(before - boss.health.current, 20.0 * (BossBrain.RIPOSTE + 1.0), 0.01, "só o primeiro")
	await wait_seconds(BossBrain.STAGGER_S + 0.1)
	assert_ne(boss.brain.state, St.WINDUP, "não emenda o golpe na hora")


func test_the_toll_hits_the_whole_circle_once():
	player.global_position = Vector3(0, 0, -4)
	_force(&"toll")
	var life := player.health.current
	await wait_seconds(_move(&"toll").attack.windup_s + 0.6)
	assert_almost_eq(life - player.health.current, LoadRules.absorbed(_move(&"toll").attack.damage, player.fighter.defense), 0.01)
	assert_eq(player.fighter.state, Fighter.State.DOWN)


func test_out_of_the_circle_is_safe():
	player.global_position = Vector3(0, 0, 8)
	_force(&"toll")
	await wait_seconds(_move(&"toll").attack.windup_s + 0.6)
	assert_eq(player.health.current, player.health.maximum)


func test_jumping_avoids_the_toll():
	player.abilities.jump = true
	player.global_position = Vector3(0, 0, 4)
	_force(&"toll")
	await wait_seconds(_move(&"toll").attack.windup_s - 0.12)
	Input.action_press("jump")
	await wait_physics_frames(2)
	Input.action_release("jump")
	await wait_seconds(0.35)
	assert_eq(player.health.current, player.health.maximum)


func test_the_toll_stops_at_walls():
	_box(Vector3(10, 4, 1), Vector3(0, 2, 7))
	await wait_physics_frames(2)
	player.global_position = Vector3(0, 0, 5)
	_force(&"toll")
	await wait_seconds(_move(&"toll").attack.windup_s + 1.2)
	assert_lt(player.global_position.z, 6.6)


func test_phase_two_has_a_third_cut_and_a_second_wave():
	assert_eq(_cuts(1), 2)
	assert_eq(_cuts(2), 3)
	boss.brain.phase = 2
	_force(&"toll")
	boss.brain.phase = 2
	await wait_seconds(_move(&"toll").attack.windup_s + BellKnight.SECOND_WAVE_S + 0.5)
	assert_eq(boss.tolls, 2)


func _cuts(phase: int) -> int:
	var brain := BossBrain.new(boss.data, Health.new(boss.data.life), RandomNumberGenerator.new())
	var swings := [0]
	brain.swung.connect(func(): swings[0] += 1)
	brain.phase = phase
	brain.state = St.WALK
	brain._start(_move(&"cuts"))
	for i in 400:
		brain.step(2.0, 0.0, 1.0 / 60.0)
		if brain.state == St.RECOVER:
			break
	return swings[0]


func test_it_is_light_enough():
	var triangles := 0
	for part: MeshInstance3D in boss.find_children("*", "MeshInstance3D", true, false):
		triangles += part.mesh.surface_get_array_index_len(0) / 3
	assert_lt(triangles, 40000)
