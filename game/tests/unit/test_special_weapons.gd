extends GutTest
# Lança e montante: alcance, largura, peso e o golpe próprio de cada uma.


func _weapon(id: StringName) -> WeaponData:
	return GearCatalog.find(id).weapon


func _covers(attack: AttackData, at: Vector3) -> bool:
	return SwingArea.covers(Vector3.ZERO, Vector3.BACK, at, 0.3, attack, 1.0, attack.from_right)


func test_the_spear_reaches_three_metres_narrow():
	var thrust := _weapon(&"spear").light[0]
	assert_true(_covers(thrust, Vector3(0, 0, 3.1)))
	assert_false(_covers(thrust, Vector3(1.6, 0, 1.6)), "estreita: do lado não pega")
	var sword := _weapon(&"sword").light[0]
	assert_false(_covers(sword, Vector3(0, 0, 3.1)))


func test_the_greatsword_sweeps_wide_and_slow():
	var sweep := _weapon(&"greatsword").light[0]
	assert_true(_covers(sweep, Vector3(2.0, 0, 0.3)), "pega do lado")
	var sword := _weapon(&"sword").light[0]
	assert_gt(sweep.windup_s + sweep.recover_s, sword.windup_s + sword.recover_s + 0.3)
	assert_gt(sweep.damage, sword.damage * 1.3)


func test_heavy_spear_lunges():
	var lunge := _weapon(&"spear").heavy
	assert_almost_eq(lunge.step_m, 3.0, 0.01)
	assert_almost_eq(lunge.damage, 60.0, 0.01)
	assert_almost_eq(lunge.damage_full, 80.0, 0.01)


func test_greatsword_heavy_shakes_the_ground():
	var weapon := _weapon(&"greatsword")
	assert_gt(weapon.heavy_shake, 0.0)
	assert_eq(_weapon(&"sword").heavy_shake, 0.0)


func test_new_weapons_scale_and_weigh():
	var start := LevelRules.starting()
	var dexterous := start.duplicate()
	dexterous[&"dexterity"] = 20
	var strong := start.duplicate()
	strong[&"strength"] = 20
	var spear := _weapon(&"spear").light[0]
	var great := _weapon(&"greatsword").light[0]
	assert_gt(spear.damage_for(dexterous), spear.damage_for(start) * 1.5)
	assert_gt(great.damage_for(strong), great.damage_for(start) * 1.5)
	assert_eq(GearCatalog.find(&"spear").weight, 4.5)
	assert_eq(GearCatalog.find(&"greatsword").weight, 9.0)


func test_every_new_pose_exists():
	for id in [&"spear", &"greatsword"]:
		var weapon := _weapon(id)
		for attack in weapon.light + [weapon.heavy]:
			assert_true(AttackPoses.POSES.has(attack.pose), attack.pose)
		assert_not_null(weapon.part)
