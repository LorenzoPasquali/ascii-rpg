extends GutTest

var progress: Progress
var draft: LevelDraft


func before_each():
	progress = Progress.new()
	progress.earn(230)
	draft = LevelDraft.new(progress)


func test_the_price_adds_up():
	assert_eq(draft.next_cost(), 100)
	assert_true(draft.add(&"vigor"))
	assert_true(draft.add(&"strength"))
	assert_eq(draft.total_cost(), 212)
	assert_eq(draft.next_cost(), 125)


func test_add_stops_when_the_money_ends():
	draft.add(&"vigor")
	draft.add(&"vigor")
	assert_false(draft.can_add(&"vigor"))
	assert_false(draft.add(&"vigor"))
	assert_eq(draft.value(&"vigor"), 12)


func test_add_stops_at_50():
	progress.earn(900_000_000)
	for i in 60:
		draft.add(&"dexterity")
	assert_eq(draft.value(&"dexterity"), 50)


func test_remove_never_goes_below_what_is_owned():
	progress.attributes[&"vigor"] = 14
	assert_false(draft.remove(&"vigor"))
	draft.add(&"vigor")
	assert_true(draft.remove(&"vigor"))
	assert_false(draft.remove(&"vigor"))
	assert_eq(draft.value(&"vigor"), 14)


func test_confirm_pays_once():
	draft.add(&"vigor")
	assert_true(draft.confirm())
	assert_false(draft.confirm())
	assert_eq(progress.money, 130)
	assert_eq(progress.attributes[&"vigor"], 11)
	assert_true(draft.is_empty())


func test_losing_the_money_before_confirming_pays_nothing():
	draft.add(&"vigor")
	progress.spend(200)
	assert_false(draft.confirm())
	assert_eq(progress.money, 30)
	assert_eq(progress.attributes[&"vigor"], 10)


func test_dropping_the_draft_changes_nothing():
	draft.add(&"vigor")
	draft = null
	assert_eq(progress.money, 230)
	assert_eq(progress.attributes, LevelRules.starting())
