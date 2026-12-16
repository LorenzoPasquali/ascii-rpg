extends GutTest
# O sentinela: uma estátua até chegarem perto.

const St := EnemyBrain.State

var world: Node3D
var player: Player


func before_each():
	world = add_child_autofree(Node3D.new())
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(40, 1, 40)
	body.add_child(shape)
	body.position.y = -0.5
	world.add_child(body)
	player = load("res://player/player.tscn").instantiate()
	world.add_child(player)


func _sentinel(at: Vector3) -> Enemy:
	var made: Enemy = load("res://enemies/types/sentinel.tscn").instantiate()
	made.position = at
	world.add_child(made)
	return made


func _pose(enemy: Enemy) -> Array:
	return enemy.rig.find_children("*", "Node3D", true, false).map(func(n: Node3D) -> Transform3D: return n.transform)


func test_stands_like_a_statue_until_close():
	var guard := _sentinel(Vector3(0, 0, 9))
	await wait_physics_frames(5)
	var pose := _pose(guard)
	await wait_physics_frames(60)
	assert_eq(guard.brain.state, St.BURIED)
	assert_eq(_pose(guard), pose, "nem respira")
	player.global_position = Vector3(0, 0, 5.5)
	await wait_physics_frames(5)
	assert_eq(guard.brain.state, St.RISING)


func test_it_does_not_sink_and_blocks_the_way():
	var guard := _sentinel(Vector3(0, 0, 9))
	await wait_physics_frames(5)
	assert_eq(guard.rig.position.y, 0.0)
	assert_ne(guard.collision_layer, 0)
	assert_false(guard.can_be_locked())


func test_light_hits_do_not_stagger_it():
	var guard := _sentinel(Vector3(0, 0, 3))
	await wait_physics_frames(60)
	guard.hurtbox.strike(Hit.new(10.0, Vector3.BACK, false, player))
	assert_ne(guard.brain.state, St.STAGGER)
	guard.hurtbox.strike(Hit.new(10.0, Vector3.BACK, true, player))
	assert_eq(guard.brain.state, St.STAGGER)


func test_decor_statues_are_never_targets():
	var statue: Node3D = load("res://world/ruins/statue.tscn").instantiate()
	world.add_child(statue)
	assert_false(statue.is_in_group("lock_target"))
	assert_true(statue.is_in_group("ascii_character"), "mesmas letras do sentinela")
	assert_eq(statue.find_children("*", "Hurtbox", true, false).size(), 0)
	assert_gt(statue.find_children("*", "CollisionShape3D", true, false).size(), 0)


func test_the_statue_looks_like_the_sentinel():
	var statue: Node3D = load("res://world/ruins/statue.tscn").instantiate()
	world.add_child(statue)
	var guard := _sentinel(Vector3(0, 0, 12))
	await wait_physics_frames(5)
	for path in ["Torso", "Torso/Head", "Torso/ArmRight", "Torso/ArmLeft", "Hips/LegLeft"]:
		var a: Transform3D = statue.get_node("Body/" + path).transform
		var b: Transform3D = guard.rig.get_node("Body/" + path).transform
		assert_true(a.is_equal_approx(b) or a.origin.distance_to(b.origin) < 0.05 and a.basis.get_rotation_quaternion().angle_to(b.basis.get_rotation_quaternion()) < 0.12, path)
