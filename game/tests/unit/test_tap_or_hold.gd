extends GutTest

const TICK := 1.0 / 60.0

var key: TapOrHold
var frame := 0
## Algum passo do último quadro avisou o toque?
var tapped := false


func before_each():
	key = TapOrHold.new()
	frame = 0


## Um quadro da tela com `ticks` passos de física: mais de um = engasgo.
func _frame(ticks := 1, pressed := false, released := false) -> void:
	frame += 1
	tapped = false
	for i in ticks:
		key.update(pressed and i == 0, released and i == 0, TICK, frame)
		tapped = tapped or key.tapped


func test_short_press_is_a_tap_on_release():
	_frame(1, true)
	assert_false(tapped)
	for i in 6:
		_frame()
	_frame(1, false, true)
	assert_true(tapped)
	_frame()
	assert_false(tapped)


func test_long_press_holds_and_is_not_a_tap():
	_frame(1, true)
	for i in 13:
		_frame()
	assert_true(key.holding)
	_frame(1, false, true)
	assert_false(key.holding)
	assert_false(tapped)


func test_press_and_release_in_the_same_frame_is_a_tap():
	_frame(1, true, true)
	assert_true(tapped)


func test_tap_during_a_stutter_still_counts():
	# 250 ms de física atrasada no quadro em que a tecla desceu.
	_frame(15, true)
	for i in 8:
		_frame()
	_frame(1, false, true)
	assert_true(tapped)


func test_tap_at_ten_fps_still_counts():
	_frame(6, true)
	_frame(6)
	_frame(6, false, true)
	assert_true(tapped)


func test_holding_still_works_at_ten_fps():
	_frame(6, true)
	for i in 5:
		_frame(6)
	assert_true(key.holding)


func test_reset_forgets_the_press():
	_frame(1, true)
	key.reset()
	_frame(1, false, true)
	assert_false(tapped)
