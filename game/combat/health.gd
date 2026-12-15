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


func refill() -> void:
	current = maximum
	changed.emit(current, maximum)


func is_dead() -> bool:
	return current <= 0.0


func ratio() -> float:
	return current / maximum
