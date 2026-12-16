class_name LoadRules
extends RefCounted
## Peso e defesa, em contas: quanto ele aguenta vestir, em que faixa está e
## quanto a armadura tira de cada golpe.

## Leve, média e pesada mudam a esquiva; acima do limite, nem esquiva nem corre.
enum Band { LIGHT, MEDIUM, HEAVY, OVER }

const START_CAPACITY := 40.0
const PER_ENDURANCE := 1.5
## Até que parte do limite vale cada faixa.
const LIGHT_UP_TO := 0.3
const MEDIUM_UP_TO := 0.7
## Nenhuma armadura tira mais que isto.
const MAX_DEFENSE := 80.0
const BAND_NAMES := {Band.LIGHT: "leve", Band.MEDIUM: "média", Band.HEAVY: "pesada", Band.OVER: "pesada demais"}


static func capacity(endurance: int) -> float:
	return START_CAPACITY + PER_ENDURANCE * maxf(endurance - LevelRules.START, 0)


static func band(load: float, limit: float) -> Band:
	var share := load / maxf(limit, 0.001)
	if share <= LIGHT_UP_TO + 0.0001:
		return Band.LIGHT
	if share <= MEDIUM_UP_TO + 0.0001:
		return Band.MEDIUM
	if share <= 1.0 + 0.0001:
		return Band.HEAVY
	return Band.OVER


## `defense` é a porcentagem tirada do dano.
static func absorbed(damage: float, defense: float) -> float:
	return damage * (1.0 - clampf(defense, 0.0, MAX_DEFENSE) / 100.0)
