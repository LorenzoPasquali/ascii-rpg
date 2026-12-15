extends GutTest

var panel: LevelPanel
var player: Player
var closed := 0
var leveled := 0


func before_each():
	player = add_child_autofree(load("res://player/player.tscn").instantiate())
	player.progress.earn(230)
	panel = add_child_autofree(load("res://ui/level_panel.tscn").instantiate())
	closed = 0
	leveled = 0
	panel.closed.connect(func() -> void: closed += 1)
	panel.leveled.connect(func(_cost: int) -> void: leveled += 1)
	panel.open(player)


func _press(action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	panel._unhandled_input(press)


func _line(word: String) -> String:
	for line in panel.text_label.get_parsed_text().split("\n"):
		if line.contains(word):
			return line
	return ""


func test_starts_closed():
	var other: LevelPanel = add_child_autofree(load("res://ui/level_panel.tscn").instantiate())
	assert_false(other.is_open())
	assert_false(other.visible)


func test_every_line_has_the_same_width():
	_press("move_right")
	var widths := {}
	for line in panel.text_label.get_parsed_text().split("\n"):
		widths[line.length()] = line
	assert_eq(widths.size(), 1, str(widths))


func test_the_font_has_every_letter():
	var font := panel.text_label.get_theme_font("normal_font")
	for ch in panel.text_label.get_parsed_text():
		assert_true(ch == "\n" or font.has_char(ch.unicode_at(0)), ch)


func test_keys_move_and_add():
	_press("move_back")
	_press("move_right")
	assert_string_contains(_line("Fôlego"), "10 → 11")
	_press("move_left")
	assert_false(_line("Fôlego").contains("→"))
	_press("move_forward")
	_press("move_forward")
	_press("move_right")
	assert_string_contains(_line("Destreza"), "10 → 11")


func test_the_preview_shows_before_and_after():
	_press("move_right")
	assert_string_contains(_line("vida"), "100 → 108")
	assert_false(_line("stamina").contains("→"))
	assert_string_contains(_line("total"), "100")


func test_closing_spends_nothing():
	_press("move_right")
	_press("menu")
	assert_false(panel.is_open())
	assert_eq([player.progress.money, closed, leveled], [230, 1, 0])
	panel.open(player)
	assert_false(_line("Vigor").contains("→"), "a escolha largada não volta")


func test_confirm_twice_pays_once():
	_press("move_right")
	_press("interact")
	assert_eq([player.progress.money, leveled, closed], [130, 1, 0])
	assert_string_contains(_line("nível"), "nível 2")
	_press("interact")
	assert_eq([player.progress.money, leveled, closed], [130, 1, 1])


func test_without_money_the_plus_is_off():
	player.progress.spend(200)
	assert_false(panel.text_label.text.contains("url=add"))
	_press("move_right")
	assert_false(_line("Vigor").contains("→"))


func test_money_that_arrives_shows_at_once():
	player.progress.earn(500)
	assert_string_contains(_line("nível"), "730")


func test_clicking_works_like_the_keys():
	panel.text_label.meta_clicked.emit("add:strength")
	assert_string_contains(_line("Força"), "10 → 11")
	assert_string_contains(_line("Força"), "▸")
	panel.text_label.meta_clicked.emit("remove:strength")
	assert_false(_line("Força").contains("→"))
	panel.text_label.meta_clicked.emit("close")
	assert_false(panel.is_open())


func test_losing_focus_closes_the_panel():
	panel.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_false(panel.is_open())
	assert_eq(closed, 1)


func test_closed_it_hears_no_keys():
	panel.close()
	_press("move_right")
	_press("menu")
	assert_eq(closed, 1)
