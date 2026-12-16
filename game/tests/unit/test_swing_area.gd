extends GutTest

const CHEST := Vector3(0, 0.9, 0)

var attack: AttackData
var world: Node3D
var swing: SwingArea


func before_each():
	attack = load("res://combat/weapons/rusty_sword.tres").light[0]
	world = add_child_autofree(Node3D.new())
	swing = SwingArea.new()
	swing.begin()


func _covers(at: Vector3, progress := 1.0, radius := 0.3) -> bool:
	return SwingArea.covers(Vector3.ZERO, Vector3.BACK, at, radius, attack, progress, true)


func _target(at: Vector3) -> Hurtbox:
	var box := Hurtbox.new()
	box.collision_layer = 4
	box.position = at + CHEST
	world.add_child(box)
	return box


func _sweep(progress := 1.0) -> Array[Hurtbox]:
	return swing.sweep(world.get_world_3d().direct_space_state, CHEST, Vector3.BACK, attack, progress, true, 4)


func test_hits_in_front_within_reach():
	assert_true(_covers(Vector3(0, 0, 1.8)))


func test_misses_behind_and_beyond_reach():
	assert_false(_covers(Vector3(0, 0, -1.2)))
	assert_false(_covers(Vector3(0, 0, 2.6)))


func test_the_target_radius_counts():
	assert_true(_covers(Vector3(0, 0, 2.2)))
	assert_false(_covers(Vector3(0, 0, 2.2), 1.0, 0.1))


func test_the_far_side_is_hit_only_at_the_end_of_the_swing():
	# Da direita (-X) para a esquerda (+X).
	assert_true(_covers(Vector3(-1.2, 0, 1.0), 0.2))
	assert_false(_covers(Vector3(1.2, 0, 1.0), 0.2))
	assert_true(_covers(Vector3(1.2, 0, 1.0), 1.0))


func test_a_target_on_a_high_ledge_is_safe():
	assert_false(_covers(Vector3(0, 2.0, 1.2)))


func test_each_target_is_hit_once_per_swing():
	var box := _target(Vector3(0, 0, 1.5))
	await wait_physics_frames(2)
	assert_eq(_sweep(), [box] as Array[Hurtbox])
	assert_eq(_sweep().size(), 0)
	swing.begin()
	assert_eq(_sweep().size(), 1)


func test_two_targets_are_both_hit():
	_target(Vector3(0.5, 0, 1.2))
	_target(Vector3(-0.5, 0, 1.2))
	await wait_physics_frames(2)
	assert_eq(_sweep().size(), 2)


func test_walls_stop_the_blade():
	_target(Vector3(0, 0, 1.6))
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(3, 3, 0.2)
	wall.add_child(shape)
	wall.position = Vector3(0, 1, 0.8)
	world.add_child(wall)
	await wait_physics_frames(2)
	assert_eq(_sweep().size(), 0)


func test_a_spin_only_hits_where_the_tail_is_now():
	var spin := AttackData.new()
	spin.reach_m = 5.5
	spin.arc_deg = 360.0
	spin.width_deg = 70.0
	var front := Vector3(0, 0, 4)
	assert_false(SwingArea.covers(Vector3.ZERO, Vector3.BACK, front, 0.3, spin, 0.3, true))
	assert_true(SwingArea.covers(Vector3.ZERO, Vector3.BACK, front, 0.3, spin, 0.55, true))
	assert_false(SwingArea.covers(Vector3.ZERO, Vector3.BACK, front, 0.3, spin, 0.9, true), "já passou")


func test_a_body_in_many_parts_is_hit_once_and_on_the_head():
	var owner_body := Node3D.new()
	world.add_child(owner_body)
	var chest := _target(Vector3(0, 0, 1.2))
	var head := _target(Vector3(0.3, 0, 1.4))
	for box: Hurtbox in [chest, head]:
		box.body = owner_body
	head.part = &"head"
	await wait_physics_frames(2)
	assert_eq(_sweep(), [head] as Array[Hurtbox])
	assert_eq(_sweep().size(), 0)
