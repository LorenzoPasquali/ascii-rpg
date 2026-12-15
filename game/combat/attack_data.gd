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
## Quanto ele avança enquanto a lâmina passa.
@export var step_m := 0.5
## Quanto os dois congelam no acerto.
@export var freeze_s := 0.05
## A lâmina sai da direita de quem bate.
@export var from_right := true

## Golpe que emenda neste sem voltar à guarda (inimigos).
@export var next: AttackData

@export_group("Só no pesado")
@export var charge_min_s := 0.0
@export var charge_max_s := 0.0
## Dano com a carga cheia.
@export var damage_full := 0.0
