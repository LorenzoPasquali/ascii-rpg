extends GutTest

const DT := 1.0 / 60.0
var button: AttackButton


func before_each():
	button = AttackButton.new()


func test_a_click_shorter_than_a_frame_still_counts():
	button.update(true, false, DT)
	assert_true(button.wants())
	assert_false(button.held)


func test_an_early_click_expires():
	button.update(true, false, DT)
	for i in 13:
		button.update(false, false, DT)
	assert_false(button.wants())


func test_consuming_forgets_the_click_but_not_the_finger():
	button.update(true, true, DT)
	button.consume()
	assert_false(button.wants())
	assert_true(button.held)


func test_reset_releases_everything():
	button.update(true, true, DT)
	button.reset()
	assert_false(button.wants() or button.held)
