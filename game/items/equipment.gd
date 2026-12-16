class_name Equipment
extends RefCounted
## O que ele veste e segura, lido do `Progress`: carga, faixa e defesa.

signal changed

## Espaços do corpo, de cima para baixo.
const BODY: Array[StringName] = [&"head", &"chest", &"hands", &"legs"]

var progress: Progress


func _init(p_progress: Progress) -> void:
	progress = p_progress
	progress.equipment_changed.connect(changed.emit)


func in_slot(slot: StringName) -> GearData:
	return GearCatalog.find(progress.worn.get(slot, &""))


func active(hand: Fighter.Hand) -> GearData:
	return GearCatalog.find(progress.hands[hand][progress.active[hand]])


## A outra arma da mão; `null` se não há.
func spare(hand: Fighter.Hand) -> GearData:
	return GearCatalog.find(progress.hands[hand][1 - int(progress.active[hand])])


func wear(id: StringName) -> bool:
	return progress.wear(id)


func take_off(slot: StringName) -> bool:
	return progress.take_off(slot)


func hold(hand: Fighter.Hand, index: int, id: StringName) -> bool:
	return progress.hold(hand, index, id)


func swap(hand: Fighter.Hand) -> bool:
	return progress.swap(hand)


## O que pesa: tudo o que está vestido e as duas armas de cada mão.
func weight() -> float:
	var total := 0.0
	for gear in _carried():
		total += gear.weight
	return total


func capacity() -> float:
	return LoadRules.capacity(progress.attributes.get(&"endurance", LevelRules.START))


func band() -> LoadRules.Band:
	return LoadRules.band(weight(), capacity())


## Todas as malhas trocadas pelo que está vestido.
func looks() -> Dictionary[String, Mesh]:
	var made: Dictionary[String, Mesh] = {}
	for slot in BODY:
		var piece := in_slot(slot)
		if piece != null:
			made.merge(piece.looks, true)
	return made


func defense() -> float:
	var total := 0.0
	for slot in BODY:
		var piece := in_slot(slot)
		if piece != null:
			total += piece.defense
	return total


func _carried() -> Array[GearData]:
	var found: Array[GearData] = []
	for slot in BODY:
		if in_slot(slot) != null:
			found.append(in_slot(slot))
	for hand: Fighter.Hand in progress.hands:
		for id: StringName in progress.hands[hand]:
			if GearCatalog.find(id) != null:
				found.append(GearCatalog.find(id))
	return found
