class_name MoneyLabel
extends Label
## A moeda que ele carrega: um símbolo e um número que sobe aos poucos.

const SYMBOL := "◈"
## Em quanto tempo o número alcança o valor, não importa o tamanho.
const CATCH_UP_PER_S := 5.0

var _progress: Progress
var _shown := 0.0


func watch(progress: Progress) -> void:
	_progress = progress
	_shown = progress.money
	_write()


func shown() -> int:
	return roundi(_shown)


func _process(delta: float) -> void:
	if _progress == null or _shown == _progress.money:
		return
	var gap := _progress.money - _shown
	_shown = move_toward(_shown, _progress.money, maxf(absf(gap) * CATCH_UP_PER_S, 20.0) * delta)
	_write()


func _write() -> void:
	text = "%s %d" % [SYMBOL, shown()]
