extends GutTest
# As magias no mundo, com corpos de verdade.

var world: Node3D
var player: Player


func before_each():
	world = add_child_autofree(Node3D.new())
	_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	player = load("res://player/player.tscn").instantiate()
	world.add_child(player)
	player.progress.altars = [&"boss_0", &"boss_catacombs"] as Array[StringName]
	player.abilities.second_hand = true


func after_each():
	Input.action_release("use_spell")


func _box(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	world.add_child(body)


func _enemy(at: Vector3) -> Enemy:
	var made: Enemy = load("res://enemies/types/lost_3.tscn").instantiate()
	made.position = at
	world.add_child(made)
	return made


func _cast(id: StringName) -> void:
	player.facing = Vector3.BACK
	assert_true(player.fighter.use_power(PowerCatalog.find(id)))


func test_the_key_casts_the_chosen_spell_only_with_the_voice():
	await wait_physics_frames(10)
	player.progress.altars = [&"boss_0"] as Array[StringName]
	Input.action_press("use_spell")
	await wait_physics_frames(2)
	Input.action_release("use_spell")
	assert_eq(player.fighter.state, Fighter.State.FREE)
	player.progress.altars.append(&"boss_catacombs")
	player.progress.choose_spell(&"hush")
	await wait_physics_frames(2)
	Input.action_press("use_spell")
	await wait_physics_frames(2)
	assert_eq(player.fighter.power.id, &"hush")


func test_the_shout_hits_the_cone_and_not_behind():
	var ahead := _enemy(Vector3(1, 0, 3))
	var behind := _enemy(Vector3(0, 0, -3))
	await wait_physics_frames(8)
	_cast(&"shout")
	await wait_seconds(0.6)
	assert_almost_eq(ahead.health.maximum - ahead.health.current, 30.0, 0.01)
	assert_eq(behind.health.current, behind.health.maximum)


func test_the_lament_turns_after_its_target_and_hits_once():
	var enemy := _enemy(Vector3(3, 0, 7))
	await wait_physics_frames(8)
	_cast(&"lament")
	await wait_seconds(2.0)
	assert_almost_eq(enemy.health.maximum - enemy.health.current, 45.0, 0.01)


func test_the_lament_dies_on_walls():
	_box(Vector3(6, 4, 0.5), Vector3(0, 2, 3))
	var enemy := _enemy(Vector3(0, 0, 6))
	await wait_physics_frames(8)
	_cast(&"lament")
	await wait_seconds(2.5)
	assert_eq(enemy.health.current, enemy.health.maximum)
	assert_eq(world.find_children("*", "Lament", true, false).size(), 0)


func test_the_lament_survives_losing_its_target():
	var enemy := _enemy(Vector3(0, 0, 9))
	await wait_physics_frames(8)
	var flying := Lament.open(player, Vector3.BACK, enemy, 10.0, 14.0, false)
	await wait_physics_frames(5)
	enemy.free()
	await wait_physics_frames(10)
	assert_gt(flying.global_position.z, 1.5)
	await wait_seconds(2.2)
	assert_false(is_instance_valid(flying))


func test_the_hush_halves_the_time_of_enemies_inside():
	var inside := _enemy(Vector3(0, 0, 2))
	var outside := _enemy(Vector3(0, 0, 9))
	await wait_physics_frames(5)
	HushZone.open(player, Vector3.ZERO, false)
	await wait_physics_frames(3)
	assert_eq(inside._tempo, HushZone.ENEMY_TEMPO)
	assert_eq(outside._tempo, 1.0)
	assert_false(player.hushed, "o próprio silêncio não o cala")


func test_the_boss_hush_slows_and_silences_the_player_until_it_ends():
	await wait_physics_frames(8)
	var zone := HushZone.open(player, Vector3.ZERO, true)
	await wait_physics_frames(3)
	assert_true(player.hushed)
	Input.action_press("use_spell")
	await wait_physics_frames(2)
	Input.action_release("use_spell")
	assert_eq(player.fighter.state, Fighter.State.FREE)
	player.global_position = Vector3(8, 0, 0)
	await wait_physics_frames(3)
	assert_false(player.hushed)
	player.global_position = Vector3.ZERO
	await wait_seconds(HushZone.LIFE_S + 1.3)
	assert_false(player.hushed)
	assert_false(is_instance_valid(zone))


func test_two_triggers_together():
	var combo := PadCombo.new()
	assert_false(combo.pressed(true, false, 0.016))
	assert_true(combo.pressed(true, true, 0.016))
	assert_false(combo.pressed(true, true, 0.016), "segurar não repete")
	combo.pressed(false, false, 0.016)
	for i in 12:
		combo.pressed(true, false, 0.016)
	assert_false(combo.pressed(true, true, 0.016), "tarde demais")
