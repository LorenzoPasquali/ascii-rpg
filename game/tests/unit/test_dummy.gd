extends GutTest

var dummy: TrainingDummy


func before_each():
	dummy = add_child_autofree(load("res://world/training/dummy.tscn").instantiate())


func _strike(damage: float, heavy := false) -> void:
	dummy.hurtbox.strike(Hit.new(damage, Vector3.RIGHT, heavy, null))


func test_a_hit_removes_life_and_tilts_away():
	_strike(20.0)
	assert_eq(dummy.health.current, 100.0)
	await wait_physics_frames(8)
	assert_gt(dummy.pivot.basis.y.x, 0.05)


func test_it_returns_upright():
	_strike(20.0, true)
	await wait_physics_frames(120)
	assert_almost_eq(dummy.pivot.basis.y, Vector3.UP, Vector3.ONE * 0.02)


func test_it_falls_and_comes_back_full():
	_strike(500.0)
	await wait_physics_frames(40)
	assert_gt(dummy.pivot.basis.y.x, 0.9)
	assert_false(dummy.can_be_locked())
	assert_eq(dummy.hurtbox.collision_layer, 0)
	await wait_physics_frames(200)
	assert_true(dummy.can_be_locked())
	assert_eq(dummy.health.current, TrainingDummy.LIFE)
	assert_eq(dummy.hurtbox.collision_layer, 4)
