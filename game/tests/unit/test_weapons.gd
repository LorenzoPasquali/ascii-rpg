extends GutTest

const DIR := "res://combat/weapons/"


func test_every_weapon_file_is_complete():
	var count := 0
	for file in DirAccess.get_files_at(DIR):
		if not file.ends_with(".tres"):
			continue
		count += 1
		var weapon: WeaponData = load(DIR + file)
		if weapon.blocks:
			assert_gt(weapon.block_arc_deg, 0.0, file)
			continue
		assert_eq(weapon.light.size(), 2, file)
		assert_not_null(weapon.heavy, file)
		for attack: AttackData in weapon.light + [weapon.heavy]:
			for value in ["windup_s", "active_s", "recover_s", "damage", "stamina_cost", "reach_m", "arc_deg", "step_m", "freeze_s"]:
				assert_gt(attack.get(value), 0.0, "%s: %s" % [file, value])
			assert_ne(attack.pose, &"", file)
		assert_gt(weapon.heavy.charge_max_s, weapon.heavy.charge_min_s, file)
		assert_gt(weapon.heavy.damage_full, weapon.heavy.damage, file)
	assert_eq(count, 7)


func test_the_first_sword_matches_the_plan():
	var sword: WeaponData = load(DIR + "rusty_sword.tres")
	assert_eq([sword.light[0].damage, sword.light[1].damage, sword.heavy.damage], [20.0, 22.0, 45.0])
	assert_almost_eq(sword.light[0].reach_m, 2.0, 0.001)
	assert_almost_eq(sword.heavy.reach_m, 2.2, 0.001)


func test_the_found_sword_is_better_than_the_rusty_one():
	var rusty: WeaponData = load(DIR + "rusty_sword.tres")
	var sword: WeaponData = load(DIR + "sword.tres")
	for i in 2:
		assert_gt(sword.light[i].damage, rusty.light[i].damage)
		assert_gt(sword.light[i].reach_m, rusty.light[i].reach_m)
	assert_gt(sword.heavy.damage_full, rusty.heavy.damage_full)
	assert_gt(sword.trail_to_m, rusty.trail_to_m)


func test_the_other_hand_mirrors_the_blade_side():
	var sword: WeaponData = load(DIR + "sword.tres")
	assert_eq(sword.for_hand(Fighter.Hand.RIGHT), sword)
	var left := sword.for_hand(Fighter.Hand.LEFT)
	assert_eq(left, sword.for_hand(Fighter.Hand.LEFT))
	assert_eq(left.light.size(), 2)
	for i in 2:
		assert_ne(left.light[i].from_right, sword.light[i].from_right)
		assert_eq(left.light[i].damage, sword.light[i].damage)
	var claw: WeaponData = load(DIR + "claw.tres")
	assert_eq(claw.for_hand(Fighter.Hand.LEFT), claw)
