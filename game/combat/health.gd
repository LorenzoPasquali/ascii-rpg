class_name Health
extends RefCounted
## Vida de quem pode apanhar: jogador, bonecos e inimigos.

signal changed(current: float, maximum: float)
signal died

var maximum: float
var current: float


func _init(p_maximum: float) -> void:
	maximum = p_maximum
	current = p_maximum


func take(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return
	current = maxf(current - amount, 0.0)
	changed.emit(current, maximum)
	if is_dead():
		died.emit()


func heal(amount: float) -> void:
	if not is_dead() and amount > 0.0:
		restore(current + amount)


## Vida vinda do arquivo. Quem abre o jogo nunca abre morto.
func restore(value: float) -> void:
	current = clampf(value, 1.0, maximum)
	changed.emit(current, maximum)


## Mais ou menos vida no total, com a mesma parte cheia.
func set_maximum(value: float) -> void:
	current *= value / maximum
	maximum = value
	changed.emit(current, maximum)


func refill() -> void:
	current = maximum
	changed.emit(current, maximum)


func is_dead() -> bool:
	return current <= 0.0


func ratio() -> float:
	return current / maximum
