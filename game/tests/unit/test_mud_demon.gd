extends GutTest
# O demônio da lama, no poço, com o jogador de verdade.

const St := BossBrain.State

var world: Node3D
var player: Player
var boss: MudDemon


func before_each():
	world = add_child_autofree(Node3D.new())
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(60, 1, 60)
	body.add_child(shape)
	body.position.y = -0.5
	world.add_child(body)
	player = load("res://player/player.tscn").instantiate()
	player.position = Vector3(0, 0, 6)
	world.add_child(player)
	boss = load("res://bosses/types/mud_demon.tscn").instantiate()
	world.add_child(boss)
	await wait_physics_frames(5)


func _move(id: StringName) -> BossMove:
	for move in boss.data.moves:
		if move.id == id:
			return move
	return null


## Força um golpe e espera passar o aviso.
func _force(id: StringName) -> void:
	boss.begin(player)
	boss.brain.state = St.WALK
	boss.brain._start(_move(id))


func test_the_arm_rises_where_the_ripples_were():
	_force(&"ground_arm")
	await wait_physics_frames(3)
	var strikes := boss.strikes()
	assert_eq(strikes.size(), 1)
	assert_lt(strikes[0].global_position.distance_to(player.global_position), 0.6)
	var at := strikes[0].global_position
	player.global_position = at + Vector3(4, 0, 0)
	var life := player.health.current
	await wait_seconds(_move(&"ground_arm").attack.windup_s + 0.4)
	assert_eq(player.health.current, life, "saiu das ondas a tempo")


func test_standing_on_the_ripples_hurts():
	_force(&"ground_arm")
	var life := player.health.current
	await wait_seconds(_move(&"ground_arm").attack.windup_s + 0.4)
	assert_lt(player.health.current, life)


func test_the_dive_moves_it_inside_the_pool():
	var before := boss.global_position
	_force(&"dive")
	await wait_seconds(_move(&"dive").attack.windup_s + 0.3)
	assert_false(boss.can_be_locked(), "embaixo da lama")
	await wait_seconds(_move(&"dive").attack.active_s + 0.3)
	assert_true(boss.can_be_locked())
	assert_gt(boss.global_position.distance_to(before), 2.5)
	assert_lt(boss.global_position.distance_to(boss.home()), boss.pool_m + 0.01)


func test_mist_blinds_and_hurts_inside_only():
	player.global_position = Vector3(0, 0, 5)
	_force(&"mist")
	await wait_seconds(_move(&"mist").attack.windup_s + 0.3)
	var clouds := boss.clouds()
	assert_eq(clouds.size(), 1)
	assert_true(clouds[0].covers(player.global_position))
	var life := player.health.current
	await wait_seconds(1.0)
	assert_lt(player.health.current, life)
	assert_gt(player.blind_s, 0.0)
	player.global_position = clouds[0].global_position + Vector3(MistCloud.RADIUS_M + 2.0, 0, 0)
	life = player.health.current
	await wait_seconds(1.0)
	assert_eq(player.health.current, life)


func test_it_never_leaves_the_pool():
	boss.begin(player)
	player.global_position = Vector3(0, 0, 25)
	await wait_seconds(4.0)
	assert_lt(boss.global_position.distance_to(boss.home()), boss.pool_m + 0.01)


func test_phase_two_uses_two_arms():
	boss.begin(player)
	boss.brain.phase = 2
	boss.brain.state = St.WALK
	boss.brain._start(_move(&"ground_arm"))
	await wait_physics_frames(3)
	assert_eq(boss.strikes().size(), 2)


func test_it_is_light_enough():
	var triangles := 0
	for part: MeshInstance3D in boss.find_children("*", "MeshInstance3D", true, false):
		if part.mesh is ArrayMesh:
			triangles += part.mesh.surface_get_array_index_len(0) / 3
		elif part.mesh != null:
			triangles += 200
	assert_lt(triangles, 30000)
