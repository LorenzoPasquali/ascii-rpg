extends GutTest

var pile: DroppedMoney


func before_each():
	pile = add_child_autofree(load("res://world/interact/dropped_money.tscn").instantiate())


func test_starts_empty_and_out_of_the_way():
	assert_false(pile.visible)
	assert_false(pile.can_interact())


func test_place_shows_it_where_it_fell():
	pile.place(30, Vector3(1, 0, 2))
	assert_true(pile.visible)
	assert_true(pile.can_interact())
	assert_eq(pile.global_position, Vector3(1, 0, 2))


func test_nothing_dropped_hides_the_old_pile():
	pile.place(30, Vector3(1, 0, 2))
	pile.place(0, Vector3.ZERO)
	assert_false(pile.visible)
	assert_false(pile.can_interact())


func test_taking_it_works_once():
	var taken := [0]
	pile.taken.connect(func() -> void: taken[0] += 1)
	pile.place(30, Vector3.ZERO)
	pile.interact(null)
	pile.interact(null)
	assert_eq(taken[0], 1)
	assert_false(pile.can_interact())
