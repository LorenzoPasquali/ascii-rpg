class_name InventoryPanel
extends Control
## Tela de inventário: escolhe a mão e depois o que vai nela. Só desenha e lê
## as teclas; quem troca é o `Player`. O jogo continua correndo atrás dela.

signal closed
signal controls_asked

const INNER := 37
const LABEL := 16
const BRIGHT := "#e8f0ff"
const DIM := "#5b6b7a"
const HANDS: Array[Fighter.Hand] = [Fighter.Hand.RIGHT, Fighter.Hand.LEFT]
const HAND_NAMES := {Fighter.Hand.RIGHT: "mão direita", Fighter.Hand.LEFT: "mão esquerda"}
const TEXT_LINES := 2

@export var text_label: RichTextLabel

var _player: Player
## Mão que está sendo trocada; -1 enquanto se escolhe a mão.
var _hand := -1
var _row := 0
var _stick := 0
## Última recusa, até a próxima tecla.
var _refused := ""
var _life := 0.0


func _ready() -> void:
	visible = false
	text_label.meta_clicked.connect(_on_meta_clicked)
	var controls := get_node_or_null("/root/Controls")
	if controls != null:
		controls.input_mode_changed.connect(_on_updated)
		controls.bindings_changed.connect(_on_updated)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		close()


func is_open() -> bool:
	return _player != null


func open(player: Player) -> void:
	if is_open():
		return
	_player = player
	_hand = -1
	_row = 0
	_stick = 0
	_refused = ""
	_life = player.health.current
	player.gear_changed.connect(_write)
	player.progress.changed.connect(_write)
	player.health.changed.connect(_on_health_changed)
	visible = true
	_write()


func close() -> void:
	if not is_open():
		return
	_player.gear_changed.disconnect(_write)
	_player.progress.changed.disconnect(_write)
	_player.health.changed.disconnect(_on_health_changed)
	_player = null
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	if event is InputEventJoypadMotion:
		_read_stick(event)
		_mark_handled()
		return
	if event is InputEventJoypadButton and event.pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_UP: _choose(_row - 1)
			JOY_BUTTON_DPAD_DOWN: _choose(_row + 1)
			JOY_BUTTON_A: _confirm()
			JOY_BUTTON_B: _back()
			JOY_BUTTON_START: close()
		_mark_handled()
		return
	if event.is_action_pressed("move_forward"):
		_choose(_row - 1)
	elif event.is_action_pressed("move_back"):
		_choose(_row + 1)
	elif event.is_action_pressed("interact"):
		_confirm()
	elif event.is_action_pressed("menu"):
		_back()
	else:
		return
	_mark_handled()


func _read_stick(event: InputEventJoypadMotion) -> void:
	if event.axis != JOY_AXIS_LEFT_Y:
		return
	var now := signi(int(event.axis_value / 0.6))
	if now != 0 and now != _stick:
		_choose(_row + now)
	if now != 0 or absf(event.axis_value) < 0.3:
		_stick = now


func _mark_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


## Vida que desce é pancada: larga tudo e devolve o controle.
func _on_health_changed(current: float, _maximum: float) -> void:
	if current < _life:
		close()
	_life = current


func _on_updated(_unused: Variant = null) -> void:
	if is_open():
		_write()


## As linhas que se escolhem agora: as mãos e os controles, ou o equipamento
## que serve na mão escolhida.
func _rows() -> Array[StringName]:
	if _hand < 0:
		return [&"hand_0", &"hand_1", &"controls"]
	return _player.progress.gear.filter(func(id: StringName) -> bool: return GearCatalog.fits(id, _hand))


func _choose(row: int) -> void:
	_row = posmod(row, _rows().size())
	_refused = ""
	_write()


func _confirm() -> void:
	var chosen := _rows()[_row]
	_refused = ""
	if _hand >= 0:
		if _player.worn(_hand).id == chosen or _player.wear(_hand, chosen):
			_leave_hand()
		else:
			_refused = "Agora não dá para trocar."
	elif chosen == &"controls":
		close()
		controls_asked.emit()
		return
	elif _player.worn(HANDS[_row]) == null:
		_refused = "Ele só tem a mão direita."
	else:
		_hand = HANDS[_row]
		_row = maxi(_rows().find(_player.worn(_hand).id), 0)
	_write()


func _back() -> void:
	if _hand < 0:
		close()
		return
	_refused = ""
	_leave_hand()
	_write()


func _leave_hand() -> void:
	_row = HANDS.find(_hand)
	_hand = -1


func _on_meta_clicked(meta: Variant) -> void:
	if not is_open():
		return
	match str(meta):
		"back": _back()
		"confirm": _confirm()
		var row:
			_row = clampi(int(row), 0, _rows().size() - 1)
			_confirm()


func _write() -> void:
	var lines: Array[String] = [_header(), _side("")]
	var rows := _rows()
	var about: GearData = null
	if _hand < 0:
		for i in HANDS.size():
			var gear := _player.worn(HANDS[i])
			lines.append(_line(i, (HAND_NAMES[HANDS[i]] as String).rpad(LABEL) + (gear.title if gear != null else "—"), gear != null))
		lines.append(_side(""))
		lines.append(_line(2, "controles", true))
		about = _player.worn(HANDS[_row]) if _row < HANDS.size() else null
	else:
		lines.append(_side("  " + HAND_NAMES[_hand], DIM))
		for i in rows.size():
			lines.append(_line(i, GearCatalog.find(rows[i]).title.rpad(LABEL + 4) + _where(rows[i]), true))
		about = GearCatalog.find(rows[_row])
	lines.append("├%s┤" % "─".repeat(INNER))
	lines.append_array(_about(about))
	lines.append(_side("  " + _refused, BRIGHT))
	lines.append(_buttons())
	lines.append("╰%s╯" % "─".repeat(INNER))
	text_label.text = "\n".join(lines)


func _header() -> String:
	var right := " %s %d ─" % [MoneyLabel.SYMBOL, _player.progress.money]
	var left := "─ inventário "
	return "╭%s%s%s╮" % [left, "─".repeat(maxi(INNER - left.length() - right.length(), 0)), right]


func _line(i: int, content: String, on: bool) -> String:
	var color := BRIGHT if i == _row else ("#b8d1e6" if on else DIM)
	return "│[color=%s][url=%d]%s[/url][/color]│" % [color, i, (("▸ " if i == _row else "  ") + content).rpad(INNER)]


func _where(id: StringName) -> String:
	for hand in HANDS:
		var gear := _player.worn(hand)
		if gear != null and gear.id == id:
			return "na direita" if hand == Fighter.Hand.RIGHT else "na esquerda"
	return ""


## Sempre o mesmo número de linhas, para a tela não pular.
func _about(gear: GearData) -> Array[String]:
	var texts := gear.text.split("\n") if gear != null else PackedStringArray()
	var lines: Array[String] = []
	for i in TEXT_LINES:
		lines.append(_side("  " + (texts[i] if i < texts.size() else "")))
	var numbers := ""
	if gear != null and not gear.weapon.blocks:
		var now := _player.progress.attributes
		numbers = "dano  leve %d   pesado %d" % [roundi(gear.weapon.light[0].damage_for(now)), roundi(gear.weapon.heavy.damage_for(now, 1.0))]
	lines.append(_side("  " + numbers, BRIGHT))
	return lines


func _buttons() -> String:
	var controls := get_node_or_null("/root/Controls")
	var pad: bool = controls != null and controls.using_gamepad
	var confirm := ("A" if pad else "E") + " escolher"
	var back := ("B" if pad else "Esc") + (" fechar" if _hand < 0 else " voltar")
	var gap := INNER - 4 - confirm.length() - back.length()
	return "│  [color=%s][url=confirm]%s[/url]%s[url=back]%s[/url][/color]  │" % [BRIGHT, confirm, " ".repeat(gap), back]


func _side(content: String, color := "") -> String:
	var padded := content.rpad(INNER)
	return "│%s│" % (padded if color.is_empty() else "[color=%s]%s[/color]" % [color, padded])
