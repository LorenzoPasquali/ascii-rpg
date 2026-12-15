extends GutTest


func test_bar_text():
	assert_eq(StaminaBar.format_bar(1.0, 4), "▓▓▓▓")
	assert_eq(StaminaBar.format_bar(0.5, 4), "▓▓░░")
	assert_eq(StaminaBar.format_bar(0.0, 4), "░░░░")


func test_any_stamina_left_shows_at_least_one_block():
	assert_eq(StaminaBar.format_bar(0.01, 4), "▓░░░")


func test_follows_the_stamina():
	var bar: StaminaBar = add_child_autofree(StaminaBar.new())
	var stamina := Stamina.new(100.0, 30.0, 0.8)
	bar.watch(stamina)
	assert_eq(bar.text, "▓".repeat(20))
	stamina.try_spend(50.0)
	assert_eq(bar.text, "▓".repeat(10) + "░".repeat(10))
