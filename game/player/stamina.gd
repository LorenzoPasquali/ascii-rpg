class_name Stamina
extends RefCounted
## Fôlego para agir. Como nos souls: com qualquer resto a ação sai, e o que
## faltar é perdoado. Depois de um gasto, espera um pouco e recupera sozinha.

signal changed(current: float, maximum: float)

var maximum: float
var current: float

var _regen_per_s: float
var _regen_delay_s: float
var _wait_s := 0.0
var _boost := 1.0
var _boost_s := 0.0


func _init(p_maximum: float, regen_per_s: float, regen_delay_s: float) -> void:
	maximum = p_maximum
	current = p_maximum
	_regen_per_s = regen_per_s
	_regen_delay_s = regen_delay_s


## Gasta se houver qualquer stamina; devolve se a ação pode sair.
func try_spend(cost: float) -> bool:
	if current <= 0.0:
		return false
	drain(cost)
	return true


func drain(amount: float) -> void:
	_wait_s = _regen_delay_s
	_set_current(current - amount)


## Recupera `times` vezes mais rápido por um tempo. Outra dose recomeça a conta.
## Devolve o que foi gasto num golpe que não saiu.
func restore(amount: float) -> void:
	_set_current(minf(current + maxf(amount, 0.0), maximum))


func boost(times: float, seconds: float) -> void:
	_boost = times
	_boost_s = seconds


func is_boosted() -> bool:
	return _boost_s > 0.0


func end_boost() -> void:
	_boost_s = 0.0


func tick(delta: float) -> void:
	var rate := _regen_per_s * (_boost if _boost_s > 0.0001 else 1.0)
	_boost_s = maxf(_boost_s - delta, 0.0)
	if _wait_s > 0.0:
		_wait_s = maxf(_wait_s - delta, 0.0)
		# Sobra de conta com vírgula não pode custar mais um quadro de espera.
		if _wait_s < 0.0001:
			_wait_s = 0.0
		return
	_set_current(current + rate * delta)


## Mais ou menos fôlego no total, com a mesma parte cheia.
func set_maximum(value: float) -> void:
	current *= value / maximum
	maximum = value
	changed.emit(current, maximum)


func refill() -> void:
	current = maximum
	changed.emit(current, maximum)


func ratio() -> float:
	return current / maximum


func _set_current(value: float) -> void:
	var clamped := clampf(value, 0.0, maximum)
	if clamped == current:
		return
	current = clamped
	changed.emit(current, maximum)
