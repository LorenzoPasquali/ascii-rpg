class_name Fighter
extends RefCounted
## O relógio do combate: em que momento do golpe, do bloqueio ou do tombo o
## personagem está. Sem cena: quem move é o motor, e quem desenha, o boneco.
##
## O preparo começa no instante do clique. No fim dele, com o botão solto sai
## o leve; ainda apertado, o mesmo gesto segue carregando e vira o pesado.

signal attack_started
signal swung
signal blocked(hit: Hit)
## No meio do gesto de trocar: a arma desta mão muda agora.
signal weapons_swapped(which: Hand)
## Escudo levantado na hora: o golpe voltou para quem bateu.
signal parried(hit: Hit)
## O poder sai agora (começo da parte que bate).
signal power_struck(power: PowerData)
signal hurt(hit: Hit)
signal guard_broken
## O gole desceu: é aqui que a dose sai e o efeito vale.
signal item_taken(item: ItemData)

enum State { FREE, WINDUP, CHARGE, ACTIVE, RECOVER, BLOCK, STAGGER, DEAD, USE, REST, DOWN, SWAP, POWER_WINDUP, POWER_ACTIVE, POWER_RECOVER }
enum Hand { LEFT, RIGHT }

## Parte da volta a partir da qual o próximo golpe pode emendar.
const CHAIN_FROM := 0.6
const COMBO_PAUSE_S := 0.6
## Solto o botão, a espada volta depressa para o preparo do leve.
const LOWER_S := 0.06
const STAGGER_S := 0.35
const GUARD_BREAK_S := 0.9
## Depois de cambalear, este tempo sem cambalear de novo.
const POISE_S := 0.3
const DEATH_S := 1.2
const ATTACK_WALK := 0.25
const BLOCK_WALK := 0.45
## Guardar uma arma e sacar a outra.
const SWAP_S := 0.35
## Janela do aparo, contada de quando o escudo sobe.
const PARRY_S := 0.18
## Com os ouvidos, ele escuta o golpe vindo.
const PARRY_EARS_S := 0.25
## O escudo precisa ter ficado baixado este tempo para aparar de novo.
const PARRY_REST_S := 0.5
const STAGGER_MPS := 3.0
const USE_WALK := 0.35
## Tempo do gesto de ajoelhar.
const KNEEL_S := 0.9
## Jogado longe: voa, fica caído e se levanta.
const FLY_S := 0.45
const LIE_S := 0.5
const GET_UP_S := 0.6
## Depois do voo ele ainda escorrega.
const SLIDE_S := 0.25
const FLY_PART := 0.85
## O escudo segura o golpe, mas não o peso.
const SHIELD_PUSH_M := 2.5
const SHIELD_PUSH_S := 0.3
## Antes disto ninguém levanta: dá tempo de a tela escurecer e voltar.
const REST_S := 2.1

## Porcentagem tirada de cada golpe, pela armadura vestida.
## Há quanto tempo o escudo está baixado, e se a próxima subida apara.
## O poder em curso.
var power: PowerData
var _power_before := 0.0
var _grounded := true
var _power := 0.0
var _power_s := 0.0
var parry_s := PARRY_S
var _lowered_s := 99.0
var _parry_ready := false
var defense := 0.0
var state := State.FREE
var hand := Hand.RIGHT
var attack: AttackData
## 0 a 1 dentro do estado atual.
var progress := 0.0
## 0 a 1: quanto o pesado carregou.
var charge := 0.0
## 0 a 1: quanto o preparo já aponta para o pesado. Sobe enquanto o botão
## segue apertado e volta se ele solta; só muda o desenho, não o golpe.
var raising := 0.0
## Quanto do arco a lâmina percorreu neste quadro; -1 fora do golpe.
var swing_progress := -1.0
## Para onde o golpe vai, ou para onde o tombo empurra.
var direction := Vector3.BACK
## O que está bebendo, no estado USE, com a mão `hand`.
var item: ItemData
## Pontos de quem luta; vazio, o dano é o da arma.
var attributes := {}

var _stamina: Stamina
var _health: Health
var _weapons := {}
var _time := 0.0
var _length := 0.0
var _advanced := 0.0
var _combo := 0
var _combo_wait := 0.0
var _poise_wait := 0.0
## Quanto ele se ajeita para o lado do fogo enquanto ajoelha.
var _rest_shift := Vector3.ZERO
## Verdadeiro quando o golpe atual foi pedido pelo gatilho pesado (RT/LT).
var _force_heavy := false
var _launch_m := 0.0
var _shove := Vector3.ZERO
var _shove_time := SHIELD_PUSH_S


func _init(stamina: Stamina, health: Health) -> void:
	_stamina = stamina
	_health = health


## `null` esvazia a mão.
func set_weapon(which: Hand, weapon: WeaponData) -> void:
	_weapons[which] = weapon
	if hand == which and state not in [State.STAGGER, State.DEAD, State.DOWN]:
		cancel()


func weapon(which: Hand) -> WeaponData:
	return _weapons.get(which)


func step(input: PlayerInput, grounded: bool, delta: float) -> void:
	_grounded = grounded
	_time += delta
	_shove_time += delta
	tick_boost(delta)
	if state != State.BLOCK:
		_lowered_s += delta
	_poise_wait = maxf(_poise_wait - delta, 0.0)
	var before := maxf(swing_progress, 0.0)
	swing_progress = -1.0
	progress = clampf(_time / _length, 0.0, 1.0) if _length > 0.0 else 0.0
	var button := input.left if hand == Hand.LEFT else input.right
	match state:
		State.FREE, State.BLOCK:
			_combo_wait = maxf(_combo_wait - delta, 0.0)
			_step_free(input, grounded)
		State.WINDUP:
			direction = input.facing
			var wants_heavy := weapon(hand).heavy != null and (_force_heavy or (button.held and not button.light_only))
			raising = move_toward(raising, 1.0 if wants_heavy else 0.0, delta / (attack.windup_s if wants_heavy else LOWER_S))
			if not grounded:
				cancel()
			elif _done():
				if wants_heavy:
					attack = weapon(hand).heavy
					_enter(State.CHARGE, attack.charge_max_s)
				else:
					_swing()
		State.CHARGE:
			direction = input.facing
			charge = clampf((_time - attack.charge_min_s) / (attack.charge_max_s - attack.charge_min_s), 0.0, 1.0)
			var still_charging := button.heavy_held if _force_heavy else button.held
			if not grounded:
				cancel()
			elif _done() or (not still_charging and _time >= attack.charge_min_s):
				_swing()
		State.ACTIVE:
			_advanced = progress - before
			swing_progress = progress
			if _done():
				_enter(State.RECOVER, attack.recover_s)
		State.RECOVER:
			# Clique adiantado emenda o próximo antes de voltar à guarda.
			if _done() or (progress >= CHAIN_FROM and _wants_attack(input)):
				_enter(State.FREE, 0.0)
				_combo_wait = COMBO_PAUSE_S
				_step_free(input, grounded)
		State.USE:
			if _time - delta < item.effect_at_s - 0.0001 and _time >= item.effect_at_s - 0.0001:
				item_taken.emit(item)
			if _done():
				_enter(State.FREE, 0.0)
		State.POWER_WINDUP:
			direction = input.facing
			if not grounded:
				cancel()
			elif _done():
				_enter(State.POWER_ACTIVE, power.active_s)
				_power_before = 0.0
				power_struck.emit(power)
		State.POWER_ACTIVE:
			_advanced = progress - _power_before
			_power_before = progress
			if _done():
				_enter(State.POWER_RECOVER, power.recover_s)
		State.POWER_RECOVER:
			# O último passo da parte ativa já valeu no quadro anterior.
			_advanced = 0.0
			if _done():
				_enter(State.FREE, 0.0)
		State.SWAP:
			if _time - delta < SWAP_S * 0.5 and _time >= SWAP_S * 0.5:
				weapons_swapped.emit(hand)
			if _done():
				_enter(State.FREE, 0.0)
		State.STAGGER, State.DOWN:
			if _done():
				_enter(State.FREE, 0.0)
				_step_free(input, grounded)


## Um golpe chegou. Devolve se contou (a esquiva e a morte ignoram).
func receive(hit: Hit, facing: Vector3, invulnerable: bool) -> bool:
	if invulnerable or is_untouchable():
		return false
	# A armadura tira a parte dela antes de tudo, até do fogo.
	var taken := LoadRules.absorbed(hit.damage, defense)
	if state == State.BLOCK and _covers(hit, facing) and hit.parryable and _parry_ready \
			and _time <= parry_s and weapon(hand).blocks:
		_parry_ready = false
		parried.emit(hit)
		return true
	if state == State.BLOCK and _covers(hit, facing):
		_stamina.drain(hit.damage * (1.0 - hit.pierces) * weapon(hand).block_cost_per_damage)
		blocked.emit(hit)
		if hit.pierces > 0.0:
			_health.take(taken * hit.pierces)
			if _health.is_dead():
				_die(hit)
				return true
		if hit.launch_m > 0.0:
			_shove = hit.direction * SHIELD_PUSH_M
			_shove_time = 0.0
		if _stamina.current <= 0.0:
			_stagger(hit, GUARD_BREAK_S)
			guard_broken.emit()
		return true
	_health.take(taken)
	if _health.is_dead():
		_die(hit)
	elif hit.launch_m > 0.0:
		_drop(hit)
		_enter(State.DOWN, FLY_S + LIE_S + GET_UP_S)
	elif hit.staggers and state != State.ACTIVE and _poise_wait <= 0.0:
		_stagger(hit, STAGGER_S)
	hurt.emit(hit)
	return true


func damage() -> float:
	return attack.damage_for(attributes, charge) * (1.0 + _power)


## Poção de força: `extra` a mais de dano por `seconds`.
func strengthen(extra: float, seconds: float) -> void:
	_power = extra
	_power_s = seconds


func tick_boost(delta: float) -> void:
	_power_s = maxf(_power_s - delta, 0.0)
	if _power_s <= 0.0:
		_power = 0.0


func is_heavy() -> bool:
	return attack != null and attack.charge_max_s > 0.0


## Quanto da velocidade de andar sobra.
func move_scale() -> float:
	match state:
		State.FREE: return 1.0
		State.BLOCK: return BLOCK_WALK
		State.USE, State.SWAP: return USE_WALK
		State.WINDUP, State.CHARGE, State.RECOVER: return ATTACK_WALK
	return 0.0


## Velocidade que o golpe ou o tombo impõe; `null` quando ele anda sozinho.
func forced_velocity(delta: float) -> Variant:
	if swing_progress >= 0.0:
		return direction * attack.step_m * _advanced / delta
	# O agarrão avança um pouco; o salto é do movimento.
	if state in [State.POWER_ACTIVE, State.POWER_RECOVER] and power.radius_m <= 0.0 and _advanced > 0.0:
		return direction * power.travel_m * _advanced / delta
	if _shove_time < SHIELD_PUSH_S + delta and state in [State.BLOCK, State.FREE, State.STAGGER]:
		var left := 1.0 - minf(_shove_time / SHIELD_PUSH_S, 1.0)
		var before := 1.0 - clampf((_shove_time - delta) / SHIELD_PUSH_S, 0.0, 1.0)
		return _shove * (before * before - left * left) / delta
	if _launch_m > 0.0 and state in [State.DEAD, State.DOWN]:
		return direction * _launch_m * (_flown(_time) - _flown(_time - delta)) / delta
	match state:
		State.STAGGER: return direction * STAGGER_MPS * pow(1.0 - progress, 2.0)
		State.DEAD: return direction * STAGGER_MPS * pow(1.0 - progress, 4.0)
		State.REST: return _rest_shift * 2.0 * maxf(1.0 - _time / KNEEL_S, 0.0) / KNEEL_S
	return null


func can_turn() -> bool:
	return state in [State.FREE, State.BLOCK, State.WINDUP, State.CHARGE, State.USE, State.POWER_WINDUP]


func can_dodge() -> bool:
	return state in [State.FREE, State.BLOCK] or (state == State.RECOVER and progress >= 0.5)


func can_jump() -> bool:
	return can_dodge()


## Larga o que estiver fazendo (esquiva, pulo, janela sem foco).
func cancel() -> void:
	if state not in [State.DEAD, State.DOWN]:
		_shove_time = SHIELD_PUSH_S * 2.0
		charge = 0.0
		_force_heavy = false
		swing_progress = -1.0
		_enter(State.FREE, 0.0)


## Caído, morto ou ajoelhado no fogo: nada o acerta.
func is_untouchable() -> bool:
	return state in [State.DOWN, State.DEAD, State.REST]


## Segundos desde que foi jogado longe; -1 se não foi.
func thrown_s() -> float:
	return _time if state == State.DOWN else -1.0


func is_free() -> bool:
	return state in [State.FREE, State.BLOCK]


## Começa a beber. Só de mãos livres: no meio de um golpe, não.
func use(p_item: ItemData, which := Hand.RIGHT) -> bool:
	if not is_free():
		return false
	item = p_item
	hand = which
	_enter(State.USE, item.use_s)
	return true


## Um poder de parte demoníaca. Só de pés no chão e mãos livres, com fôlego.
func use_power(p_power: PowerData) -> bool:
	# Diferente dos golpes: precisa do fôlego inteiro, para não sair de graça.
	if p_power == null or not is_free() or not _grounded or _stamina.current < p_power.stamina_cost:
		return false
	_stamina.drain(p_power.stamina_cost)
	power = p_power
	hand = Hand.LEFT
	_enter(State.POWER_WINDUP, power.windup_s)
	return true


## Guarda a arma desta mão e saca a outra. Só de mãos livres.
func swap(which: Hand) -> bool:
	if not is_free():
		return false
	hand = which
	_enter(State.SWAP, SWAP_S)
	return true


## `shift`: quanto andar, ajoelhando, até a distância certa do fogo.
func rest(shift := Vector3.ZERO) -> bool:
	if not is_free():
		return false
	_rest_shift = shift
	_enter(State.REST, REST_S)
	return true


## Levanta, se já tiver terminado de ajoelhar.
func rise() -> bool:
	if state != State.REST or not _done():
		return false
	_enter(State.FREE, 0.0)
	return true


func revive() -> void:
	_health.refill()
	_launch_m = 0.0
	_shove_time = SHIELD_PUSH_S * 2.0
	_combo = 0
	_poise_wait = 0.0
	charge = 0.0
	_force_heavy = false
	_power = 0.0
	_power_s = 0.0
	_enter(State.FREE, 0.0)


func _step_free(input: PlayerInput, grounded: bool) -> void:
	if grounded:
		for which: Hand in [Hand.RIGHT, Hand.LEFT]:
			var button := input.left if which == Hand.LEFT else input.right
			var held_weapon := weapon(which)
			if held_weapon != null and not held_weapon.blocks and button.wants() and _stamina.current > 0.0:
				button.consume()
				_force_heavy = button.heavy_requested
				_start(which, held_weapon)
				return
	var guard := _guarding_hand(input) if grounded else -1
	if guard >= 0:
		if state != State.BLOCK:
			hand = guard as Hand
			_parry_ready = _lowered_s >= PARRY_REST_S
			_lowered_s = 0.0
			_enter(State.BLOCK, 0.0)
	elif state == State.BLOCK:
		_enter(State.FREE, 0.0)


func _wants_attack(input: PlayerInput) -> bool:
	return (input.right.wants() and weapon(Hand.RIGHT) != null) or (input.left.wants() and weapon(Hand.LEFT) != null)


func _guarding_hand(input: PlayerInput) -> int:
	for which: Hand in [Hand.LEFT, Hand.RIGHT]:
		var button := input.left if which == Hand.LEFT else input.right
		if button.held and weapon(which) != null and weapon(which).blocks:
			return which
	return -1


func _start(which: Hand, held_weapon: WeaponData) -> void:
	_combo = (_combo + 1) % held_weapon.light.size() if _combo_wait > 0.0 and which == hand else 0
	hand = which
	attack = held_weapon.light[_combo]
	charge = 0.0
	# O botão próprio do pesado não deixa dúvida: já começa erguendo.
	raising = 1.0 if _force_heavy and held_weapon.heavy != null else 0.0
	_enter(State.WINDUP, attack.windup_s)
	attack_started.emit()


func _swing() -> void:
	_force_heavy = false
	_stamina.drain(attack.stamina_cost)
	_enter(State.ACTIVE, attack.active_s)
	swung.emit()


func _die(hit: Hit) -> void:
	_drop(hit)
	_enter(State.DEAD, DEATH_S)


## Larga o golpe que estiver dando: o corpo agora é do empurrão.
func _drop(hit: Hit) -> void:
	swing_progress = -1.0
	charge = 0.0
	_force_heavy = false
	direction = hit.direction
	_launch_m = hit.launch_m


## Parte do caminho já feita `seconds` depois da pancada, de 0 a 1.
static func _flown(seconds: float) -> float:
	var left := 1.0 - clampf((seconds - FLY_S) / SLIDE_S, 0.0, 1.0)
	return clampf(seconds / FLY_S, 0.0, 1.0) * FLY_PART + (1.0 - left * left) * (1.0 - FLY_PART)


func _stagger(hit: Hit, seconds: float) -> void:
	# Pancada no aviso do poder: ele não saiu, o fôlego volta.
	if state == State.POWER_WINDUP:
		_stamina.restore(power.stamina_cost)
	direction = hit.direction
	charge = 0.0
	_force_heavy = false
	_poise_wait = seconds + POISE_S
	_enter(State.STAGGER, seconds)


func _covers(hit: Hit, facing: Vector3) -> bool:
	return _stamina.current > 0.0 \
			and facing.angle_to(-hit.direction) <= deg_to_rad(weapon(hand).block_arc_deg) * 0.5


func _enter(next: State, length: float) -> void:
	state = next
	_time = 0.0
	_length = length
	progress = 0.0


func _done() -> bool:
	return _time >= _length - 0.0001
