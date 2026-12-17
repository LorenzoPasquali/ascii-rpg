class_name InventoryPanel
extends Control
## Tela de inventário em três colunas de letras: o corpo (o que está vestido,
## nas mãos e nos espaços C e V), os itens em quadradinhos com abas, e os
## detalhes com a comparação. Escolhe-se um lugar do corpo e depois o que vai
## nele; ou se anda pelos itens e se veste direto. Só desenha e lê as teclas:
## quem troca é o `Player`. O jogo continua correndo atrás dela.

signal closed
signal controls_asked

## Largura de dentro de cada coluna, em letras.
const BODY_W := 32
const GRID_W := 44
const INFO_W := 36
## Linhas de dentro das colunas.
const ROWS := 15
const CELL := 4
const PER_ROW := GRID_W / CELL
const BRIGHT := "#e8f0ff"
const SOFT := "#b8d1e6"
const DIM := "#5b6b7a"
const TEXT_LINES := 2
## Até quantas letras cabe uma linha de texto de item.
const INNER := INFO_W - 1

enum Tab { WEAPONS, SHIELDS, ARMOR, ITEMS }
const TAB_NAMES := {Tab.WEAPONS: "armas", Tab.SHIELDS: "escudos", Tab.ARMOR: "armaduras", Tab.ITEMS: "utilizáveis"}

## Lugares do corpo, na ordem da coluna.
const PLACES := [
	{key = &"head", label = "cabeça"}, {key = &"chest", label = "peito"},
	{key = &"hands", label = "mãos"}, {key = &"legs", label = "pernas"},
	{key = &"right_0", label = "direita"}, {key = &"right_1", label = "  reserva"},
	{key = &"left_0", label = "esquerda"}, {key = &"left_1", label = "  reserva"},
	{key = &"belt_0", label = "C"}, {key = &"belt_1", label = "V"},
	{key = &"power", label = "poder"}, {key = &"spell", label = "magia"},
	{key = &"controls", label = "controles"},
]

@export var text_label: RichTextLabel

var _player: Player
## Linha do corpo escolhida.
var _row := 0
## Na grade: o lugar que vai receber (índice em PLACES) ou -1, só olhando.
var _target := -1
var _in_grid := false
var _tab := Tab.WEAPONS
var _cell := 0
var _stick := Vector2i.ZERO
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
	_row = 0
	_target = -1
	_in_grid = false
	_cell = 0
	_stick = Vector2i.ZERO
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


# --- Teclas ---

func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	if event is InputEventJoypadMotion:
		_read_stick(event)
		_mark_handled()
		return
	if event is InputEventJoypadButton and event.pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_UP: _move(Vector2i.UP)
			JOY_BUTTON_DPAD_DOWN: _move(Vector2i.DOWN)
			JOY_BUTTON_DPAD_LEFT: _move(Vector2i.LEFT)
			JOY_BUTTON_DPAD_RIGHT: _move(Vector2i.RIGHT)
			JOY_BUTTON_LEFT_SHOULDER: _turn_tab(-1)
			JOY_BUTTON_RIGHT_SHOULDER: _turn_tab(1)
			JOY_BUTTON_A: _confirm()
			JOY_BUTTON_B: _back()
			JOY_BUTTON_START: close()
		_mark_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_UP: _move(Vector2i.UP)
			KEY_DOWN: _move(Vector2i.DOWN)
			KEY_LEFT: _move(Vector2i.LEFT)
			KEY_RIGHT: _move(Vector2i.RIGHT)
			KEY_ENTER, KEY_KP_ENTER: _confirm()
			KEY_Q: _turn_tab(-1)
			KEY_R: _turn_tab(1)
			_: _read_action(event)
		_mark_handled()
		return
	_read_action(event)


func _read_action(event: InputEvent) -> void:
	if event.is_action_pressed("move_forward"):
		_move(Vector2i.UP)
	elif event.is_action_pressed("move_back"):
		_move(Vector2i.DOWN)
	elif event.is_action_pressed("move_left"):
		_move(Vector2i.LEFT)
	elif event.is_action_pressed("move_right"):
		_move(Vector2i.RIGHT)
	elif event.is_action_pressed("interact"):
		_confirm()
	elif event.is_action_pressed("menu"):
		_back()
	else:
		return
	_mark_handled()


func _read_stick(event: InputEventJoypadMotion) -> void:
	var axis := 0 if event.axis == JOY_AXIS_LEFT_X else (1 if event.axis == JOY_AXIS_LEFT_Y else -1)
	if axis < 0:
		return
	var now := signi(int(event.axis_value / 0.6))
	var before := _stick[axis]
	if now != 0 and now != before:
		_move(Vector2i(now, 0) if axis == 0 else Vector2i(0, now))
	if now != 0 or absf(event.axis_value) < 0.3:
		_stick[axis] = now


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


# --- Escolhas ---

func _move(way: Vector2i) -> void:
	_refused = ""
	if not _in_grid:
		if way.x > 0:
			_enter_grid(-1)
		else:
			_row = posmod(_row + way.y, PLACES.size())
	else:
		var count := _cells().size()
		if way.x < 0 and _cell % PER_ROW == 0:
			_in_grid = false
		elif count > 0:
			_cell = clampi(_cell + way.x + way.y * PER_ROW, 0, count - 1)
	_write()


func _turn_tab(step: int) -> void:
	_refused = ""
	_tab = posmod(_tab + step, Tab.size()) as Tab
	_target = -1
	_cell = 0
	_in_grid = true
	_write()


## Entra na grade para escolher o que vai no lugar `target` (-1: só olhar).
func _enter_grid(target: int) -> void:
	_target = target
	_in_grid = true
	if target >= 0:
		_tab = _tab_for(PLACES[target].key)
	var cells := _cells()
	var now := _current_id(target) if target >= 0 else &""
	_cell = maxi(cells.find(now), 0)


func _confirm() -> void:
	_refused = ""
	if not _in_grid:
		var key: StringName = PLACES[_row].key
		if key == &"controls":
			close()
			controls_asked.emit()
			return
		if key.begins_with("left") and not _player.abilities.second_hand:
			_refused = "Ele só tem a mão direita."
		else:
			_enter_grid(_row)
		_write()
		return
	var cells := _cells()
	if cells.is_empty():
		return
	var id: StringName = cells[_cell]
	var place := _target if _target >= 0 else _natural_place(id)
	if place < 0:
		_refused = "Escolha C ou V na coluna do corpo."
	elif not _put(place, id):
		_refused = "Agora não dá para trocar."
	else:
		if _target >= 0:
			_row = _target
			_in_grid = false
		_target = -1
	_write()


func _back() -> void:
	_refused = ""
	if _in_grid:
		_in_grid = false
		_target = -1
		_write()
		return
	close()


func _on_meta_clicked(meta: Variant) -> void:
	if not is_open():
		return
	var text := str(meta)
	match text.left(1):
		"b":
			_in_grid = false
			_row = clampi(int(text.substr(1)), 0, PLACES.size() - 1)
			_confirm()
		"g":
			if not _in_grid:
				_enter_grid(-1)
			_cell = clampi(int(text.substr(1)), 0, maxi(_cells().size() - 1, 0))
			_confirm()
		"t":
			_tab = clampi(int(text.substr(1)), 0, Tab.size() - 1) as Tab
			_target = -1
			_cell = 0
			_in_grid = true
			_write()
		"x":
			_back()


# --- O que há ---

func _tab_for(key: StringName) -> Tab:
	if key in Equipment.BODY:
		return Tab.ARMOR
	if key.begins_with("belt"):
		return Tab.ITEMS
	if key.begins_with("left") and _tab == Tab.SHIELDS:
		return Tab.SHIELDS
	return Tab.WEAPONS


## Ids da grade agora. Escolhendo para um lugar, só o que cabe nele, e o
## vazio (`&""`) primeiro onde ele é permitido.
func _cells() -> Array[StringName]:
	var made: Array[StringName] = []
	if _target >= 0:
		var key: StringName = PLACES[_target].key
		if key in Equipment.BODY or key in [&"right_1", &"left_1"] or (key == &"left_0" and not _player.abilities.second_hand):
			made.append(&"")
		if key in Equipment.BODY:
			made.append_array(_owned().filter(func(id: StringName) -> bool: return GearCatalog.fits_body(id, key)))
		elif key == &"power":
			made.append_array(PowerCatalog.unlocked(_player.progress.altars))
		elif key == &"spell":
			made.append_array(PowerCatalog.spells(_player.progress.altars))
		elif key.begins_with("belt"):
			made.append_array(_items())
		else:
			var hand := Fighter.Hand.RIGHT if key.begins_with("right") else Fighter.Hand.LEFT
			made.append_array(_owned().filter(func(id: StringName) -> bool: return GearCatalog.fits(id, hand)))
		return made
	match _tab:
		Tab.WEAPONS:
			made.append_array(_owned().filter(func(id: StringName) -> bool:
				var gear := GearCatalog.find(id)
				return gear.slot == &"hand" and not gear.weapon.blocks))
		Tab.SHIELDS:
			made.append_array(_owned().filter(func(id: StringName) -> bool:
				var gear := GearCatalog.find(id)
				return gear.slot == &"hand" and gear.weapon.blocks))
		Tab.ARMOR:
			made.append_array(_owned().filter(func(id: StringName) -> bool: return GearCatalog.find(id).slot != &"hand"))
		Tab.ITEMS:
			made.append_array(_items())
	return made


func _owned() -> Array[StringName]:
	var made: Array[StringName] = []
	for id in GearCatalog.IDS:
		if id in _player.progress.gear:
			made.append(id)
	return made


func _items() -> Array[StringName]:
	var made: Array[StringName] = []
	for id in ItemCatalog.IDS:
		if ItemCatalog.count_of(_player.progress, id) > 0 or id in _player.progress.belt:
			made.append(id)
	return made


## O que está agora no lugar.
func _current_id(place: int) -> StringName:
	var key: StringName = PLACES[place].key
	var progress := _player.progress
	if key in Equipment.BODY:
		return progress.worn.get(key, &"")
	if key.begins_with("belt"):
		return progress.belt[int(String(key).right(1))]
	if key == &"controls":
		return &""
	if key == &"power":
		return progress.chosen_power()
	if key == &"spell":
		return progress.chosen_spell()
	var hand := Fighter.Hand.RIGHT if key.begins_with("right") else Fighter.Hand.LEFT
	if hand == Fighter.Hand.LEFT and not _player.abilities.second_hand:
		return &""
	var index := int(String(key).right(1))
	# Os lugares da tela são "a da vez" e "a reserva", não 0 e 1.
	var slot := int(progress.active[hand]) if index == 0 else 1 - int(progress.active[hand])
	return progress.hands[hand][slot]


## Onde algo vai quando é escolhido sem lugar: a peça no espaço dela; a arma
## na mão da vez (escudo na esquerda); utilizável precisa de C ou V.
func _natural_place(id: StringName) -> int:
	var gear := GearCatalog.find(id)
	if gear == null:
		return -1
	if gear.slot != &"hand":
		return _place_index(gear.slot)
	if (gear.weapon.blocks or gear.left_only) and _player.abilities.second_hand:
		return _place_index(&"left_0")
	return _place_index(&"right_0")


func _place_index(key: StringName) -> int:
	for i in PLACES.size():
		if PLACES[i].key == key:
			return i
	return -1


func _put(place: int, id: StringName) -> bool:
	var key: StringName = PLACES[place].key
	if key == &"power":
		return _player.progress.choose_power(id)
	if key == &"spell":
		return _player.progress.choose_spell(id)
	if key in Equipment.BODY:
		return _player.put_on(key, id)
	if key.begins_with("belt"):
		return _player.belt.assign(int(String(key).right(1)), id)
	var hand := Fighter.Hand.RIGHT if key.begins_with("right") else Fighter.Hand.LEFT
	var index := int(String(key).right(1))
	var slot := int(_player.progress.active[hand]) if index == 0 else 1 - int(_player.progress.active[hand])
	return _player.hold(hand, slot, id)


# --- Desenho ---

func _write() -> void:
	var body := _body_column()
	var grid := _grid_column()
	var info := _info_column()
	var lines: Array[String] = [_top()]
	for i in ROWS:
		lines.append("│%s│%s│%s│" % [body[i], grid[i], info[i]])
	lines.append(_bottom())
	text_label.text = "\n".join(lines)


func _top() -> String:
	var money := " %s %d ─" % [MoneyLabel.SYMBOL, _player.progress.money]
	return "╭%s┬%s┬%s╮" % [_title("corpo", BODY_W), _title("itens", GRID_W), _title("detalhes", INFO_W - money.length()) + money]


func _title(name: String, width: int) -> String:
	var head := "─ %s " % name
	return head + "─".repeat(maxi(width - head.length(), 0))


func _bottom() -> String:
	var controls := get_node_or_null("/root/Controls")
	var pad: bool = controls != null and controls.using_gamepad
	var hint := (" A escolher · B voltar · LB/RB abas " if pad else " E escolher · Esc voltar · Q/R abas ")
	var refused := (" " + _refused + " ") if _refused != "" else ""
	var width := BODY_W + GRID_W + INFO_W + 2
	var middle := hint + "─".repeat(maxi(width - hint.length() - refused.length() - 2, 0)) + refused
	return "╰─%s─╯" % ("[url=x]%s[/url]" % middle if refused == "" else "[color=%s]%s[/color]" % [BRIGHT, middle])


func _body_column() -> Array[String]:
	var made: Array[String] = []
	for i in PLACES.size():
		var key: StringName = PLACES[i].key
		var shown := ""
		if key != &"controls":
			var id := _current_id(i)
			if key in [&"power", &"spell"]:
				var power := PowerCatalog.find(id)
				shown = power.title if power != null else "—"
			elif key.begins_with("belt"):
				var item := ItemCatalog.find(id)
				shown = "%s ×%d" % [item.title, ItemCatalog.count_of(_player.progress, id)] if item != null else "—"
			elif key.begins_with("left") and not _player.abilities.second_hand:
				shown = "(sem braço)" if key == &"left_0" else ""
			else:
				var gear := GearCatalog.find(id)
				shown = gear.title if gear != null else "—"
		var chosen := (not _in_grid and i == _row) or (_in_grid and i == _target)
		var label: String = (PLACES[i].label as String).rpad(11)
		var text := (("▸ " if chosen else "  ") + label + shown).left(BODY_W).rpad(BODY_W)
		var color := BRIGHT if chosen else (SOFT if shown != "—" and shown != "" else DIM)
		made.append("[color=%s][url=b%d]%s[/url][/color]" % [color, i, text])
	while made.size() < ROWS - 2:
		made.append(" ".repeat(BODY_W))
	var equipment := _player.equipment
	made.append(_pad("  carga %s/%d %s" % [_num(equipment.weight()), roundi(equipment.capacity()), LoadRules.BAND_NAMES[equipment.band()]], BODY_W, BRIGHT if equipment.band() == LoadRules.Band.OVER else SOFT))
	made.append(_pad("  defesa %d%%" % roundi(equipment.defense()), BODY_W, SOFT))
	return made


func _grid_column() -> Array[String]:
	var made: Array[String] = []
	var tabs := PackedStringArray()
	for tab: Tab in TAB_NAMES:
		var name: String = TAB_NAMES[tab]
		var on := tab == _tab
		tabs.append("[color=%s][url=t%d]%s[/url][/color]" % [BRIGHT if on else DIM, tab, name.to_upper() if on else name])
	var plain := " " + " · ".join(TAB_NAMES.values().map(func(n: String) -> String: return n))
	made.append(" " + " · ".join(tabs) + " ".repeat(maxi(GRID_W - plain.length(), 0)))
	var heading := "  para: " + String(PLACES[_target].label).strip_edges() if _target >= 0 else ""
	made.append(_pad(heading, GRID_W, DIM))
	var cells := _cells()
	var rows := ceili(cells.size() / float(PER_ROW))
	for r in ROWS - 2:
		var line := ""
		for c in PER_ROW:
			var i := r * PER_ROW + c
			if r >= rows or i >= cells.size():
				line += " ".repeat(CELL)
				continue
			var id := cells[i]
			var on := _in_grid and i == _cell
			var glyph := _glyph(id)
			var worn := _is_in_use(id)
			var color := BRIGHT if on else (SOFT if worn else "#8fa3b5")
			var box := ("[%s]" if on else (" %s·" if worn else " %s ")) % glyph
			line += "[color=%s][url=g%d]%s[/url][/color] " % [color, i, box]
		made.append(line if line.length() > 0 else " ".repeat(GRID_W))
	return made


func _info_column() -> Array[String]:
	var made: Array[String] = []
	var id := _shown_id()
	var gear := GearCatalog.find(id)
	var item := ItemCatalog.find(id)
	var power := PowerCatalog.find(id)
	if power != null:
		return _power_column(power)
	if gear == null and item == null:
		made.append(_pad(" —" if _in_grid else "", INFO_W, DIM))
	else:
		made.append(_pad(" " + (gear.title if gear != null else item.title), INFO_W, BRIGHT))
		made.append(_pad(" " + _kind(gear, item), INFO_W, DIM))
		made.append(" ".repeat(INFO_W))
		for line in _numbers(gear, item):
			made.append(line)
		made.append(" ".repeat(INFO_W))
		var texts := (gear.text if gear != null else item.text).split("\n")
		for i in TEXT_LINES:
			made.append(_pad(" " + (texts[i] if i < texts.size() else ""), INFO_W, SOFT))
	while made.size() < ROWS:
		made.append(" ".repeat(INFO_W))
	return made.slice(0, ROWS)


func _power_column(power: PowerData) -> Array[String]:
	var made: Array[String] = [_pad(" " + power.title, INFO_W, BRIGHT), _pad(" %s · fôlego %d" % ["magia" if power.spell else "poder", roundi(power.stamina_cost)], INFO_W, DIM), " ".repeat(INFO_W)]
	made.append(_pad(" dano     %d" % roundi(power.damage_for(_player.progress.attributes)), INFO_W, SOFT))
	made.append(_pad(" aviso    %s s" % _num(power.windup_s), INFO_W, SOFT))
	made.append(" ".repeat(INFO_W))
	var texts := power.text.split("\n")
	for i in TEXT_LINES:
		made.append(_pad(" " + (texts[i] if i < texts.size() else ""), INFO_W, SOFT))
	while made.size() < ROWS:
		made.append(" ".repeat(INFO_W))
	return made


## O que a coluna de detalhes mostra: o quadradinho escolhido, ou o que
## está no lugar escolhido do corpo.
func _shown_id() -> StringName:
	if _in_grid:
		var cells := _cells()
		return cells[_cell] if _cell < cells.size() else &""
	return _current_id(_row)


func _kind(gear: GearData, item: ItemData) -> String:
	if item != null:
		return "utilizável · tem %d" % ItemCatalog.count_of(_player.progress, item.id)
	if gear.slot != &"hand":
		return {&"head": "cabeça", &"chest": "peito", &"hands": "mãos", &"legs": "pernas"}[gear.slot]
	return "escudo" if gear.weapon.blocks else ("só na esquerda" if gear.left_only else "arma")


## Números, com a diferença para o que está no lugar: claro o que melhora,
## apagado o que piora.
func _numbers(gear: GearData, item: ItemData) -> Array[String]:
	var made: Array[String] = []
	if item != null:
		if item.heal > 0.0:
			made.append(_pad(" cura     %d" % roundi(item.heal), INFO_W, SOFT))
		if item.damage_boost > 0.0:
			made.append(_pad(" dano     +%d%% por %ds" % [roundi(item.damage_boost * 100.0), roundi(item.boost_s)], INFO_W, SOFT))
		if item.stamina_boost > 0.0:
			made.append(_pad(" fôlego   ×%s por %ds" % [_num(item.stamina_boost), roundi(item.boost_s)], INFO_W, SOFT))
		return made
	var place := _target if _target >= 0 else (_natural_place(gear.id) if _in_grid else -1)
	var other := GearCatalog.find(_current_id(place)) if place >= 0 else null
	if other == gear:
		other = null
	var now := _player.progress.attributes
	if gear.slot != &"hand":
		made.append(_compare(" defesa   %d" % roundi(gear.defense), gear.defense - (other.defense if other != null else 0.0), true, place >= 0))
	elif not gear.weapon.blocks:
		var light := gear.weapon.light[0].damage_for(now)
		var other_light := other.weapon.light[0].damage_for(now) if other != null and not other.weapon.blocks else 0.0
		made.append(_compare(" dano     %d" % roundi(light), light - other_light, true, place >= 0 and other != null))
		made.append(_pad(" pesado   %d" % roundi(gear.weapon.heavy.damage_for(now, 1.0)), INFO_W, SOFT))
	else:
		made.append(_pad(" apara e defende", INFO_W, SOFT))
	made.append(_compare(" peso     %s" % _num(gear.weight), gear.weight - (other.weight if other != null else 0.0), false, place >= 0))
	if place >= 0 and other != gear:
		# Já em uso, só troca de lugar com o outro: o peso não muda.
		var after := _player.equipment.weight()
		if not _is_in_use(gear.id):
			after += gear.weight - (other.weight if other != null else 0.0)
		var band := LoadRules.band(after, _player.equipment.capacity())
		made.append(_pad(" carga    → %s" % LoadRules.BAND_NAMES[band], INFO_W, BRIGHT if band == LoadRules.Band.OVER else SOFT))
	return made


## `more_is_better`: defesa e dano sobem bem; peso sobe mal.
func _compare(base: String, change: float, more_is_better: bool, show: bool) -> String:
	if not show or absf(change) < 0.05:
		return _pad(base, INFO_W, SOFT)
	var better := (change > 0.0) == more_is_better
	var sign := "+" if change > 0.0 else "−"
	var text := "%s (%s%s)" % [base, sign, _num(absf(change))]
	return _pad(text, INFO_W, BRIGHT if better else DIM)


func _is_in_use(id: StringName) -> bool:
	var progress := _player.progress
	if id in progress.worn.values() or id in progress.belt:
		return true
	for hand: Fighter.Hand in progress.hands:
		if id in progress.hands[hand]:
			return true
	return false


func _glyph(id: StringName) -> String:
	var power := PowerCatalog.find(id)
	if power != null:
		return power.glyph
	if id == &"":
		return "—"
	var gear := GearCatalog.find(id)
	if gear != null:
		return gear.glyph
	return ItemCatalog.find(id).glyph


func _num(value: float) -> String:
	return ("%d" % roundi(value)) if is_equal_approx(value, roundf(value)) else ("%.1f" % value).replace(".", ",")


func _pad(content: String, width: int, color := "") -> String:
	var padded := content.left(width).rpad(width)
	return padded if color.is_empty() else "[color=%s]%s[/color]" % [color, padded]
