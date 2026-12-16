class_name BossData
extends Resource
## Números de um chefe.

## Nome na barra de vida.
@export var title := ""
@export var life := 400.0
## Quanto paga ao morrer.
@export var money := 0
@export var walk_mps := 1.6
@export var turn_deg_per_s := 120.0
## Perto assim, para de andar.
@export var stop_m := 2.0

@export_group("Golpes")
@export var moves: Array[BossMove] = []
@export var wait_min_s := 0.6
@export var wait_max_s := 1.4

@export_group("Segunda parte")
## Com esta fração da vida, ele urra e muda. Zero: não tem segunda parte.
@export var phase_2_at := 0.0
## Quanto sobra da espera entre os golpes depois do urro.
@export var phase_2_wait := 0.5
@export var phase_2_windup := 0.85

@export_group("Corpo")
## Quanto a mais a cabeça leva: 0.3 é 30%.
@export var head_bonus := 0.0
@export var radius_m := 0.6
@export var height_m := 2.5
