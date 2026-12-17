class_name LevelPanel
extends Control
## Tela de subir de nível. Só desenha e lê as teclas: as contas são do
## `LevelDraft`, e nada é cobrado antes de confirmar.

signal leveled(cost: int)
signal closed

const NAMES := {&"vigor": "Vigor", &"endurance": "Fôlego", &"strength": "Força", &"dexterity": "Destreza", &"voice": "Voz"}
## Letras entre as duas bordas.
const INNER := 35
const LABEL := 13
const BRIGHT := "#e8f0ff"
const DIM := "#5b6b7a"

@export var text_label: RichTextLabel

var _player: Player
var _draft: LevelDraft
var _row := 0
## A Voz só aparece depois que volta: antes, seria ponto jogado fora.
var _shown: Array[StringName] = []
var _stick_v := 0
var _stick_h := 0


func _ready() -> void:
	visible = false
	text_label.meta_clicked.connect(_on_meta_clicked)
	var controls := get_node_or_null("/root/Controls")
	if controls != null:
		controls.input_mode_changed.connect(_on_controls_updated)
		controls.bindings_changed.connect(_on_controls_updated)


func _on_controls_updated(_unused: Variant = null) -> void:
	if is_open():
		_write()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		close()


func open(player: Player) -> void:
	if is_open():
		return
	_player = player
	_shown = LevelRules.ATTRIBUTES.filter(func(id: StringName) -> bool:
		return id != &"voice" or not PowerCatalog.spells(player.progress.altars).is_empty())
	_draft = LevelDraft.new(player.progress)
	_draft.changed.connect(_write)
	player.progress.changed.connect(_write)
	_row = 0
	_stick_v = 0
	_stick_h = 0
	visible = true
	_write()


## Larga o que não foi confirmado.
func close() -> void:
	if not is_open():
		return
	_player.progress.changed.disconnect(_write)
	_draft = null
	visible = false
	closed.emit()


func is_open() -> bool:
	return _draft != null


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	if event is InputEventJoypadMotion:
		if _handle_stick(event as InputEventJoypadMotion):
			if is_inside_tree():
				get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			match jb.button_index:
				JOY_BUTTON_DPAD_UP:
					_choose(_row - 1)
					_mark_handled()
					return
				JOY_BUTTON_DPAD_DOWN:
					_choose(_row + 1)
					_mark_handled()
					return
				JOY_BUTTON_DPAD_LEFT:
					_draft.remove(_shown[_row])
					_mark_handled()
					return
				JOY_BUTTON_DPAD_RIGHT:
					_draft.add(_shown[_row])
					_mark_handled()
					return
				JOY_BUTTON_A:
					_confirm()
					_mark_handled()
					return
				JOY_BUTTON_B:
					close()
					_mark_handled()
					return
	if event.is_action_pressed("move_forward"):
		_choose(_row - 1)
	elif event.is_action_pressed("move_back"):
		_choose(_row + 1)
	elif event.is_action_pressed("move_right"):
		_draft.add(_shown[_row])
	elif event.is_action_pressed("move_left"):
		_draft.remove(_shown[_row])
	elif event.is_action_pressed("interact"):
		_confirm()
	elif event.is_action_pressed("menu"):
		close()
	else:
		return
	_mark_handled()


func _handle_stick(jm: InputEventJoypadMotion) -> bool:
	if jm.axis == JOY_AXIS_LEFT_Y:
		if jm.axis_value <= -0.6 and _stick_v != -1:
			_stick_v = -1
			_choose(_row - 1)
		elif jm.axis_value >= 0.6 and _stick_v != 1:
			_stick_v = 1
			_choose(_row + 1)
		elif absf(jm.axis_value) < 0.3:
			_stick_v = 0
		return true
	if jm.axis == JOY_AXIS_LEFT_X:
		if jm.axis_value <= -0.6 and _stick_h != -1:
			_stick_h = -1
			_draft.remove(_shown[_row])
		elif jm.axis_value >= 0.6 and _stick_h != 1:
			_stick_h = 1
			_draft.add(_shown[_row])
		elif absf(jm.axis_value) < 0.3:
			_stick_h = 0
		return true
	return false


func _mark_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _choose(row: int) -> void:
	_row = posmod(row, _shown.size())
	_write()


## Sem nada escolhido, confirmar é só levantar.
func _confirm() -> void:
	if _draft.is_empty():
		close()
		return
	var cost := _draft.total_cost()
	if _draft.confirm():
		leveled.emit(cost)


func _on_meta_clicked(meta: Variant) -> void:
	if not is_open():
		return
	var parts := str(meta).split(":")
	if parts.size() == 2:
		_choose(_shown.find(StringName(parts[1])))
	match parts[0]:
		"add": _draft.add(_shown[_row])
		"remove": _draft.remove(_shown[_row])
		"confirm": _confirm()
		"close": close()


func _write() -> void:
	var now := _player.progress.attributes
	var then := _draft.result()
	var lines: Array[String] = [_header(now), _side("")]
	for i in _shown.size():
		lines.append(_attribute_line(i, now))
	lines.append(_side(""))
	lines.append(_stat("vida", LevelRules.life(now[&"vigor"]), LevelRules.life(then[&"vigor"])))
	lines.append(_stat("stamina", LevelRules.stamina(now[&"endurance"]), LevelRules.stamina(then[&"endurance"])))
	var weapon := _player.fighter.weapon(Fighter.Hand.RIGHT)
	lines.append(_stat("golpe leve", weapon.light[0].damage_for(now), weapon.light[0].damage_for(then)))
	lines.append(_stat("golpe pesado", weapon.heavy.damage_for(now, 1.0), weapon.heavy.damage_for(then, 1.0)))
	lines.append(_side(""))
	var price := _draft.next_cost() if _draft.is_empty() else _draft.total_cost()
	lines.append(_side("  %s%s %d" % [("próximo" if _draft.is_empty() else "total").rpad(LABEL), MoneyLabel.SYMBOL, price],
			BRIGHT if price <= _player.progress.money else DIM))
	lines.append(_side(""))
	var controls := get_node_or_null("/root/Controls")
	var pad_mode: bool = controls != null and controls.using_gamepad
	lines.append(_side("  ↑↓ escolher     ←→ pontos" if pad_mode else "  W S escolher    A D pontos", DIM))
	lines.append(_buttons())
	lines.append("╰%s╯" % "─".repeat(INNER))
	text_label.text = "\n".join(lines)


func _header(now: Dictionary) -> String:
	var left := "─ nível %d " % LevelRules.level(now)
	if not _draft.is_empty():
		left = "─ nível %d → %d " % [LevelRules.level(now), LevelRules.level(now) + _draft.points()]
	var right := " %s %d ─" % [MoneyLabel.SYMBOL, _player.progress.money]
	return "╭%s%s%s╮" % [left, "─".repeat(maxi(INNER - left.length() - right.length(), 0)), right]


func _attribute_line(i: int, now: Dictionary) -> String:
	var id := _shown[i]
	var chosen := i == _row
	var plain := ("▸ " if chosen else "  ") + (NAMES[id] as String).rpad(LABEL)
	var value := _change(now[id], _draft.value(id)).rpad(INNER - 2 - LABEL - 7)
	return "│[color=%s][url=row:%s]%s%s[/url][/color]%s%s │" % [BRIGHT if chosen else "#b8d1e6", id, plain, value,
			_button(" − ", "remove:%s" % id, _draft.can_remove(id)), _button(" + ", "add:%s" % id, _draft.can_add(id))]


func _stat(title: String, before: float, after: float) -> String:
	return _side("  %s%s" % [title.rpad(LABEL), _change(roundi(before), roundi(after))],
			BRIGHT if roundi(after) != roundi(before) else "")


func _buttons() -> String:
	var controls := get_node_or_null("/root/Controls")
	var pad_mode: bool = controls != null and controls.using_gamepad
	var confirm_key := "A" if pad_mode else "E"
	var back_key := "B" if pad_mode else "Esc"
	var confirm := "%s levantar" % confirm_key if _draft.is_empty() else "%s confirmar" % confirm_key
	var action := "close" if _draft.is_empty() else "confirm"
	var back := "%s levantar" % back_key
	return "│  %s%s%s%s│" % [_button(confirm, action, true), " ".repeat(maxi(16 - confirm.length(), 1)),
			_button(back, "close", true), " ".repeat(maxi(INNER - 2 - confirm.length() - maxi(16 - confirm.length(), 1) - back.length(), 0))]


## Um pedaço clicável; desligado, fica apagado e não responde.
func _button(title: String, meta: String, on: bool) -> String:
	return "[color=%s][url=%s]%s[/url][/color]" % [BRIGHT, meta, title] if on else "[color=%s]%s[/color]" % [DIM, title]


func _side(content: String, color := "") -> String:
	var padded := content.rpad(INNER)
	return "│%s│" % (padded if color.is_empty() else "[color=%s]%s[/color]" % [color, padded])


static func _change(before: int, after: int) -> String:
	return str(before) if before == after else "%d → %d" % [before, after]
