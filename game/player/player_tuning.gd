class_name PlayerTuning
extends Resource
## Números do movimento num lugar só, para ajustar sem mexer no código.

@export_group("Andar e correr")
@export var walk_mps := 4.0
@export var run_mps := 6.5
@export var accel := 40.0
@export var brake := 50.0
@export var air_accel := 12.0

@export_group("Esquiva")
@export var dodge_m := 4.0
@export var dodge_s := 0.45
## Janela em que nenhum golpe acerta, contada do começo da esquiva.
@export var dodge_safe_from_s := 0.05
@export var dodge_safe_to_s := 0.30
## Leve e pesada: distância, tempo, e de quando a quando passa pelos golpes.
## A média é a de cima.
@export var dodge_light := Vector4(4.6, 0.40, 0.04, 0.32)
@export var dodge_heavy := Vector4(2.8, 0.55, 0.08, 0.30)

@export_group("Pulo")
@export var jump_m := 1.2
@export var gravity := 22.0
## Ainda pode pular este tempo depois de sair da beirada.
@export var coyote_s := 0.10
## Um pedido adiantado vale por este tempo.
@export var buffer_s := 0.12

@export_group("Stamina")
@export var dodge_cost := 25.0
@export var jump_cost := 15.0
@export var run_cost_per_s := 12.0
@export var regen_per_s := 30.0
@export var regen_delay_s := 0.8
## Quem zerou correndo só volta a correr a partir daqui.
@export var run_again_at := 20.0
