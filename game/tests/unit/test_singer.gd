extends GutTest
# O cantor sem boca, com o jogador de verdade.

const St := BossBrain.State

var world: Node3D
var player: Player
var boss: Singer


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
	player.position = Vector3(0, 0, 7)
	world.add_child(player)
	boss = load("res://bosses/types/singer.tscn").instantiate()
	world.add_child(boss)
	await wait_physics_frames(8)


func _force(id: StringName, phase := 1) -> float:
	boss.begin(player)
	boss.brain.phase = phase
	boss.brain.state = St.WALK
	for move in boss.data.moves:
		if move.id == id:
			boss.brain._start(move)
			return move.attack.windup_s
	return 0.0


func _laments() -> Array:
	return world.find_children("*", "Lament", true, false)


func test_the_lament_chases_the_player_and_hurts_once():
	var windup := _force(&"lament")
	var life := player.health.current
	await wait_seconds(windup + 0.1)
	assert_eq(_laments().size(), 1)
	player.global_position = Vector3(3, 0, 6)
	await wait_seconds(1.4)
	assert_almost_eq(life - player.health.current, LoadRules.absorbed(22.0, player.fighter.defense), 0.01)


func test_three_laments_in_the_second_part():
	await wait_seconds(_force(&"lament", 2) + 0.1)
	assert_eq(_laments().size(), 3)


func test_the_shout_throws_only_who_is_ahead():
	player.global_position = Vector3(0, 0, 3.5)
	var windup := _force(&"shout")
	await wait_seconds(windup + 0.2)
	assert_eq(player.fighter.state, Fighter.State.DOWN)


func test_the_hush_opens_where_the_player_is():
	await wait_seconds(_force(&"hush") + 0.15)
	assert_true(player.hushed)
	assert_lt(player.health.maximum - player.health.current, 0.01, "não machuca")


func test_everything_goes_quiet_when_he_dies_or_the_fight_restarts():
	await wait_seconds(_force(&"hush") + 0.15)
	boss.sleep()
	await wait_physics_frames(4)
	assert_false(player.hushed)
	await wait_seconds(_force(&"lament", 2) + 0.05)
	boss.hurtboxes[0].strike(Hit.new(9999.0, Vector3.FORWARD, true, player))
	await wait_physics_frames(3)
	assert_eq(_laments().size(), 0)


func test_dying_inside_the_hush_gives_the_voice_back():
	await wait_seconds(_force(&"hush") + 0.15)
	player.hurtbox.strike(Hit.new(9999.0, Vector3.BACK, true, null))
	boss.sleep()
	await wait_physics_frames(4)
	assert_false(player.hushed)


func test_he_is_light_enough():
	var triangles := 0
	for part: MeshInstance3D in boss.find_children("*", "MeshInstance3D", true, false):
		triangles += part.mesh.surface_get_array_index_len(0) / 3
	assert_lt(triangles, 36000)
