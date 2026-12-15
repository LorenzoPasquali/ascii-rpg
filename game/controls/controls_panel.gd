class_name ControlsPanel
extends Control
## Tela ASCII para ver e remapear os botões do controle (8BitDo / Xbox),
## ajustar sensibilidade da câmera e restaurar o padrão Dark Souls.

signal closed
signal changed

const INNER := 52
const VISIBLE_ROWS := 12
const ACTION_COL := 23
const PAD_COL := 12
const BRIGHT := "#e8f0ff"
const ACCENT := "#f2b866"
const NORMAL := "#b8d1e6"
const DIM := "#5b6b7a"
const STICK_THRESHOLD := 0.6
const STICK_RELEASE := 0.3

@export var text_label: RichTextLabel

var _profile: ControlProfile
var _open := false
var _row := 0
var _scroll := 0
var _capturing := false
var _status := ""
var _stick_v := 0
var _stick_h := 0


func _ready() -> void:
	visible = false
	if text_label != null:
		text_label.meta_clicked.connect(_on_meta_clicked)


func open(profile: ControlProfile) -> void:
	if _open:
		return
	_profile = profile
	_open = true
	_capturing = false
	_row = 0
	_scroll = 0
	_status = ""
	_stick_v = 0
	_stick_h = 0
	visible = true
	_write()


func close() -> void:
	if not _open:
		return
	_open = false
	_capturing = false
	visible = false
	closed.emit()


func is_open() -> bool:
	return _open


func is_capturing() -> bool:
	return _capturing


func refresh() -> void:
	if _open:
		_write()


func _row_count() -> int:
	# Ações remapeáveis + sensibilidade + inverter Y + restaurar padrão.
	return ControlProfile.ACTIONS.size() + 3


func _sensitivity_row() -> int:
	return ControlProfile.ACTIONS.size()


func _invert_row() -> int:
	return ControlProfile.ACTIONS.size() + 1


func _reset_row() -> int:
	return ControlProfile.ACTIONS.size() + 2


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventMouseMotion:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_move_row(-1)
			_consume()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_move_row(1)
			_consume()
		return
	if _capturing:
		_handle_capture(event)
		return
	if _handle_navigation(event):
		_consume()


func _handle_capture(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE):
			_capturing = false
			_status = "remapeamento cancelado"
			_write()
		_consume()
		return
	var binding := GamepadBinding.from_event(event)
	if binding != null:
		var action := ControlProfile.ACTIONS[_row]
		var swapped := _profile.set_binding(action, binding)
		_capturing = false
		if swapped != &"":
			_status = "%s -> %s (trocou com %s)" % [
				ControlProfile.ACTION_NAMES[action], binding.label(), ControlProfile.ACTION_NAMES[swapped]
			]
		else:
			_status = "%s -> %s" % [ControlProfile.ACTION_NAMES[action], binding.label()]
		changed.emit()
		_write()
		_consume()
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_consume()


func _handle_navigation(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		return _handle_stick_navigation(event as InputEventJoypadMotion)
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if not jb.pressed:
			return true
		match jb.button_index:
			JOY_BUTTON_DPAD_UP:
				_move_row(-1)
			JOY_BUTTON_DPAD_DOWN:
				_move_row(1)
			JOY_BUTTON_DPAD_LEFT:
				_step_side(-1)
			JOY_BUTTON_DPAD_RIGHT:
				_step_side(1)
			JOY_BUTTON_A:
				_activate_row()
			JOY_BUTTON_B, JOY_BUTTON_START:
				close()
		return true
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed:
			return false
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		match code:
			KEY_W, KEY_UP:
				_move_row(-1)
				return true
			KEY_S, KEY_DOWN:
				_move_row(1)
				return true
			KEY_A, KEY_LEFT:
				_step_side(-1)
				return true
			KEY_D, KEY_RIGHT:
				_step_side(1)
				return true
			KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_activate_row()
				return true
			KEY_ESCAPE, KEY_F2:
				close()
				return true
	if event is InputEventAction and event.pressed:
		var act := event as InputEventAction
		match act.action:
			&"move_forward":
				_move_row(-1)
				return true
			&"move_back":
				_move_row(1)
				return true
			&"move_left":
				_step_side(-1)
				return true
			&"move_right":
				_step_side(1)
				return true
			&"interact":
				_activate_row()
				return true
			&"menu":
				close()
				return true
	return false


func _handle_stick_navigation(jm: InputEventJoypadMotion) -> bool:
	if jm.axis == JOY_AXIS_LEFT_Y:
		if jm.axis_value <= -STICK_THRESHOLD and _stick_v != -1:
			_stick_v = -1
			_move_row(-1)
		elif jm.axis_value >= STICK_THRESHOLD and _stick_v != 1:
			_stick_v = 1
			_move_row(1)
		elif absf(jm.axis_value) < STICK_RELEASE:
			_stick_v = 0
		return true
	if jm.axis == JOY_AXIS_LEFT_X:
		if jm.axis_value <= -STICK_THRESHOLD and _stick_h != -1:
			_stick_h = -1
			_step_side(-1)
		elif jm.axis_value >= STICK_THRESHOLD and _stick_h != 1:
			_stick_h = 1
			_step_side(1)
		elif absf(jm.axis_value) < STICK_RELEASE:
			_stick_h = 0
		return true
	return false


func _move_row(delta_row: int) -> void:
	_row = posmod(_row + delta_row, _row_count())
	if _row < _scroll:
		_scroll = _row
	elif _row >= _scroll + VISIBLE_ROWS:
		_scroll = _row - VISIBLE_ROWS + 1
	_write()


func _step_side(dir: int) -> void:
	if _row == _sensitivity_row():
		_profile.step_sensitivity(dir)
		_status = "sensibilidade: %.1fx" % _profile.camera_sensitivity
		changed.emit()
		_write()
	elif _row == _invert_row():
		_profile.toggle_invert_y()
		_status = "inverter Y: %s" % ("sim" if _profile.invert_camera_y else "não")
		changed.emit()
		_write()


func _activate_row() -> void:
	if _row < ControlProfile.ACTIONS.size():
		_capturing = true
		_status = "aperte o botão ou gatilho no controle (Esc cancela)"
		_write()
	elif _row == _sensitivity_row():
		_profile.step_sensitivity(1)
		changed.emit()
		_write()
	elif _row == _invert_row():
		_profile.toggle_invert_y()
		changed.emit()
		_write()
	elif _row == _reset_row():
		_profile.reset_defaults()
		_status = "padrão Dark Souls restaurado"
		changed.emit()
		_write()


func _on_meta_clicked(meta: Variant) -> void:
	if not _open:
		return
	var parts := str(meta).split(":")
	match parts[0]:
		"bind":
			_row = int(parts[1])
			_capturing = true
			_status = "aperte o botão ou gatilho no controle (Esc cancela)"
			_write()
		"sens_down":
			_row = _sensitivity_row()
			_step_side(-1)
		"sens_up":
			_row = _sensitivity_row()
			_step_side(1)
		"invert":
			_row = _invert_row()
			_activate_row()
		"reset":
			_row = _reset_row()
			_activate_row()
		"scroll_up":
			_move_row(-1)
		"scroll_down":
			_move_row(1)
		"close":
			close()


func _consume() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _connected_pad_text() -> String:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return "controle: nenhum conectado (conecte e aperte)"
	var pad_name := Input.get_joy_name(pads[0]).strip_edges()
	if pad_name.is_empty():
		pad_name = "Controle #%d" % pads[0]
	var prefix := "controle: "
	return prefix + _fit(pad_name, INNER - 4 - prefix.length())


func _write() -> void:
	var lines: Array[String] = [
		_header(),
		_side("  " + _connected_pad_text(), DIM),
		_side("  " + "Ação".rpad(ACTION_COL) + "Controle".rpad(PAD_COL) + "Teclado", DIM),
		_divider(),
	]
	var last := mini(_scroll + VISIBLE_ROWS, _row_count())
	for idx in range(_scroll, last):
		lines.append(_row_line(idx))
	lines.append(_divider())
	var scroll_hint := "  ↑↓ %d/%d   A/E/clique remapear   B/Start/Esc fechar" % [_row + 1, _row_count()]
	lines.append(_side(_fit(scroll_hint, INNER - 2), DIM))
	var msg := _status if not _status.is_empty() else "padrão Dark Souls (8BitDo / Xbox)"
	lines.append(_side("  " + _fit(msg, INNER - 4), ACCENT if _capturing else DIM))
	lines.append(_footer_buttons())
	lines.append("╰%s╯" % "─".repeat(INNER))
	text_label.text = "\n".join(lines)


func _header() -> String:
	var left := "─ controles (Dark Souls / 8BitDo) "
	return "╭%s%s╮" % [left, "─".repeat(maxi(INNER - left.length(), 0))]


func _divider() -> String:
	return "│%s│" % "─".repeat(INNER)


func _row_line(idx: int) -> String:
	var chosen := idx == _row
	var arrow := "▸ " if chosen else "  "
	if idx < ControlProfile.ACTIONS.size():
		var action := ControlProfile.ACTIONS[idx]
		var name_col := _fit(ControlProfile.ACTION_NAMES[action], ACTION_COL - 1).rpad(ACTION_COL)
		var pad_txt := "[APERTE...]" if (chosen and _capturing) else "[%s]" % _profile.label_for(action)
		var pad_col := _fit(pad_txt, PAD_COL - 1).rpad(PAD_COL)
		var kb_col := _fit(ControlProfile.KEYBOARD_HINTS[action], INNER - 2 - ACTION_COL - PAD_COL)
		var plain := (arrow + name_col + pad_col + kb_col).rpad(INNER)
		var color := ACCENT if (chosen and _capturing) else (BRIGHT if chosen else NORMAL)
		return "│[color=%s][url=bind:%d]%s[/url][/color]│" % [color, idx, plain]
	if idx == _sensitivity_row():
		var label := (arrow + "Sensibilidade câmera").rpad(INNER - 10)
		var val := ("%.1fx" % _profile.camera_sensitivity).rpad(5)
		var c := BRIGHT if chosen else NORMAL
		return "│[color=%s]%s[/color]%s %s %s │" % [
			c, label, _btn("−", "sens_down", _profile.camera_sensitivity > ControlProfile.SENSITIVITY_MIN + 0.01),
			"[color=%s]%s[/color]" % [c, val],
			_btn("+", "sens_up", _profile.camera_sensitivity < ControlProfile.SENSITIVITY_MAX - 0.01),
		]
	if idx == _invert_row():
		var label := (arrow + "Inverter eixo Y câmera").rpad(INNER - 8)
		var val := ("sim" if _profile.invert_camera_y else "não").rpad(6)
		var c := BRIGHT if chosen else NORMAL
		return "│[color=%s][url=invert]%s[%s][/url][/color]│" % [c, label, val]
	var reset_plain := (arrow + "Restaurar padrão Dark Souls").rpad(INNER)
	var rc := ACCENT if chosen else BRIGHT
	return "│[color=%s][url=reset]%s[/url][/color]│" % [rc, reset_plain]


func _footer_buttons() -> String:
	var up := "↑ subir"
	var down := "↓ descer"
	var close_txt := "Fechar"
	var gap1 := 3
	var gap2 := INNER - 2 - up.length() - gap1 - down.length() - close_txt.length() - 2
	return "│  %s%s%s%s%s  │" % [
		_btn(up, "scroll_up", true),
		" ".repeat(gap1),
		_btn(down, "scroll_down", true),
		" ".repeat(maxi(gap2, 1)),
		_btn(close_txt, "close", true),
	]


func _btn(title: String, meta: String, on: bool) -> String:
	return "[color=%s][url=%s]%s[/url][/color]" % [BRIGHT, meta, title] if on else "[color=%s]%s[/color]" % [DIM, title]


func _side(content: String, color := "") -> String:
	var padded := _fit(content, INNER).rpad(INNER)
	return "│%s│" % (padded if color.is_empty() else "[color=%s]%s[/color]" % [color, padded])


static func _fit(text: String, max_len: int) -> String:
	if max_len <= 0:
		return ""
	if text.length() <= max_len:
		return text
	return text.substr(0, maxi(max_len - 1, 0)) + "."
