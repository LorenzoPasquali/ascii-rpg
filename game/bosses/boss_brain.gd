class_name BossBrain
extends RefCounted
## O que o chefe decide fazer, sem cena: recebe a que distância e de que lado
## o jogador está e diz o estado e o golpe.

signal move_started(move: BossMove)
signal swung
signal phase_changed
signal died

enum State { SLEEP, WALK, WINDUP, ACTIVE, RECOVER, ROAR, DEAD, STAGGER }

const ROAR_S := 1.5
## Golpe aparado: guarda aberta, e o próximo golpe nele vale mais.
const STAGGER_S := 1.3
const RIPOSTE := 2.0
const DEAD_S := 4.0
## Antes do primeiro golpe da luta.
const WAKE_S := 1.2
## Nenhum aviso fica mais curto que isto.
const MIN_WINDUP_S := 0.45
## Depois desta parte do aviso, o golpe não muda mais de rumo.
const AIM_UNTIL := 0.8
## Além deste ângulo, o jogador está atrás dele.
const BEHIND_DEG := 110.0
const BEHIND_S := 2.0
## Parado sem poder bater por este tempo, aceita emendar rabo e fogo.
const PATIENCE_S := 1.5
## Parte da volta a partir da qual sai o golpe que emenda.
const FOLLOW_FROM := 0.4

var state := State.SLEEP
## 0 a 1 dentro do estado atual.
var progress := 0.0
## 1 até o urro, 2 depois.
var phase := 1
var move: BossMove
## A parte do golpe que está saindo: muda nos golpes duplos.
var attack: AttackData
## Quanto do golpe já passou neste quadro; -1 fora dele.
var swing_progress := -1.0

var _data: BossData
var _health: Health
var _rng: RandomNumberGenerator
var _time := 0.0
var _length := 0.0
var _moved := 0.0
var _wait := 0.0
var _idle := 0.0
var _behind := 0.0
var _distance := INF
var _angle := 0.0
## Quanto falta para cada golpe poder sair de novo.
var _cooldowns := {}
## Os dois últimos golpes.
var _last: Array[BossMove] = []
var _riposted := false


func _init(data: BossData, health: Health, rng: RandomNumberGenerator) -> void:
	_data = data
	_health = health
	_rng = rng


func wake() -> void:
	if state == State.SLEEP:
		_wait = WAKE_S
		_enter(State.WALK)


## Volta ao começo da luta, com a vida cheia.
func sleep() -> void:
	_health.refill()
	phase = 1
	move = null
	attack = null
	_last.clear()
	_cooldowns.clear()
	_behind = 0.0
	_enter(State.SLEEP)


## `angle_deg`: quanto o jogador está fora da frente dele, com sinal.
func step(distance_m: float, angle_deg: float, delta: float) -> void:
	var before := progress if state == State.ACTIVE else 0.0
	_distance = distance_m
	_angle = absf(angle_deg)
	_time += delta
	progress = clampf(_time / _length, 0.0, 1.0) if _length > 0.0 else 0.0
	swing_progress = -1.0
	_moved = 0.0
	_behind = _behind + delta if _angle > BEHIND_DEG else 0.0
	for key: BossMove in _cooldowns:
		_cooldowns[key] -= delta
	match state:
		State.WALK:
			_wait -= delta
			if _wait <= 0.0:
				_idle += delta
				var next := _pick()
				if next != null:
					_start(next)
		State.WINDUP:
			if _done():
				_enter(State.ACTIVE, attack.active_s)
				swung.emit()
		State.ACTIVE:
			swing_progress = progress
			_moved = progress - before
			if _done():
				if attack.next != null and attack.next.from_phase <= phase:
					attack = attack.next
					_enter(State.WINDUP, attack.windup_s, true)
				else:
					_enter(State.RECOVER, attack.recover_s, true)
		State.RECOVER:
			var next := _follow() if progress >= FOLLOW_FROM else null
			if next != null:
				_start(next)
			elif _done():
				_rest()
		State.ROAR, State.STAGGER:
			if _done():
				_rest()


## Um golpe chegou. Devolve se contou.
func receive(hit: Hit, on_head: bool) -> bool:
	if state in [State.SLEEP, State.ROAR, State.DEAD]:
		return false
	var damage := hit.damage * (1.0 + _data.head_bonus if on_head else 1.0)
	if state == State.STAGGER and not _riposted:
		_riposted = true
		damage *= RIPOSTE
	var half := _data.life * _data.phase_2_at
	if phase == 1 and half > 0.0 and _health.current - damage <= half:
		# Por mais forte que seja o golpe, a segunda parte sempre acontece.
		_health.take(maxf(_health.current - half, 0.0))
		phase = 2
		_enter(State.ROAR, ROAR_S)
		phase_changed.emit()
		return true
	_health.take(damage)
	if _health.is_dead():
		_enter(State.DEAD, DEAD_S)
		died.emit()
	return true


## O escudo devolveu o golpe: a combinação para aqui.
func parried() -> void:
	if state in [State.SLEEP, State.ROAR, State.DEAD]:
		return
	swing_progress = -1.0
	_riposted = false
	_enter(State.STAGGER, STAGGER_S)


func is_fighting() -> bool:
	return state not in [State.SLEEP, State.DEAD]


func can_turn() -> bool:
	if state == State.WINDUP:
		return move.kind != BossMove.Kind.SPIN and progress < AIM_UNTIL
	return state == State.WALK


func speed() -> float:
	return _data.walk_mps if state == State.WALK and _distance > _data.stop_m else 0.0


## Quanto o golpe o leva à frente neste quadro, em metros.
func advance_m() -> float:
	return attack.step_m * _moved if attack != null else 0.0


func _pick() -> BossMove:
	var options: Array[BossMove] = []
	var total := 0.0
	for option in _data.moves:
		if not _fits(option) or _repeats(option):
			continue
		if option.kind == BossMove.Kind.SPIN and _behind >= BEHIND_S:
			return option
		if _cooldowns.get(option, 0.0) <= 0.0:
			options.append(option)
			total += option.weight
	var dice := _rng.randf() * total
	for option in options:
		dice -= option.weight
		if dice <= 0.0:
			return option
	return null


func _fits(option: BossMove) -> bool:
	return option.phase <= phase and _distance >= option.range_min_m and _distance <= option.range_max_m \
			and _angle <= option.front_deg * 0.5


func _repeats(option: BossMove) -> bool:
	if _last.size() == 2 and _last[0] == option and _last[1] == option:
		return true
	if phase > 1 or _last.is_empty() or _idle > PATIENCE_S:
		return false
	# Rabo e fogo emendados são a surpresa da segunda parte.
	var kinds := [_last[-1].kind, option.kind]
	return BossMove.Kind.SPIN in kinds and BossMove.Kind.FIRE in kinds


func _follow() -> BossMove:
	if phase < 2 or move.follow == &"":
		return null
	for option in _data.moves:
		if option.id == move.follow and _distance <= option.range_max_m:
			return option
	return null


func _start(next: BossMove) -> void:
	move = next
	attack = next.attack
	_idle = 0.0
	if next.kind == BossMove.Kind.SPIN:
		_behind = 0.0
	_cooldowns[next] = next.cooldown_s
	_last.append(next)
	if _last.size() > 2:
		_last.pop_front()
	var windup := attack.windup_s
	if phase > 1:
		windup = maxf(windup * _data.phase_2_windup, minf(windup, MIN_WINDUP_S))
	_enter(State.WINDUP, windup)
	move_started.emit(next)


func _rest() -> void:
	_wait = _rng.randf_range(_data.wait_min_s, _data.wait_max_s) * (_data.phase_2_wait if phase > 1 else 1.0)
	_enter(State.WALK)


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
