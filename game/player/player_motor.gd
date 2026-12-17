class_name PlayerMotor
extends RefCounted
## Regras do movimento, sem cena: recebe o pedido e devolve a velocidade.

signal dodged
signal jumped
signal landed
## O salto esmagador chegou ao chão.
signal leap_landed

enum State { GROUND, AIR, DODGE, LEAP }

## A esquiva começa rápida e termina com esta fração da velocidade.
const DODGE_END := 0.3
## Com carga demais, anda só esta parte do passo.
const OVER_WALK := 0.7
## Na água rasa, esta parte do passo.
const WADE := 0.75
## No salto esmagador, de quando a quando nada o acerta.
const LEAP_SAFE := Vector2(0.1, 0.3)

var state := State.GROUND
var velocity := Vector3.ZERO
var running := false
## Quem está atacando ou cambaleando não anda livre. Vazio: só anda.
var fighter: Fighter
var dodge_direction := Vector3.ZERO
## 0 a 1 durante a esquiva; 0 fora dela.
var dodge_progress := 0.0
## Faixa de carga: muda a esquiva e, acima do limite, tira a corrida.
var band := LoadRules.Band.MEDIUM
## Dentro da água rasa.
var wading := false
var hushed := false

var _tuning: PlayerTuning
var _abilities: PlayerAbilities
var _stamina: Stamina
var _exhausted := false
var _dodge_time := 0.0
var _off_floor_s := 0.0
## Velocidade máxima no ar: a que ele tinha ao sair do chão.
var _air_speed := 0.0
var _dodge_wait := 0.0
var _jump_wait := 0.0
## A esquiva em curso: distância, tempo e janela segura (ver `PlayerTuning`).
var _dodge := Vector4.ZERO
var _leap_time := 0.0
var _leap_s := 0.0


func _init(tuning: PlayerTuning, abilities: PlayerAbilities, stamina: Stamina) -> void:
	_tuning = tuning
	_abilities = abilities
	_stamina = stamina


func step(input: PlayerInput, on_floor: bool, delta: float) -> Vector3:
	_stamina.tick(delta)
	_dodge_wait = _tuning.buffer_s if input.dodge else maxf(_dodge_wait - delta, 0.0)
	_jump_wait = _tuning.buffer_s if input.jump and _abilities.jump else maxf(_jump_wait - delta, 0.0)
	_off_floor_s = 0.0 if on_floor else _off_floor_s + delta

	if state == State.DODGE:
		_step_dodge(on_floor, delta)
		return velocity
	if state == State.LEAP:
		_step_leap(on_floor, delta)
		return velocity

	if on_floor and state == State.AIR and velocity.y <= 0.0:
		state = State.GROUND
		landed.emit()
	elif not on_floor and state == State.GROUND:
		_leave_floor()

	if _try_jump() or _try_dodge(input, on_floor, delta):
		return velocity

	var forced: Variant = fighter.forced_velocity(delta) if fighter != null else null
	if forced != null:
		_be_pushed(forced, delta)
	elif state == State.GROUND:
		_step_ground(input, delta)
	else:
		_step_air(input, delta)
	return velocity


func is_invulnerable() -> bool:
	if state == State.LEAP:
		return _leap_time >= LEAP_SAFE.x and _leap_time <= LEAP_SAFE.y
	return state == State.DODGE and _dodge_time >= _dodge.z and _dodge_time <= _dodge.w


## Para tudo: queda fora do mundo, troca de área.
func stop() -> void:
	state = State.GROUND
	velocity = Vector3.ZERO
	running = false
	forget_requests()
	_end_dodge()


## Descarta pedidos guardados (ex.: a janela perdeu o foco).
func forget_requests() -> void:
	_dodge_wait = 0.0
	_jump_wait = 0.0


func _step_ground(input: PlayerInput, delta: float) -> void:
	if _stamina.current <= 0.0:
		_exhausted = true
	elif _stamina.current >= _tuning.run_again_at:
		_exhausted = false
	var moving := input.move.length_squared() > 0.0001
	var pace := fighter.move_scale() if fighter != null else 1.0
	if band == LoadRules.Band.OVER:
		pace *= OVER_WALK
	if hushed:
		pace *= HushZone.PLAYER_PACE
	if wading:
		pace *= WADE
	running = input.run and moving and not _exhausted and pace >= 1.0 and band != LoadRules.Band.OVER
	if running:
		_stamina.drain(_tuning.run_cost_per_s * delta)
	var speed := _tuning.run_mps if running else _tuning.walk_mps
	_approach(input.move * speed * pace, (_tuning.accel if moving else _tuning.brake) * delta)
	velocity.y = 0.0


## O golpe leva o corpo à frente; o tombo, para trás.
func _be_pushed(push: Vector3, delta: float) -> void:
	running = false
	velocity.x = push.x
	velocity.z = push.z
	velocity.y = 0.0 if state == State.GROUND else velocity.y - _tuning.gravity * delta


func _step_air(input: PlayerInput, delta: float) -> void:
	if input.move.length_squared() > 0.0001:
		_approach(input.move * _air_speed, _tuning.air_accel * delta)
	velocity.y -= _tuning.gravity * delta


func _approach(target: Vector3, amount: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, amount)
	velocity.x = flat.x
	velocity.z = flat.z


func _leave_floor() -> void:
	state = State.AIR
	_air_speed = maxf(Vector2(velocity.x, velocity.z).length(), _tuning.walk_mps)


func _try_jump() -> bool:
	if _jump_wait <= 0.0 or not _can_jump() or (fighter != null and not fighter.can_jump()):
		return false
	_jump_wait = 0.0
	if not _stamina.try_spend(_tuning.jump_cost):
		return false
	if fighter != null:
		fighter.cancel()
	_leave_floor()
	_off_floor_s = _tuning.coyote_s + 1.0
	velocity.y = sqrt(2.0 * _tuning.gravity * _tuning.jump_m)
	jumped.emit()
	return true


func _can_jump() -> bool:
	# Subindo, já pulou: a tolerância vale só para quem caiu da beirada.
	return state == State.GROUND or (velocity.y <= 0.0 and _off_floor_s <= _tuning.coyote_s)


func _try_dodge(input: PlayerInput, on_floor: bool, delta: float) -> bool:
	if _dodge_wait <= 0.0 or state != State.GROUND or band == LoadRules.Band.OVER or (fighter != null and not fighter.can_dodge()):
		return false
	_dodge_wait = 0.0
	if not _stamina.try_spend(_tuning.dodge_cost):
		return false
	if fighter != null:
		fighter.cancel()
	state = State.DODGE
	running = false
	_dodge = dodge_for(band)
	dodge_direction = input.move.normalized() if input.move.length_squared() > 0.0001 else input.facing
	_dodge_time = 0.0
	velocity.y = 0.0
	dodged.emit()
	_step_dodge(on_floor, delta)
	return true


func _step_dodge(on_floor: bool, delta: float) -> void:
	if _dodge_time >= _dodge.y - 0.0001:
		_end_dodge()
		if on_floor:
			state = State.GROUND
		else:
			_leave_floor()
		return
	# Queda linear de v0 até DODGE_END * v0; a área dá a distância pedida.
	var v0 := _dodge.x / (_dodge.y * (1.0 + DODGE_END) * 0.5)
	var middle := (_dodge_time + delta * 0.5) / _dodge.y
	var speed := v0 * lerpf(1.0, DODGE_END, clampf(middle, 0.0, 1.0))
	velocity.x = dodge_direction.x * speed
	velocity.z = dodge_direction.z * speed
	velocity.y = 0.0 if on_floor else velocity.y - _tuning.gravity * delta
	_dodge_time += delta
	dodge_progress = clampf(_dodge_time / _dodge.y, 0.0, 1.0)


## Salta `distance_m` para a frente e cai depois de `seconds`.
func leap(direction: Vector3, distance_m: float, seconds: float) -> void:
	state = State.LEAP
	running = false
	_leap_time = 0.0
	_leap_s = seconds
	var flat := Vector3(direction.x, 0.0, direction.z).normalized() * distance_m / seconds
	velocity = Vector3(flat.x, _tuning.gravity * seconds * 0.5, flat.z)


func _step_leap(on_floor: bool, delta: float) -> void:
	_leap_time += delta
	if (on_floor and _leap_time > 0.05 and velocity.y <= 0.0) or _leap_time > _leap_s + 1.0:
		state = State.GROUND
		velocity = Vector3.ZERO
		landed.emit()
		leap_landed.emit()
		return
	velocity.y -= _tuning.gravity * delta


## Distância, tempo e janela segura da esquiva nesta faixa.
func dodge_for(which: LoadRules.Band) -> Vector4:
	match which:
		LoadRules.Band.LIGHT: return _tuning.dodge_light
		LoadRules.Band.HEAVY: return _tuning.dodge_heavy
	return Vector4(_tuning.dodge_m, _tuning.dodge_s, _tuning.dodge_safe_from_s, _tuning.dodge_safe_to_s)


func _end_dodge() -> void:
	dodge_progress = 0.0
	_dodge_time = 0.0
	dodge_direction = Vector3.ZERO
