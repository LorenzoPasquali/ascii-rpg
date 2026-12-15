class_name LevelDraft
extends RefCounted
## Pontos escolhidos e ainda não pagos. Jogar fora não custa nada.

signal changed

var _progress: Progress
## Atributo -> pontos a mais.
var _extra := {}


func _init(progress: Progress) -> void:
	_progress = progress


func value(attribute: StringName) -> int:
	return _progress.attributes[attribute] + int(_extra.get(attribute, 0))


## Como os atributos vão ficar.
func result() -> Dictionary:
	var made := {}
	for attribute in LevelRules.ATTRIBUTES:
		made[attribute] = value(attribute)
	return made


func points() -> int:
	var sum := 0
	for count: int in _extra.values():
		sum += count
	return sum


func is_empty() -> bool:
	return points() == 0


func total_cost() -> int:
	var from := LevelRules.level(_progress.attributes)
	var sum := 0
	for i in points():
		sum += LevelRules.cost(from + i)
	return sum


## Preço do próximo ponto, além dos já escolhidos.
func next_cost() -> int:
	return LevelRules.cost(LevelRules.level(_progress.attributes) + points())


func can_add(attribute: StringName) -> bool:
	return value(attribute) < LevelRules.MAX and total_cost() + next_cost() <= _progress.money


func can_remove(attribute: StringName) -> bool:
	return int(_extra.get(attribute, 0)) > 0


func add(attribute: StringName) -> bool:
	if not can_add(attribute):
		return false
	_extra[attribute] = int(_extra.get(attribute, 0)) + 1
	changed.emit()
	return true


func remove(attribute: StringName) -> bool:
	if not can_remove(attribute):
		return false
	_extra[attribute] -= 1
	changed.emit()
	return true


## Paga e guarda. A segunda chamada não encontra nada para pagar.
func confirm() -> bool:
	if is_empty():
		return false
	var wanted := result()
	if not _progress.spend(total_cost()):
		return false
	_extra.clear()
	for attribute: StringName in wanted:
		_progress.attributes[attribute] = wanted[attribute]
	_progress.changed.emit()
	changed.emit()
	return true
