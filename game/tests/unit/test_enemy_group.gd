extends GutTest


func test_the_group_comes_back_after_the_last_one_dies():
	var group: EnemyGroup = add_child_autofree(EnemyGroup.new())
	var scenes: Array[PackedScene] = [load("res://enemies/types/lost_2.tscn")]
	group.set_members(scenes, PackedVector3Array([Vector3.ZERO]))
	assert_eq(group.count(), 1)
	(group.get_child(0) as Enemy).hurtbox.strike(Hit.new(500.0, Vector3.BACK, false, null))
	await wait_seconds(EnemyBrain.DEAD_S + 0.4)
	assert_eq(group.count(), 0)
	await wait_seconds(EnemyGroup.RESPAWN_S + 0.2)
	assert_eq(group.count(), 1)
