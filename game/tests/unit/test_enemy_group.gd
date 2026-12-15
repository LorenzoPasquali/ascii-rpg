extends GutTest

var group: EnemyGroup


func _fill(type: String) -> Enemy:
	group = add_child_autofree(EnemyGroup.new())
	var scenes: Array[PackedScene] = [load("res://enemies/types/%s.tscn" % type)]
	group.set_members(scenes, PackedVector3Array([Vector3.ZERO]))
	return group.get_child(0)


func test_the_dead_stay_dead_until_the_group_is_reset():
	var enemy := _fill("lost_2")
	assert_eq(group.count(), 1)
	enemy.hurtbox.strike(Hit.new(500.0, Vector3.BACK, false, null))
	await wait_seconds(EnemyBrain.DEAD_S + 0.4)
	assert_eq(group.count(), 0)
	await wait_seconds(4.5)
	assert_eq(group.count(), 0)
	group.reset()
	assert_eq(group.count(), 1)


func test_each_type_pays_its_value_once():
	for pair in [["lost_1", 30], ["lost_2", 25], ["lost_3", 90]]:
		var enemy := _fill(pair[0])
		var paid: Array[int] = []
		group.killed.connect(func(who: Enemy) -> void: paid.append(who.data.money))
		for i in 3:
			enemy.hurtbox.strike(Hit.new(500.0, Vector3.BACK, true, null))
		assert_eq(paid, [pair[1]] as Array[int], pair[0])


func test_resetting_pays_nothing():
	_fill("lost_1")
	var paid := [0]
	group.killed.connect(func(_who: Enemy) -> void: paid[0] += 1)
	group.reset()
	await wait_physics_frames(3)
	assert_eq(paid[0], 0)
