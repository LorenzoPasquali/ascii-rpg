class_name AttackData
extends Resource
## Tempos e números de um golpe.

## Nome da pose em `AttackPoses`.
@export var pose: StringName
@export var windup_s := 0.2
@export var active_s := 0.12
@export var recover_s := 0.3
@export var damage := 20.0
@export var stamina_cost := 18.0
@export var reach_m := 2.0
@export var arc_deg := 130.0
## Largura do que bate, no giro: só pega onde o rabo está passando. Zero:
## pega em todo o leque que a lâmina já abriu.
@export var width_deg := 0.0
## Quanto ele avança enquanto a lâmina passa.
@export var step_m := 0.5
## Quanto os dois congelam no acerto.
@export var freeze_s := 0.05
## Joga quem apanha até esta distância.
@export var launch_m := 0.0
## Num chefe: escudo levantado na hora devolve este golpe. Inimigo comum se
## apara sempre.
@export var parryable := false
## Numa combinação de chefe, só sai desta parte da luta em diante.
@export var from_phase := 1
## A lâmina sai da direita de quem bate.
@export var from_right := true

## Golpe que emenda neste sem voltar à guarda (inimigos).
@export var next: AttackData

@export_group("Atributos")
## Quanto o dano cresce por ponto: 0.05 é 5%.
@export var strength_scale := 0.0
@export var dexterity_scale := 0.0

@export_group("Só no pesado")
@export var charge_min_s := 0.0
@export var charge_max_s := 0.0
## Dano com a carga cheia.
@export var damage_full := 0.0


## `carried` vai de 0 a 1: quanto o pesado carregou.
func damage_for(attributes: Dictionary, carried := 0.0) -> float:
	var base := lerpf(damage, damage_full, carried) if charge_max_s > 0.0 else damage
	return base * (1.0
			+ strength_scale * LevelRules.effective(attributes.get(&"strength", LevelRules.START))
			+ dexterity_scale * LevelRules.effective(attributes.get(&"dexterity", LevelRules.START)))
