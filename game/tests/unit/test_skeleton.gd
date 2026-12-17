extends GutTest
# O esqueleto: desmonta com golpe leve e volta uma vez.

const DT := 1.0 / 60.0
const St := EnemyBrain.State

var brain: EnemyBrain
var health: Health
var deaths := 0


func before_each():
	var data: EnemyData = load("res://enemies/types/skeleton.tres")
	health = Health.new(data.life)
	brain = EnemyBrain.new(data, health, RandomNumberGenerator.new())
	deaths = 0
	brain.died.connect(func() -> void: deaths += 1)
	_go(1.0)


func _go(seconds: float) -> void:
	for i in roundi(seconds / DT):
		brain.step(true, 5.0, 0.0, false, DT)


func _hit(damage: float, heavy := false) -> bool:
	return brain.receive(Hit.new(damage, Vector3.BACK, heavy, null))


func test_a_light_kill_only_takes_it_apart():
	_hit(999.0)
	assert_eq(brain.state, St.COLLAPSED)
	assert_eq(deaths, 0)
	assert_false(brain.is_attacking())
	_go(EnemyBrain.COLLAPSE_S + EnemyBrain.RISE_S + 0.1)
	assert_almost_eq(health.current, health.maximum * 0.5, 0.01)
	assert_true(brain.is_hunting())


func test_it_comes_back_only_once():
	_hit(999.0)
	_go(EnemyBrain.COLLAPSE_S + EnemyBrain.RISE_S + 0.1)
	_hit(999.0)
	assert_eq(brain.state, St.DEAD)
	assert_eq(deaths, 1, "paga uma vez só")


func test_heavy_blows_end_it_at_once():
	_hit(999.0, true)
	assert_eq(brain.state, St.DEAD)


func test_any_blow_on_the_fallen_bones_ends_it():
	_hit(999.0)
	_go(1.0)
	_hit(1.0)
	assert_eq(brain.state, St.DEAD)
	assert_eq(deaths, 1)


func test_others_do_not_come_back():
	var data: EnemyData = load("res://enemies/types/lost_1.tres")
	var common := EnemyBrain.new(data, Health.new(data.life), RandomNumberGenerator.new())
	common.receive(Hit.new(999.0, Vector3.BACK, false, null))
	assert_eq(common.state, St.DEAD)


func test_the_scythe_sweeps_wide():
	var scythe := GearCatalog.find(&"scythe").weapon
	var light := scythe.light[0]
	assert_true(SwingArea.covers(Vector3.ZERO, Vector3.BACK, Vector3(2.4, 0, -0.1), 0.3, light, 1.0, light.from_right))
	assert_almost_eq(light.damage, 38.0, 0.01)
	assert_eq(GearCatalog.find(&"scythe").weight, 6.0)
