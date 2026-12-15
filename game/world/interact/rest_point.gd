class_name RestPoint
extends Node3D
## Ponto de descanso. Nunca usado, guarda só uma brasa; usado, a chama sobe.

signal rested(point: RestPoint)

const EMBER := 0.12

## Nome que vai para o arquivo. Não pode mudar depois de o jogo sair.
@export var id: StringName
@export var fire: Fire
## Onde o jogador aparece ao voltar: chão livre, na frente das mãos.
@export var seat_marker: Node3D

var lit := false:
	set(value):
		lit = value
		if fire != null:
			fire.level = 1.0 if lit else EMBER


func _ready() -> void:
	add_to_group(Interactor.GROUP)
	add_to_group(&"rest_point")
	lit = lit


func seat() -> Vector3:
	return seat_marker.global_position


func prompt() -> String:
	return "descansar"


func can_interact() -> bool:
	return true


func interact(player: Player) -> void:
	if player.rest_at(self):
		lit = true
		rested.emit(self)
