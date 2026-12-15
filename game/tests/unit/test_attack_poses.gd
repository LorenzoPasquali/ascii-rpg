extends GutTest

const ACTIVE := Fighter.State.ACTIVE


func test_the_blade_crosses_the_front_during_the_swing():
	for pose: StringName in [&"slash_in", &"slash_out"]:
		var start: Vector2 = AttackPoses.at(pose, ACTIVE, 0.0, 0.0)[&"blade"]
		var end: Vector2 = AttackPoses.at(pose, ACTIVE, 1.0, 0.0)[&"blade"]
		assert_lt(start.y * end.y, 0.0, pose)


func test_poses_join_without_a_jump():
	for pose: StringName in AttackPoses.POSES:
		for charge: float in [0.0, 1.0]:
			_same(AttackPoses.at(pose, Fighter.State.CHARGE, 1.0, charge), AttackPoses.at(pose, ACTIVE, 0.0, charge), pose)
		_same(AttackPoses.at(pose, Fighter.State.WINDUP, 1.0, 0.0), AttackPoses.at(pose, ACTIVE, 0.0, 0.0), pose)
		_same(AttackPoses.at(pose, ACTIVE, 1.0, 1.0), AttackPoses.at(pose, Fighter.State.RECOVER, 0.0, 1.0), pose)
		assert_almost_eq(AttackPoses.at(pose, Fighter.State.RECOVER, 1.0, 0.0)[&"weight"], 0.0, 0.001)


func _same(a: Dictionary, b: Dictionary, pose: StringName) -> void:
	for key: StringName in AttackPoses.KEYS:
		assert_almost_eq(a[key], b[key], a[key] * 0.0 + _tiny(a[key]), "%s %s" % [pose, key])


func _tiny(value: Variant) -> Variant:
	if value is Vector3:
		return Vector3.ONE * 0.05
	return Vector2.ONE * 0.05 if value is Vector2 else 0.05


func test_heavy_leaves_the_shoulder_and_ends_across_the_body():
	var armed := AttackPoses.at(&"overhead", ACTIVE, 0.0, 0.0)
	var done := AttackPoses.at(&"overhead", ACTIVE, 1.0, 0.0)
	var back := Basis.from_euler(Vector3(armed[&"blade"].x, armed[&"blade"].y, 0.0)).z
	assert_lt(back.z, -0.5, "armada, a lâmina vai para trás do ombro")
	assert_lt(armed[&"torso"].y, -0.4, "o tronco torce para trás")
	assert_gt(done[&"torso"].y, 0.4, "e solta no corte")
	assert_gt(done[&"stance"], armed[&"stance"] + 0.15, "com um passo à frente")


func test_mixing_with_a_hand_target_goes_there_little_by_little():
	var light := AttackPoses.at(&"slash_in", Fighter.State.WINDUP, 1.0, 0.0)
	var heavy := AttackPoses.at(&"overhead", Fighter.State.WINDUP, 1.0, 0.0)
	var half := AttackPoses.mixed(light, heavy, 0.5)
	assert_almost_eq(half[&"reach"], 0.5, 0.001)
	assert_eq(half[&"hand"], heavy[&"hand"])
	assert_eq(half[&"shoulder"], light[&"shoulder"])
