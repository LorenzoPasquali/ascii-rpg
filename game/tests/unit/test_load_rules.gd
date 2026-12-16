extends GutTest
# Carga e defesa: só contas.

const B := LoadRules.Band


func test_capacity_grows_with_endurance():
	assert_eq(LoadRules.capacity(10), 40.0)
	assert_eq(LoadRules.capacity(20), 55.0)
	assert_eq(LoadRules.capacity(5), 40.0, "nunca abaixo do começo")


func test_bands_cut_at_30_70_100():
	assert_eq(LoadRules.band(12.0, 40.0), B.LIGHT)
	assert_eq(LoadRules.band(12.1, 40.0), B.MEDIUM)
	assert_eq(LoadRules.band(28.0, 40.0), B.MEDIUM)
	assert_eq(LoadRules.band(28.1, 40.0), B.HEAVY)
	assert_eq(LoadRules.band(40.0, 40.0), B.HEAVY)
	assert_eq(LoadRules.band(40.1, 40.0), B.OVER)


func test_defense_takes_its_share():
	assert_almost_eq(LoadRules.absorbed(30.0, 34.0), 19.8, 0.001)
	assert_eq(LoadRules.absorbed(30.0, 0.0), 30.0)
	assert_almost_eq(LoadRules.absorbed(30.0, 150.0), 30.0 * (1.0 - LoadRules.MAX_DEFENSE / 100.0), 0.001)


func test_the_old_gear_has_weight_and_slot():
	assert_eq(GearCatalog.find(&"sword").weight, 3.5)
	assert_eq(GearCatalog.find(&"shield").weight, 5.0)
	assert_eq(GearCatalog.find(&"claw").weight, 0.0)
	assert_eq(GearCatalog.find(&"rusty_sword").slot, &"hand")
