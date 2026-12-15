extends GutTest

var turns: AttackTurns
var a: Node
var b: Node


func before_each():
	turns = AttackTurns.new()
	a = autofree(Node.new())
	b = autofree(Node.new())


func test_only_one_attacks_at_a_time():
	assert_true(turns.ask(a))
	assert_true(turns.ask(a))
	assert_false(turns.ask(b))


func test_the_gap_between_turns():
	turns.ask(a)
	turns.release(a)
	assert_false(turns.ask(b))
	turns.tick(0.4)
	assert_false(turns.ask(b))
	turns.tick(0.11)
	assert_true(turns.ask(b))


func test_releasing_without_the_turn_changes_nothing():
	turns.ask(a)
	turns.release(b)
	assert_false(turns.ask(b))
	assert_true(turns.ask(a))


func test_a_freed_enemy_gives_the_turn_back():
	var gone := Node.new()
	turns.ask(gone)
	gone.free()
	turns.tick(0.01)
	turns.tick(0.51)
	assert_true(turns.ask(b))
