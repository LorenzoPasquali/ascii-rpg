extends GutTest

var bar: EnemyLifeBar
var health: Health


func before_each():
	bar = load("res://enemies/enemy_life_bar.tscn").instantiate()
	add_child_autofree(bar)
	bar.set_process(false)
	health = Health.new(60.0)
	bar.watch(health)


func test_hidden_until_the_first_damage():
	assert_false(bar.visible)
	health.take(30.0)
	assert_true(bar.visible)
	assert_eq(bar.text, TextBar.format_bar(0.5, EnemyLifeBar.WIDTH, 1.0))
	bar._process(0.6)
	assert_eq(bar.text, TextBar.format_bar(0.5, EnemyLifeBar.WIDTH, 0.5))


func test_hides_after_four_seconds():
	health.take(10.0)
	bar._process(3.9)
	assert_true(bar.visible)
	bar._process(0.2)
	assert_false(bar.visible)


func test_disappears_with_the_dead():
	health.take(100.0)
	bar._process(0.6)
	assert_false(bar.visible)


func test_healing_at_home_shows_nothing():
	health.take(10.0)
	bar._process(5.0)
	health.refill()
	assert_false(bar.visible)
