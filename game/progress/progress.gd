class_name Progress
extends RefCounted
## Tudo o que o jogo guarda entre uma vez e outra. Sem cena e sem arquivo:
## quem grava é o `SaveFile`.

signal changed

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
	var at: Variant = data.get("dropped_at")
	if at is Array and at.size() == 3 and at.all(_is_number):
		made.dropped_at = Vector3(at[0], at[1], at[2])
		made.dropped_money = _count(data.get("dropped_money"))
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
