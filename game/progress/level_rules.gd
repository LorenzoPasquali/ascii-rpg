class_name LevelRules
extends RefCounted
## As contas de nível e atributos, num lugar só. Cada ponto é um nível.

const ATTRIBUTES: Array[StringName] = [&"vigor", &"endurance", &"strength", &"dexterity", &"voice"]
const START := 10
const MAX := 50
## Daqui para cima, cada ponto vale a metade.
const SOFT := 30
const FIRST_COST := 100.0
const COST_GROWTH := 1.12
const LIFE := 100.0
const LIFE_PER_POINT := 8.0
const STAMINA := 100.0
const STAMINA_PER_POINT := 4.0


static func starting() -> Dictionary:
	var made := {}
	for attribute in ATTRIBUTES:
		made[attribute] = START
	return made


## Preço para sair de `level` e chegar ao seguinte.
static func cost(level: int) -> int:
	return roundi(FIRST_COST * pow(COST_GROWTH, level - 1))


static func level(attributes: Dictionary) -> int:
	var points := 1
	for attribute in ATTRIBUTES:
		points += int(attributes.get(attribute, START)) - START
	return points


## Pontos acima do começo, já com o desconto dos altos.
static func effective(value: int) -> float:
	return minf(value, SOFT) - START + maxf(value - SOFT, 0.0) * 0.5


static func life(vigor: int) -> float:
	return LIFE + LIFE_PER_POINT * effective(vigor)


static func stamina(endurance: int) -> float:
	return STAMINA + STAMINA_PER_POINT * effective(endurance)
