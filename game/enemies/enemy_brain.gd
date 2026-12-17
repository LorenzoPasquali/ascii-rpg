class_name EnemyBrain
extends RefCounted
## O que o inimigo decide fazer, sem cena: recebe o que ele percebe e diz o
## estado, o golpe e a velocidade.

signal attack_started
signal swung
signal died

enum State { PATROL, ALERT, CHASE, CIRCLE, WINDUP, ACTIVE, RECOVER, STAGGER, RETURN, DEAD, PARRIED, GRABBED, DOWN, BURIED, RISING, COLLAPSED }

const ALERT_S := 0.35
const STAGGER_S := 0.4
## Golpe aparado: cambaleia de guarda aberta, e o próximo golpe vale mais.
const PARRIED_S := 1.6
const RIPOSTE := 3.0
## Batido no chão pelo agarrão: caído este tempo, sem atacar.
const DOWN_S := 1.2
## Desmontado, antes de se juntar de novo.
const COLLAPSE_S := 3.0
## Subindo da lama: é o aviso de que ele vai atacar.
const RISE_S := 0.6
const POISE_S := 0.5
const DEAD_S := 2.5
## Perto assim, quem não pode atacar rodeia.
const CIRCLE_M := 3.0
const CIRCLE_SLACK_M := 0.8
## Perto assim, já pede a vez.
const ASK_M := 4.5
## Depois desta parte do aviso, o golpe não muda mais de rumo.
const AIM_UNTIL := 0.8
const HOME_M := 0.6
const STAGGER_MPS := 2.6

var state := State.PATROL
## 0 a 1 dentro do estado atual.
var progress := 0.0
var attack: AttackData
## Quanto do arco já passou neste quadro; -1 fora do golpe.
var swing_progress := -1.0
## Para onde ele olha; no tombo e na morte, para onde foi empurrado.
var direction := Vector3.BACK
var push := Vector3.ZERO

var _data: EnemyData
var _health: Health
var _rng: RandomNumberGenerator
var _time := 0.0
var _length := 0.0
var _moved := 0.0
var _unseen := 0.0
var _wait := 0.0
var _poise := 0.0
var _choice := 0
## Já voltou uma vez.
var _rebuilt := false


func _init(data: EnemyData, health: Health, rng: RandomNumberGenerator) -> void:
	_data = data
	_health = health
	_rng = rng
	_choose()
	if data.buried:
		state = State.BURIED


## `may_attack`: está com a vez de atacar.
func step(sees: bool, distance_m: float, from_home_m: float, may_attack: bool, delta: float) -> void:
	var before := progress
	_time += delta
	progress = clampf(_time / _length, 0.0, 1.0) if _length > 0.0 else 0.0
	_moved = progress - before
	swing_progress = -1.0
	_unseen = 0.0 if sees else _unseen + delta
	_wait = maxf(_wait - delta, 0.0)
	_poise = maxf(_poise - delta, 0.0)
	match state:
		State.PATROL:
			if sees:
				_enter(State.ALERT, ALERT_S)
		State.ALERT:
			if _done():
				_enter(State.CHASE)
		State.CHASE, State.CIRCLE:
			_step_hunt(distance_m, from_home_m, may_attack)
		State.WINDUP:
			if _done():
				_enter(State.ACTIVE, attack.active_s)
				swung.emit()
		State.ACTIVE:
			swing_progress = progress
			if _done():
				if attack.next != null:
					attack = attack.next
					_enter(State.WINDUP, attack.windup_s, true)
				else:
					_enter(State.RECOVER, attack.recover_s, true)
		State.RECOVER:
			if _done():
				_rest()
				_enter(State.CHASE, 0.0, true)
		State.STAGGER, State.PARRIED, State.DOWN:
			if _done():
				_enter(State.CHASE, 0.0, true)
		State.RETURN:
			if from_home_m <= HOME_M:
				_enter(State.BURIED if _data.buried else State.PATROL)
		State.COLLAPSED:
			if _done():
				_health.heal(_health.maximum * 0.5 - _health.current)
				_enter(State.RISING, RISE_S)
		State.BURIED:
			# Não precisa ver: sente quem pisa perto.
			if distance_m <= _data.rise_m:
				_enter(State.RISING, RISE_S)
		State.RISING:
			if _done():
				_enter(State.CHASE)


## Um golpe chegou. Devolve se contou: morto ou voltando ao posto, não conta.
func receive(hit: Hit) -> bool:
	if state in [State.DEAD, State.RETURN, State.GRABBED, State.BURIED]:
		return false
	_unseen = 0.0
	push = hit.direction
	if state == State.COLLAPSED:
		# Espalhar os ossos caídos acaba com ele.
		_health.take(_health.current)
		_enter(State.DEAD, DEAD_S)
		died.emit()
		return true
	if _data.revives and not _rebuilt and not hit.heavy and state != State.PARRIED and hit.damage >= _health.current:
		_rebuilt = true
		_health.take(_health.current - 1.0)
		swing_progress = -1.0
		_enter(State.COLLAPSED, COLLAPSE_S)
		return true
	var riposte := state == State.PARRIED
	_health.take(hit.damage * (RIPOSTE if riposte else 1.0))
	var thrown := hit.launch_m > 0.0
	if _health.is_dead():
		_enter(State.DEAD, DEAD_S)
		died.emit()
	elif thrown:
		# Jogado longe: cai e levanta; a distância está em `push`.
		push = hit.direction * hit.launch_m
		_enter(State.DOWN, DOWN_S)
	elif riposte:
		_enter(State.STAGGER, STAGGER_S)
	elif _poise <= 0.0 and (hit.heavy or not _data.needs_heavy_to_stagger):
		_poise = STAGGER_S + POISE_S
		_enter(State.STAGGER, STAGGER_S)
	elif state == State.PATROL:
		_enter(State.ALERT, ALERT_S)
	return true


## Foi agarrado: fica pendurado até baterem com ele no chão ou soltarem.
func grabbed() -> void:
	if state == State.DEAD:
		return
	swing_progress = -1.0
	_enter(State.GRABBED)


func slammed(damage: float) -> void:
	if state != State.GRABBED:
		return
	_health.take(damage)
	push = Vector3.ZERO
	if _health.is_dead():
		_enter(State.DEAD, DEAD_S)
		died.emit()
	else:
		_enter(State.DOWN, DOWN_S)


## Soltaram sem bater: só cambaleia.
func released() -> void:
	if state == State.GRABBED:
		_enter(State.STAGGER, STAGGER_S)


## O escudo devolveu o golpe.
func parried() -> void:
	if state == State.DEAD:
		return
	swing_progress = -1.0
	_enter(State.PARRIED, PARRIED_S)


## Quer a vez de atacar?
func wants_turn(distance_m: float) -> bool:
	return is_attacking() or (state in [State.CHASE, State.CIRCLE] and _wait <= 0.0 and distance_m <= ASK_M)


func is_attacking() -> bool:
	return state in [State.WINDUP, State.ACTIVE]


func is_hunting() -> bool:
	return state not in [State.PATROL, State.RETURN, State.DEAD, State.BURIED]


func can_turn() -> bool:
	if state == State.WINDUP:
		return progress < AIM_UNTIL
	return state not in [State.ACTIVE, State.RECOVER, State.STAGGER, State.DEAD, State.PARRIED, State.GRABBED, State.DOWN, State.COLLAPSED]


func speed() -> float:
	match state:
		State.PATROL, State.CIRCLE: return _data.walk_mps
		State.CHASE, State.RETURN: return _data.chase_mps
	return 0.0


## Velocidade que o golpe, o recuo ou o tombo impõe; `null` se ele anda sozinho.
func forced_velocity(delta: float) -> Variant:
	if swing_progress >= 0.0:
		return direction * attack.step_m * _moved / delta
	match state:
		State.RECOVER: return direction * -_data.back_off_m * _moved / delta
		State.STAGGER: return push * STAGGER_MPS * pow(1.0 - progress, 2.0)
		# A área da curva dá a distância em `push`.
		State.DOWN: return push * 7.5 * pow(1.0 - minf(progress * 3.0, 1.0), 2.0)
		State.PARRIED: return push * STAGGER_MPS * 0.6 * pow(1.0 - minf(progress * 2.0, 1.0), 2.0)
		State.DEAD: return push * STAGGER_MPS * pow(1.0 - minf(progress * 3.0, 1.0), 2.0)
	return null


## Desiste: o jogador morreu, sumiu ou não há caminho.
func forget() -> void:
	if is_hunting():
		_health.refill()
		_enter(State.RETURN)


## Não conseguiu chegar a tempo: deixa a vez para outro.
func give_up_turn() -> void:
	_rest()


func _step_hunt(distance_m: float, from_home_m: float, may_attack: bool) -> void:
	if _unseen >= _data.forget_s or from_home_m > _data.leash_m:
		forget()
	elif may_attack and _wait <= 0.0:
		if distance_m <= _data.attack_ranges_m[_choice]:
			attack = _data.attacks[_choice]
			_enter(State.WINDUP, attack.windup_s)
			attack_started.emit()
		elif state == State.CIRCLE:
			_enter(State.CHASE)
	elif state == State.CHASE and distance_m <= CIRCLE_M:
		_enter(State.CIRCLE)
	elif state == State.CIRCLE and distance_m > CIRCLE_M + CIRCLE_SLACK_M:
		_enter(State.CHASE)


func _rest() -> void:
	_wait = _rng.randf_range(_data.wait_min_s, _data.wait_max_s)
	_choose()


func _choose() -> void:
	_choice = _rng.randi_range(0, _data.attacks.size() - 1)


## `keep_move`: o último passo do golpe ainda conta neste quadro.
func _enter(next: State, length := 0.0, keep_move := false) -> void:
	state = next
	_time = 0.0
	_length = length
	progress = 0.0
	if not keep_move:
		_moved = 0.0
		swing_progress = -1.0


func _done() -> bool:
	return _time >= _length - 0.0001
