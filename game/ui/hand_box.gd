class_name HandBox
extends Label
## O que está numa das mãos, ao lado dos espaços de uso rápido.

const EMPTY_ALPHA := 0.4

var _player: Player
var _hand := Fighter.Hand.RIGHT


func watch(player: Player, hand: Fighter.Hand) -> void:
	_player = player
	_hand = hand
	if not player.gear_changed.is_connected(_write):
		player.gear_changed.connect(_write)
	_write()


func _write() -> void:
	var gear := _player.worn(_hand)
	var spare := _player.equipment.spare(_hand) if gear != null else null
	# A reserva fica embaixo, apagada: é a que a troca rápida põe na mão.
	text = "╭%s╮\n│ %s │\n╰─%s─╯" % ["esq" if _hand == Fighter.Hand.LEFT else "dir", gear.glyph if gear != null else " ", spare.glyph if spare != null else "─"]
	modulate.a = 1.0 if gear != null else EMPTY_ALPHA
