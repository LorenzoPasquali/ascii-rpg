class_name Progress
extends RefCounted
## Tudo o que o jogo guarda entre uma vez e outra. Sem cena e sem arquivo:
## quem grava é o `SaveFile`.

signal changed
## Só quando muda o que ele veste ou segura.
signal equipment_changed

const FULL_LIFE := 100.0

var money := 0
## Último ponto de descanso usado; vazio, o começo.
var rest_id := &""
var life := FULL_LIFE
## Id do item -> quantidade. Quem não está aqui tem a quantidade inicial.
var counts := {}
var second_hand := false
var jump := false
var dropped_money := 0
var dropped_at := Vector3.ZERO
var dropped_area := &""
## Atributo -> pontos (ver `LevelRules`).
var attributes := LevelRules.starting()
## Onde ele está, e em que ponto da área reaparece ao reabrir o jogo (uma
## entrada ou um descanso). Área vazia: jogo novo, ou arquivo antigo.
var area := &""
var place := &""
## Área do último descanso (`rest_id`).
var rest_area := &""
## Atalhos e grades que não fecham mais.
var opened: Array[StringName] = []
## Pedaços de demônio no bolso, e os já entregues.
var pieces: Array[StringName] = []
var altars: Array[StringName] = []
## Equipamento que ele tem (ver `GearCatalog`).
var gear: Array[StringName] = [GearCatalog.FIRST_RIGHT, GearCatalog.FIRST_LEFT]
## Duas armas por mão; vazio é `&""`. A da vez é a de `active`.
var hands := {Fighter.Hand.RIGHT: [GearCatalog.FIRST_RIGHT, &""], Fighter.Hand.LEFT: [GearCatalog.FIRST_LEFT, &""]}
var active := {Fighter.Hand.RIGHT: 0, Fighter.Hand.LEFT: 0}
## Espaço do corpo -> peça; vazio é `&""`.
var worn := GearCatalog.FIRST_WORN.duplicate()
## O que está nos espaços C e V (ver `ItemCatalog`). Vazio: o de começo.
var belt: Array[StringName] = []
## Poder escolhido (ver `PowerCatalog`). Vazio: o primeiro que tiver.
var power := &""
## Magia escolhida, do mesmo jeito.
var spell := &""
## A arma da vez em cada mão.
var in_right: StringName:
	get: return hands[Fighter.Hand.RIGHT][active[Fighter.Hand.RIGHT]]
var in_left: StringName:
	get: return hands[Fighter.Hand.LEFT][active[Fighter.Hand.LEFT]]


func _init() -> void:
	for id: StringName in GearCatalog.FIRST_WORN.values():
		gear.append(id)

func earn(amount: int) -> void:
	money += maxi(amount, 0)
	changed.emit()


## Paga, se houver quanto baste. Falso: nada mudou.
func spend(amount: int) -> bool:
	if amount < 0 or amount > money:
		return false
	money -= amount
	changed.emit()
	return true


## Morreu: o que havia no bolso vai para o chão, no lugar do que já estava lá.
func drop(area: StringName, at: Vector3) -> void:
	dropped_money = money
	dropped_at = at
	dropped_area = area
	money = 0
	changed.emit()


## Devolve quanto havia no chão; a segunda chamada devolve zero.
func recover() -> int:
	var amount := dropped_money
	dropped_money = 0
	money += amount
	changed.emit()
	return amount


func open(id: StringName) -> void:
	if not is_opened(id):
		opened.append(id)
		changed.emit()


func is_opened(id: StringName) -> bool:
	return id in opened


func take_piece(demon: StringName) -> void:
	if not has_had_piece(demon):
		pieces.append(demon)
		changed.emit()


## No bolso ou já entregue: este demônio não tem mais nada a dar.
func has_had_piece(demon: StringName) -> bool:
	return demon in pieces or demon in altars


## Deixa o pedaço no altar. Falso se não o tinha: nada mudou.
func offer(demon: StringName) -> bool:
	if demon not in pieces:
		return false
	pieces.erase(demon)
	altars.append(demon)
	changed.emit()
	return true


## Guarda um equipamento. Falso se já o tinha, ou se ele não existe.
func gain(id: StringName) -> bool:
	if id in gear or GearCatalog.find(id) == null:
		return false
	gear.append(id)
	changed.emit()
	return true


## Põe na mão da vez algo que ele tem (ver `hold`).
func equip(hand: Fighter.Hand, id: StringName) -> bool:
	return hold(hand, active[hand], id)


## Põe algo num dos dois lugares de uma mão. Há um de cada: se estava em outro
## lugar, os dois trocam. A arma da vez na direita nunca fica vazia, e o que
## não cabe num lugar não vai para lá: nesses casos nada muda.
func hold(hand: Fighter.Hand, index: int, id: StringName) -> bool:
	if index < 0 or index > 1 or (id != &"" and (id not in gear or not GearCatalog.fits(id, hand))):
		return false
	var before: StringName = hands[hand][index]
	if before == id:
		return true
	var from := _where_held(id)
	if not _may_hold(hand, index, id):
		return false
	if not from.is_empty() and not _may_hold(from[0], from[1], before):
		# Saiu da direita e o que estava aqui não cabe lá: entra outra que ele tem.
		before = _spare_right(id)
		if before == &"" or not _may_hold(from[0], from[1], before):
			return false
	hands[hand][index] = id
	if not from.is_empty():
		hands[from[0]][from[1]] = before
	changed.emit()
	equipment_changed.emit()
	return true


## A outra arma da mão passa a ser a da vez. Sem outra, nada muda.
func swap(hand: Fighter.Hand) -> bool:
	var other := 1 - int(active[hand])
	if hands[hand][other] == &"":
		return false
	active[hand] = other
	changed.emit()
	equipment_changed.emit()
	return true


## Veste uma peça que ele tem, no espaço dela.
func wear(id: StringName) -> bool:
	var piece := GearCatalog.find(id)
	if id not in gear or piece == null or not GearCatalog.fits_body(id, piece.slot):
		return false
	worn[piece.slot] = id
	changed.emit()
	equipment_changed.emit()
	return true


func take_off(slot: StringName) -> bool:
	if slot not in worn or worn[slot] == &"":
		return false
	worn[slot] = &""
	changed.emit()
	equipment_changed.emit()
	return true


## Mão e lugar onde está, ou vazio.
func _where_held(id: StringName) -> Array:
	if id == &"":
		return []
	for hand: Fighter.Hand in hands:
		for i in 2:
			if hands[hand][i] == id:
				return [hand, i]
	return []


## Uma arma para a direita que não está em mão nenhuma.
func _spare_right(taken: StringName) -> StringName:
	for id in gear:
		if id != taken and _where_held(id).is_empty() and GearCatalog.fits(id, Fighter.Hand.RIGHT):
			return id
	return &""


func _may_hold(hand: Fighter.Hand, index: int, id: StringName) -> bool:
	if id == &"":
		return not (hand == Fighter.Hand.RIGHT and index == active[hand])
	return GearCatalog.fits(id, hand)

## O poder que o botão usa: o escolhido, se a parte já voltou; senão o
## primeiro que tiver; vazio sem nenhum.
func chosen_power() -> StringName:
	var open := PowerCatalog.unlocked(altars)
	if power in open:
		return power
	return open[0] if not open.is_empty() else &""


func chosen_spell() -> StringName:
	var open := PowerCatalog.spells(altars)
	if spell in open:
		return spell
	return open[0] if not open.is_empty() else &""


func choose_spell(id: StringName) -> bool:
	if id not in PowerCatalog.spells(altars):
		return false
	spell = id
	changed.emit()
	return true


func choose_power(id: StringName) -> bool:
	if id not in PowerCatalog.unlocked(altars):
		return false
	power = id
	changed.emit()
	return true


func to_dict() -> Dictionary:
	var plain_counts := {}
	for id: StringName in counts:
		plain_counts[String(id)] = counts[id]
	var plain_attributes := {}
	for id: StringName in attributes:
		plain_attributes[String(id)] = attributes[id]
	return {
		"money": money,
		"rest_id": String(rest_id),
		"life": life,
		"counts": plain_counts,
		"attributes": plain_attributes,
		"second_hand": second_hand,
		"jump": jump,
		"dropped_money": dropped_money,
		"dropped_at": [dropped_at.x, dropped_at.y, dropped_at.z],
		"dropped_area": String(dropped_area),
		"area": String(area),
		"place": String(place),
		"rest_area": String(rest_area),
		"opened": opened.map(func(id: StringName) -> String: return String(id)),
		"pieces": pieces.map(func(id: StringName) -> String: return String(id)),
		"altars": altars.map(func(id: StringName) -> String: return String(id)),
		"gear": gear.map(func(id: StringName) -> String: return String(id)),
		"hands": {"right": hands[Fighter.Hand.RIGHT].map(func(id: StringName) -> String: return String(id)), "left": hands[Fighter.Hand.LEFT].map(func(id: StringName) -> String: return String(id))},
		"active": {"right": active[Fighter.Hand.RIGHT], "left": active[Fighter.Hand.LEFT]},
		"worn": _plain(worn),
		"power": String(power),
		"spell": String(spell),
		"belt": belt.map(func(id: StringName) -> String: return String(id)),
	}


## O arquivo pode vir torto: cada valor estranho vira um valor seguro.
static func from_dict(data: Dictionary) -> Progress:
	var made := Progress.new()
	made.money = _count(data.get("money"))
	made.rest_id = _name(data.get("rest_id"))
	made.life = maxf(_number(data.get("life"), FULL_LIFE), 0.0)
	var saved_counts: Variant = data.get("counts")
	if saved_counts is Dictionary:
		for id: Variant in saved_counts:
			made.counts[StringName(str(id))] = _count(saved_counts[id])
	var saved_attributes: Variant = data.get("attributes")
	if saved_attributes is Dictionary:
		for id in LevelRules.ATTRIBUTES:
			var value := _number(saved_attributes.get(String(id)), LevelRules.START)
			made.attributes[id] = int(clampf(value, LevelRules.START, LevelRules.MAX))
	made.second_hand = data.get("second_hand") is bool and data["second_hand"]
	made.jump = data.get("jump") is bool and data["jump"]
	made.dropped_area = _name(data.get("dropped_area"))
	made.area = _name(data.get("area"))
	made.place = _name(data.get("place"))
	made.rest_area = _name(data.get("rest_area"))
	made.opened = _names(data.get("opened"))
	made.pieces = _names(data.get("pieces"))
	made.altars = _names(data.get("altars"))
	for id in _names(data.get("gear")):
		made.gain(id)
	for id: StringName in GearCatalog.FIRST_WORN.values():
		made.gain(id)
	made._read_hands(data)
	made.power = _name(data.get("power"))
	made.spell = _name(data.get("spell"))
	var saved_belt := _names(data.get("belt"))
	if saved_belt.size() == ItemCatalog.FIRST_BELT.size() and saved_belt.all(func(id: StringName) -> bool: return ItemCatalog.find(id) != null):
		made.belt = saved_belt
	var saved_worn: Variant = data.get("worn")
	if saved_worn is Dictionary:
		for slot: StringName in made.worn:
			var id := _name(saved_worn.get(String(slot)))
			made.worn[slot] = id if id in made.gear and GearCatalog.fits_body(id, slot) else &""
	var at: Variant = data.get("dropped_at")
	if at is Array and at.size() == 3 and at.all(_is_number):
		made.dropped_at = Vector3(at[0], at[1], at[2])
		made.dropped_money = _count(data.get("dropped_money"))
	return made


## Arquivo novo: duas por mão. Antigo (até a Fase 9a): só `in_right` e `in_left`.
func _read_hands(data: Dictionary) -> void:
	var saved: Variant = data.get("hands")
	var places := {Fighter.Hand.RIGHT: [_name(data.get("in_right")), &""], Fighter.Hand.LEFT: [_name(data.get("in_left")), &""]}
	if saved is Dictionary:
		for hand: Fighter.Hand in places:
			var pair: Variant = saved.get("right" if hand == Fighter.Hand.RIGHT else "left")
			if pair is Array:
				for i in mini(pair.size(), 2):
					places[hand][i] = _name(pair[i])
	var saved_active: Variant = data.get("active")
	for hand: Fighter.Hand in places:
		var key := "right" if hand == Fighter.Hand.RIGHT else "left"
		var index := int(_number(saved_active.get(key), 0.0)) if saved_active is Dictionary else 0
		active[hand] = 0
		hands[hand] = [hands[hand][0], &""]
		# Primeiro a da vez, para a direita nunca ficar vazia.
		for i in [index, 1 - index] if index in [0, 1] else [0, 1]:
			var id: StringName = places[hand][i]
			if id != &"" and _where_held(id).is_empty() and id in gear and GearCatalog.fits(id, hand):
				hands[hand][i] = id
		if hands[hand][index if index in [0, 1] else 0] != &"":
			active[hand] = index if index in [0, 1] else 0
		if hands[hand][active[hand]] == &"" and hand == Fighter.Hand.LEFT:
			hands[hand][active[hand]] = GearCatalog.FIRST_LEFT if _where_held(GearCatalog.FIRST_LEFT).is_empty() else &""


static func _plain(names: Dictionary) -> Dictionary:
	var made := {}
	for key: StringName in names:
		made[String(key)] = String(names[key])
	return made


static func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


static func _number(value: Variant, otherwise: float) -> float:
	return float(value) if _is_number(value) else otherwise


static func _count(value: Variant) -> int:
	return clampi(int(_number(value, 0.0)), 0, 999_999_999)


static func _name(value: Variant) -> StringName:
	return StringName(value) if value is String else &""


static func _names(value: Variant) -> Array[StringName]:
	var made: Array[StringName] = []
	if value is Array:
		for entry: Variant in value:
			if entry is String and entry != "" and StringName(entry) not in made:
				made.append(StringName(entry))
	return made
