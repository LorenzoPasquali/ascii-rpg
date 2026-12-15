extends GutTest

const DT := 1.0 / 60.0
const TYPES := ["lost_1", "lost_2", "lost_3"]


func _enemy(type: String) -> Enemy:
	var enemy: Enemy = load("res://enemies/types/%s.tscn" % type).instantiate()
	add_child_autofree(enemy)
	enemy.set_physics_process(false)
	return enemy


func test_feet_touch_the_ground():
	for type: String in TYPES:
		var enemy := _enemy(type)
		var lowest := INF
		var highest_low := -INF
		for i in 240:
			enemy.animator.advance(enemy.brain, Vector3.BACK * enemy.data.chase_mps, Vector3.BACK, DT)
			if i < 60:
				continue
			var low := INF
			for leg: Node3D in [enemy.animator.leg_left, enemy.animator.leg_right]:
				low = minf(low, (leg.get_node("Shin") as Node3D).to_global(Vector3(0, -enemy.animator.shin_m, 0)).y)
			lowest = minf(lowest, low)
			highest_low = maxf(highest_low, low)
		assert_gt(lowest, -0.12, type)
		# Correndo há um instante no ar, mas nunca flutua.
		assert_lt(highest_low, 0.3, type)


func test_poses_join_without_a_jump():
	var St := EnemyBrain.State
	for pose: StringName in EnemyPoses.POSES:
		for pair: Array in [[St.WINDUP, St.ACTIVE], [St.ACTIVE, St.RECOVER]]:
			var before := EnemyPoses.at(pose, pair[0], 1.0)
			var after := EnemyPoses.at(pose, pair[1], 0.0)
			for key: StringName in EnemyPoses.KEYS:
				var jump: Variant = after[key] - before[key]
				assert_lt(absf(jump) if jump is float else jump.length(), 0.05, "%s %s" % [pose, key])


func test_the_warning_glow_grows_until_the_blow():
	var enemy := _enemy("lost_1")
	var before := 0.0
	var seen := 0
	for i in 400:
		enemy.brain.step(true, 1.0, 0.0, true, DT)
		enemy.animator.advance(enemy.brain, Vector3.ZERO, Vector3.BACK, DT)
		if enemy.brain.state == EnemyBrain.State.WINDUP:
			assert_gte(enemy.animator.glow.light_energy, before)
			before = enemy.animator.glow.light_energy
			seen += 1
		elif seen > 0:
			break
	assert_gt(seen, 30)
	assert_gt(before, EnemyAnimator.GLOW_ENERGY * 0.9)


func test_the_body_disappears_after_dissolving():
	var enemy := _enemy("lost_2")
	enemy.set_physics_process(true)
	var gone := [0]
	enemy.gone.connect(func() -> void: gone[0] += 1)
	enemy.hurtbox.strike(Hit.new(500.0, Vector3.BACK, false, null))
	await wait_seconds(EnemyBrain.DEAD_S * 0.85)
	assert_true(enemy.animator.letters.has_risen())
	await wait_seconds(EnemyBrain.DEAD_S * 0.15 + 0.2)
	assert_eq(gone[0], 1)
	assert_false(is_instance_valid(enemy))
