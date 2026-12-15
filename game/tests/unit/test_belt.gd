extends GutTest

var progress: Progress
var belt: Belt


func before_each():
	progress = Progress.new()
	belt = Belt.new(progress, [load("res://items/types/heal_flask.tres"), load("res://items/types/stamina_potion.tres")] as Array[ItemData])


func test_starts_with_three_doses_and_two_potions():
	assert_eq([belt.count(0), belt.count(1)], [3, 2])


func test_spending_stops_at_zero_and_is_kept_in_the_progress():
	for i in 3:
		assert_true(belt.spend(0))
	assert_false(belt.spend(0))
	assert_eq(belt.count(0), 0)
	assert_eq(Belt.new(progress, belt.items).count(0), 0)


func test_rest_refills_the_flask_but_not_the_potion():
	belt.spend(0)
	belt.spend(1)
	belt.refill()
	assert_eq([belt.count(0), belt.count(1)], [3, 1])


func test_a_strange_count_in_the_file_is_limited():
	progress.counts = {&"heal_flask": 900}
	assert_eq(belt.count(0), 3)


func test_an_empty_slot_is_harmless():
	assert_null(belt.item(5))
	assert_eq(belt.count(5), 0)
	assert_false(belt.spend(5))
