extends GutTest


func test_bar_text():
	assert_eq(TextBar.format_bar(1.0, 4), "▓▓▓▓")
	assert_eq(TextBar.format_bar(0.5, 4), "▓▓░░")
	assert_eq(TextBar.format_bar(0.0, 4), "░░░░")


func test_any_stamina_left_shows_at_least_one_block():
	assert_eq(TextBar.format_bar(0.01, 4), "▓░░░")


func test_follows_the_stamina():
	var bar: TextBar = add_child_autofree(TextBar.new())
	var stamina := Stamina.new(100.0, 30.0, 0.8)
	bar.watch(stamina)
	assert_eq(bar.text, "▓".repeat(20))
	stamina.try_spend(50.0)
	assert_eq(bar.text, "▓".repeat(10) + "░".repeat(10))


func test_the_lost_piece_fades_after_a_moment():
	var bar: TextBar = add_child_autofree(TextBar.new())
	bar.lost_s = 0.1
	var health := Health.new(100.0)
	bar.watch(health)
	health.take(50.0)
	assert_eq(bar.text, "▓".repeat(10) + "▒".repeat(10))
	await wait_seconds(0.8)
	assert_eq(bar.text, "▓".repeat(10) + "░".repeat(10))


func test_healing_shows_at_once():
	var bar: TextBar = add_child_autofree(TextBar.new())
	bar.lost_s = 0.5
	var health := Health.new(100.0)
	bar.watch(health)
	health.take(50.0)
	health.refill()
	assert_eq(bar.text, "▓".repeat(20))


func test_the_bar_grows_with_the_maximum():
	var bar: TextBar = add_child_autofree(TextBar.new())
	var health := Health.new(100.0)
	bar.watch(health)
	health.set_maximum(LevelRules.life(11))
	assert_eq(bar.text, "▓".repeat(21))
	health.set_maximum(LevelRules.life(50))
	assert_eq(bar.text, "▓".repeat(44))
