extends GutTest


func test_costs():
	assert_eq([1, 2, 3, 4].map(LevelRules.cost), [100, 112, 125, 140])


func test_the_cost_always_grows():
	for level in range(1, 160):
		assert_gt(LevelRules.cost(level + 1), LevelRules.cost(level))


func test_start_values_keep_todays_numbers():
	assert_eq(LevelRules.life(10), 100.0)
	assert_eq(LevelRules.stamina(10), 100.0)
	assert_eq(LevelRules.level(LevelRules.starting()), 1)


func test_each_point():
	assert_eq(LevelRules.life(11), 108.0)
	assert_eq(LevelRules.stamina(11), 104.0)


func test_points_after_30_are_worth_half():
	assert_eq(LevelRules.effective(30), 20.0)
	assert_eq(LevelRules.effective(31), 20.5)
	assert_eq(LevelRules.effective(50), 30.0)


func test_each_point_is_a_level():
	assert_eq(LevelRules.level({&"vigor": 12, &"endurance": 10, &"strength": 11, &"dexterity": 10}), 4)
