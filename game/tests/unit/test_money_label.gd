extends GutTest


func test_the_number_climbs_until_the_right_value():
	var label: MoneyLabel = add_child_autofree(MoneyLabel.new())
	var progress := Progress.new()
	progress.money = 10
	label.watch(progress)
	assert_string_contains(label.text, "10")
	progress.earn(90)
	label._process(0.1)
	var shown := label.shown()
	assert_between(shown, 11, 99)
	for i in 120:
		label._process(1.0 / 60.0)
	assert_eq(label.shown(), 100)
	assert_string_contains(label.text, "100")


func test_watching_another_progress_forgets_the_first():
	var label: MoneyLabel = add_child_autofree(MoneyLabel.new())
	var old := Progress.new()
	label.watch(old)
	var fresh := Progress.new()
	fresh.money = 5
	label.watch(fresh)
	old.earn(70)
	for i in 120:
		label._process(1.0 / 60.0)
	assert_eq(label.shown(), 5)
