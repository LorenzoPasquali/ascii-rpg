class_name Player
extends CharacterBody3D
## O personagem: lê os controles, pergunta ao motor a velocidade, move o
## corpo e gira o boneco para o cursor.

signal stepped_in_water(position: Vector3)
signal hit_landed(target: Hurtbox, hit: Hit)
## Pancada dada ou levada, de 0 a 1: a câmera treme com isto.
signal impact(strength: float)
signal died
## O que está nas mãos mudou.
signal gear_changed
## Pancada no chão (o salto esmagador): a câmera treme com isto.
signal shook(strength: float)

const GAME_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"attack_left", &"attack_right", &"attack_left_heavy", &"attack_right_heavy",
	&"dodge", &"sprint", &"jump", &"use_slot_1", &"use_slot_2", &"interact",
	&"swap_right", &"swap_left", &"use_power", &"use_spell",
]
const ARM_STUMP := preload("res://player/rig/parts/arm_left_stump.tscn")
const ARM_DEMON := preload("res://player/rig/parts/arm_left_demon.tscn")
## Altura do plano onde o cursor é lido: o meio do corpo.
const AIM_HEIGHT_M := 0.9
const TURN_PER_S := 18.0
const FLASK := preload("res://player/rig/parts/flask.tscn")
const USE_ACTIONS: Array[StringName] = [&"use_slot_1", &"use_slot_2"]
## Distância do fogo em que ele se ajoelha.
const REST_M := 1.35
const SINK_M := 0.35
const ENEMY_MASK := 0b0100
const FALL_LIMIT_Y := -10.0
const SAFE_EVERY_S := 0.5
## Folga antes de desligar a corrida por clique no L3 (evita perder corrida numa mexida rápida).
const SPRINT_STOP_GRACE_S := 0.22

@export var tuning: PlayerTuning
@export var abilities: PlayerAbilities
@export var rig: PlayerRig
@export var animator: RigAnimator
## Luz que ele carrega na masmorra.
@export var lantern: OmniLight3D
@export var water_steps: WaterSteps
@export var dust: PlayerDust
@export_group("Combate")
@export var hurtbox: Hurtbox
@export var sparks: HitSparks
@export var trail: BladeTrail
## O que está nos espaços C e V.
@export var belt_items: Array[ItemData] = []

var motor: PlayerMotor
var stamina: Stamina
var facing := Vector3.BACK
var health: Health
var fighter: Fighter
var lock := LockOn.new()
var progress := Progress.new()
var belt: Belt
## O que ele veste e segura: carga e defesa.
var equipment: Equipment
## O que os poderes fazem no mundo.
var powers: PlayerPowers
## Cego pela névoa do chefe do Pântano: a vista encolhe enquanto durar.
var blind_s := 0.0
var interactor := Interactor.new()

## Com uma tela aberta, as teclas são dela, e não do corpo.
var in_menu := false

var _input := PlayerInput.new()
## Saiu da tela: levanta assim que der.
var _rising := false
## O E que fechou a tela não vale para o mundo até ser solto.
var _old_interact := false
var _shift := TapOrHold.new()
var _safe_position := Vector3.ZERO
var _safe_wait := 0.0
var _ground_y := 0.0
var _swing := SwingArea.new()
var _freeze_s := 0.0
## O quadro anterior estava congelado.
var _kept := false
## Item pedido um pouco antes de a mão ficar livre.
var _wanted_slot := -1
## Troca pedida no meio de um golpe: sai quando ele acabar.
var _wanted_swap := -1
var _shoulders := PadCombo.new()
var _triggers := PadCombo.new()
## Dentro do silêncio do chefe: anda devagar, sem poder nem magia.
var hushed := false
var _wanted_wait := 0.0
var _holds_flask := false
## As mãos já receberam alguma coisa.
var _dressed := false
## Evita trocar de alvo travado em vários quadros seguidos num único toque do analógico direito.
var _stick_switch := 0
## Corrida ligada por clique no L3: mantém correndo até parar de andar.
var _sprint_toggle := false
var _sprint_idle_s := 0.0


func _ready() -> void:
	# Cópia própria: recuperar uma habilidade não pode mudar o arquivo.
	abilities = abilities.duplicate()
	abilities.changed_ability.connect(_on_ability_changed)
	stamina = Stamina.new(LevelRules.STAMINA, tuning.regen_per_s, tuning.regen_delay_s)
	motor = PlayerMotor.new(tuning, abilities, stamina)
	health = Health.new(LevelRules.LIFE)
	health.died.connect(_on_died)
	fighter = Fighter.new(stamina, health)
	fighter.attributes = progress.attributes
	fighter.swung.connect(_on_swung)
	fighter.blocked.connect(_on_blocked)
	fighter.item_taken.connect(_on_item_taken)
	fighter.weapons_swapped.connect(_on_weapons_swapped)
	fighter.parried.connect(_on_parried)
	powers = PlayerPowers.new(self)
	fighter.power_struck.connect(powers.struck)
	motor.leap_landed.connect(_on_leap_landed)
	belt = Belt.new(progress, belt_items)
	equipment = Equipment.new(progress)
	equipment.changed.connect(_dress)
	motor.fighter = fighter
	animator.fighter = fighter
	hurtbox.struck.connect(_on_struck)
	if abilities.second_hand:
		_on_ability_changed(&"second_hand")
	else:
		_dress()
	motor.landed.connect(_raise_dust)
	motor.dodged.connect(_raise_dust)
	water_steps.stepped.connect(stepped_in_water.emit)
	_safe_position = global_position
	_ground_y = global_position.y


func _process(_delta: float) -> void:
	RenderingServer.global_shader_parameter_set("player_position", get_global_transform_interpolated().origin)


func _physics_process(delta: float) -> void:
	if global_position.y < FALL_LIMIT_Y:
		respawn()
	_read_input(delta)
	_read_actions(delta)
	if _freeze_s > 0.0:
		_freeze_s -= delta
		return
	fighter.step(_input, is_on_floor() and motor.state == PlayerMotor.State.GROUND, delta)
	velocity = motor.step(_input, is_on_floor(), delta)
	blind_s = maxf(blind_s - delta, 0.0)
	powers.step()
	move_and_slide()
	# Devolve a velocidade real: encostado na parede, ele está parado.
	motor.velocity = velocity
	_remember_ground(delta)
	water_steps.advance(global_position, is_on_floor())
	motor.wading = water_steps.wading
	hushed = HushZone.holds(self, true)
	motor.hushed = hushed
	dust.set_running(motor.running and is_on_floor() and not water_steps.in_water)
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-TURN_PER_S * delta))
	rig.position.y = move_toward(rig.position.y, -SINK_M if water_steps.in_water else 0.0, delta)
	_hold_flask(fighter.state == Fighter.State.USE)
	animator.advance(motor, facing, delta)
	_sweep()
	_look_around()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_forget_input()


## Ponto que a câmera segue: não sobe com o pulo, para o pulo aparecer.
func camera_point() -> Vector3:
	var at := get_global_transform_interpolated().origin
	return Vector3(at.x, minf(_ground_y, at.y), at.z)


## Centro da mira. Também não sobe com o pulo: senão, com o cursor parado
## perto do corpo, ele viraria sozinho no ar.
func aim_center() -> Vector3:
	var at := global_position
	return Vector3(at.x, minf(_ground_y, at.y) + AIM_HEIGHT_M, at.z)


## Volta ao último chão firme.
func respawn() -> void:
	global_position = _safe_position
	_ground_y = _safe_position.y
	velocity = Vector3.ZERO
	motor.stop()
	fighter.cancel()
	reset_physics_interpolation()


## Último chão firme onde pisou: onde dá para chegar de novo a pé.
func safe_position() -> Vector3:
	return _safe_position


## Põe o personagem neste lugar, parado.
func place(at: Vector3) -> void:
	_safe_position = at
	respawn()


## Começa a partir do que foi guardado.
func load_progress(saved: Progress) -> void:
	progress = saved
	belt = Belt.new(progress, belt_items)
	equipment = Equipment.new(progress)
	equipment.changed.connect(_dress)
	abilities.second_hand = saved.second_hand
	abilities.jump = saved.jump
	_dress()
	# Antes da vida guardada: senão ela seria cortada no máximo antigo.
	apply_attributes()
	stamina.end_boost()
	stamina.refill()
	health.restore(saved.life)


## O corpo passa a valer o que os pontos dizem.
func apply_attributes() -> void:
	fighter.attributes = progress.attributes
	health.set_maximum(LevelRules.life(progress.attributes[&"vigor"]))
	stamina.set_maximum(LevelRules.stamina(progress.attributes[&"endurance"]))
	# O Fôlego também aumenta quanto ele aguenta carregar.
	motor.band = equipment.band()


## Fecha a tela e levanta do descanso.
func leave_menu() -> void:
	in_menu = false
	_rising = true
	_old_interact = true


func is_resting() -> bool:
	return fighter.state == Fighter.State.REST


## Ajoelha diante de `point` e se recompõe. Falso se não dá agora.
func rest_at(point: Node3D) -> bool:
	var away := global_position - point.global_position
	away.y = 0.0
	var out := away.normalized() if away.length() > 0.05 else -facing
	if not is_on_floor() or not fighter.rest(out * clampf(REST_M - away.length(), -0.5, 0.5)):
		return false
	facing = -out
	lock.release()
	health.refill()
	stamina.refill()
	belt.refill()
	return true


## Depois da morte: volta inteiro, no lugar dado.
func revive(at: Vector3) -> void:
	health.refill()
	stamina.end_boost()
	stamina.refill()
	belt.refill()
	fighter.revive()
	in_menu = false
	_rising = false
	_freeze_s = 0.0
	_forget_input()
	place(at)


## Para só ele por um instante; o mundo continua.
func freeze(seconds: float) -> void:
	_freeze_s = maxf(_freeze_s, seconds)


## Até onde os inimigos ouvem o que ele está fazendo.
func noise_m() -> float:
	if motor.running or fighter.swing_progress >= 0.0:
		return 6.0
	return 2.5 if Vector2(velocity.x, velocity.z).length() > 0.5 else 0.0


## Troca o que está na mão. Falso no meio de um golpe, de um gole ou do
## descanso, ou se ele não tem isso: nada muda.
func wear(which: Fighter.Hand, id: StringName) -> bool:
	if not fighter.is_free() or _holds_flask or (which == Fighter.Hand.LEFT and not abilities.second_hand):
		return false
	if not progress.equip(which, id):
		return false
	_dress()
	return true


## Põe algo num dos dois lugares de uma mão. Mesmas recusas de `wear`.
## A névoa: a vista fica curta por `seconds`.
func blind(seconds: float) -> void:
	blind_s = maxf(blind_s, seconds)


func hold(which: Fighter.Hand, index: int, id: StringName) -> bool:
	if not _may_change(which):
		return false
	return equipment.hold(which, index, id)


## Veste uma peça, ou tira a do espaço (`id` vazio). Só de mãos livres.
func put_on(slot: StringName, id: StringName) -> bool:
	if not _may_change(Fighter.Hand.RIGHT):
		return false
	return equipment.take_off(slot) if id == &"" else equipment.wear(id)


func _may_change(which: Fighter.Hand) -> bool:
	return fighter.is_free() and not _holds_flask and (which == Fighter.Hand.RIGHT or abilities.second_hand)


## O equipamento nesta mão; `null` se não há mão, ou nada nela.
func worn(which: Fighter.Hand) -> GearData:
	if which == Fighter.Hand.RIGHT:
		return GearCatalog.find(progress.in_right)
	return GearCatalog.find(progress.in_left) if abilities.second_hand else null


func _read_input(delta: float) -> void:
	var controls := _controls()
	if in_menu or _rising or (controls != null and controls.is_open()):
		_shift.reset()
		_sprint_toggle = false
		_sprint_idle_s = 0.0
		_input = PlayerInput.new()
		_input.facing = facing
		return
	var pad_dodge_down: bool = controls != null and controls.is_gamepad_binding_pressed(&"dodge")
	var pad_dodge_now := Input.is_action_just_pressed("dodge") and pad_dodge_down
	if pad_dodge_down:
		_shift.reset()
	else:
		_shift.update(Input.is_action_just_pressed("dodge"), Input.is_action_just_released("dodge"),
				delta, Engine.get_process_frames())
	var camera := get_viewport().get_camera_3d()
	var yaw := camera.global_rotation.y if camera != null else 0.0
	_input.move = Aim.world_move(Input.get_vector("move_left", "move_right", "move_forward", "move_back"), yaw)
	var sprint_just_pressed := InputMap.has_action(&"sprint") and Input.is_action_just_pressed(&"sprint")
	var sprint_held: bool = (InputMap.has_action(&"sprint") and Input.is_action_pressed(&"sprint")) \
			or (controls != null and controls.is_gamepad_binding_pressed(&"sprint"))
	if sprint_just_pressed or sprint_held:
		_sprint_toggle = true
		_sprint_idle_s = 0.0
	elif _sprint_toggle:
		if _input.move.length_squared() > 0.01:
			_sprint_idle_s = 0.0
		else:
			_sprint_idle_s += delta
			if _sprint_idle_s >= SPRINT_STOP_GRACE_S:
				_sprint_toggle = false
				_sprint_idle_s = 0.0
	_input.run = _shift.holding or _sprint_toggle
	# Congelado, ninguém consome os pedidos: guarda até voltar.
	var frozen := _freeze_s > 0.0
	_input.dodge = _shift.tapped or pad_dodge_now or (_kept and _input.dodge)
	_input.jump = Input.is_action_just_pressed("jump") or (_kept and _input.jump)
	_kept = frozen
	var left_clicked := Input.is_action_just_pressed("attack_left")
	var left_held := Input.is_action_pressed("attack_left")
	var right_clicked := Input.is_action_just_pressed("attack_right")
	var right_held := Input.is_action_pressed("attack_right")
	var left_heavy_clicked := InputMap.has_action(&"attack_left_heavy") and Input.is_action_just_pressed(&"attack_left_heavy")
	var left_heavy_held := InputMap.has_action(&"attack_left_heavy") and Input.is_action_pressed(&"attack_left_heavy")
	var right_heavy_clicked := InputMap.has_action(&"attack_right_heavy") and Input.is_action_just_pressed(&"attack_right_heavy")
	var right_heavy_held := InputMap.has_action(&"attack_right_heavy") and Input.is_action_pressed(&"attack_right_heavy")
	if fighter.weapon(Fighter.Hand.LEFT) == null:
		# Com uma mão só, os dois lados usam a mão direita.
		right_clicked = right_clicked or left_clicked
		right_held = right_held or left_held
		right_heavy_clicked = right_heavy_clicked or left_heavy_clicked
		right_heavy_held = right_heavy_held or left_heavy_held
		left_clicked = false
		left_held = false
		left_heavy_clicked = false
		left_heavy_held = false
	var pad_mode: bool = controls != null and controls.using_gamepad
	var left_light_only: bool = controls != null and controls.is_gamepad_binding_pressed(&"attack_left")
	var right_light_only: bool = controls != null and controls.is_gamepad_binding_pressed(&"attack_right")
	if fighter.weapon(Fighter.Hand.LEFT) == null:
		right_light_only = right_light_only or left_light_only
		left_light_only = false
	_read_power(controls, delta)
	_input.left.update(left_clicked, left_held, delta, left_heavy_clicked, left_heavy_held, left_light_only)
	_input.right.update(right_clicked, right_held, delta, right_heavy_clicked, right_heavy_held, right_light_only)
	_read_lock(controls)
	if fighter.can_turn():
		if lock.target != null:
			facing = lock.facing(global_position, facing)
		elif pad_mode or (_input.run and _input.move.length_squared() > 0.01):
			# Correndo, o corpo aponta para onde vai, e não para o mouse.
			if _input.move.length_squared() > 0.01:
				facing = _input.move.normalized()
		elif camera != null:
			facing = _cursor_facing(camera)
	_input.facing = facing


## O que não é golpe: beber, usar o que está perto e levantar do descanso.
func _read_actions(delta: float) -> void:
	var controls := _controls()
	if in_menu or (controls != null and controls.is_open()):
		return
	if _rising:
		_rising = is_resting() and not fighter.rise()
		return
	_old_interact = _old_interact and Input.is_action_pressed("interact")
	var pressed_interact := Input.is_action_just_pressed("interact") and not _old_interact
	if fighter.state == Fighter.State.REST:
		if pressed_interact or _input.move.length_squared() > 0.01:
			fighter.rise()
		return
	_wanted_wait = maxf(_wanted_wait - delta, 0.0)
	_read_swap()
	for slot in USE_ACTIONS.size():
		if Input.is_action_just_pressed(USE_ACTIONS[slot]):
			_wanted_slot = slot
			_wanted_wait = tuning.buffer_s
	if not _hands_free():
		return
	if pressed_interact and is_instance_valid(interactor.target) and interactor.target.can_interact():
		interactor.target.interact(self)
	elif _wanted_wait > 0.0 and belt.count(_wanted_slot) > 0:
		_wanted_wait = 0.0
		fighter.use(belt.item(_wanted_slot), Fighter.Hand.LEFT if abilities.second_hand else Fighter.Hand.RIGHT)


func _hands_free() -> bool:
	return fighter.is_free() and motor.state == PlayerMotor.State.GROUND and is_on_floor()


## Com quem o E fala agora. No ar, caído ou no meio de um golpe, ninguém.
func _look_around() -> void:
	var options: Array[Node3D] = []
	if _hands_free():
		options.assign(get_tree().get_nodes_in_group(Interactor.GROUP))
	interactor.refresh(global_position, options)


## Troca a arma da mão que bebe pelo frasco; a arma espera na cintura.
func _hold_flask(on: bool) -> void:
	if on == _holds_flask:
		return
	_holds_flask = on
	var left := fighter.hand == Fighter.Hand.LEFT if on else rig.get_part(&"hand_left") != null \
			and rig.get_part(&"hand_left").scene_file_path == FLASK.resource_path
	var which := Fighter.Hand.LEFT if left else Fighter.Hand.RIGHT
	var weapon := fighter.weapon(which)
	var part: PackedScene = weapon.part if weapon != null else null
	rig.set_part(&"hand_left" if left else &"hand_right", FLASK if on else part)
	rig.set_part(&"waist", part if on else null)


## A dose só sai aqui: quem apanhou antes não a perdeu.
func _on_item_taken(item: ItemData) -> void:
	if not belt.spend(belt.items.find(item)):
		return
	health.heal(item.heal)
	if item.stamina_boost > 0.0:
		stamina.boost(item.stamina_boost, item.boost_s)
	if item.damage_boost > 0.0:
		fighter.strengthen(item.damage_boost, item.boost_s)


func _cursor_facing(camera: Camera3D) -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	if camera is GameCamera:
		origin -= (camera as GameCamera).shake_offset
	return Aim.facing(origin, camera.project_ray_normal(mouse), aim_center(), facing)


func _read_lock(controls: Node = null) -> void:
	lock.refresh(global_position)
	var wants_toggle := Input.is_action_just_pressed("lock_target")
	var wants_next := Input.is_action_just_pressed("switch_target")
	var stick_dir := 0
	if lock.target != null and controls != null:
		var look_x: float = controls.camera_look().x
		if look_x >= 0.65 and _stick_switch != 1:
			_stick_switch = 1
			stick_dir = 1
		elif look_x <= -0.65 and _stick_switch != -1:
			_stick_switch = -1
			stick_dir = -1
		elif absf(look_x) < 0.3:
			_stick_switch = 0
	else:
		_stick_switch = 0
	if health.is_dead() or not (wants_toggle or wants_next or stick_dir != 0):
		return
	var targets: Array[Node3D] = []
	targets.assign(get_tree().get_nodes_in_group("lock_target"))
	if wants_toggle:
		lock.toggle(global_position, facing, targets)
	elif stick_dir != 0:
		lock.next(global_position, targets, stick_dir > 0)
	else:
		lock.next(global_position, targets)


func _controls() -> Node:
	return get_node_or_null("/root/Controls")


## Enquanto a lâmina passa, bate em quem ela alcança e deixa o rastro.
func _sweep() -> void:
	if fighter.swing_progress < 0.0:
		trail.stop()
		return
	var which := &"hand_left" if fighter.hand == Fighter.Hand.LEFT else &"hand_right"
	trail.sample(rig.joint(which).global_transform, fighter.weapon(fighter.hand))
	var attack := fighter.attack
	var chest := global_position + Vector3.UP * AIM_HEIGHT_M
	var reached := _swing.sweep(get_world_3d().direct_space_state, chest, fighter.direction, attack,
			fighter.swing_progress, attack.from_right, ENEMY_MASK)
	for box in reached:
		var away := box.global_position - chest
		away.y = 0.0
		var hit := Hit.new(fighter.damage(), away.normalized() if away.length() > 0.05 else fighter.direction,
				fighter.is_heavy(), self)
		hit.freeze_s = attack.freeze_s
		sparks.burst(box.global_position - hit.direction * box.radius_m, hit.direction, hit.heavy)
		box.strike(hit)
		hit_landed.emit(box, hit)
	if not reached.is_empty():
		freeze(attack.freeze_s)
		impact.emit(0.65 if fighter.is_heavy() else 0.35)


## Poder (F, ou os dois ombros juntos) e magia (R, ou os dois gatilhos). No
## controle, o golpe que o primeiro botão já tinha começado é desfeito: ainda
## estava no aviso, sem gastar fôlego.
func _read_power(controls: Node, delta: float) -> void:
	var power := Input.is_action_just_pressed(&"use_power")
	var spell := Input.is_action_just_pressed(&"use_spell")
	if controls != null:
		var together := func(left: StringName, right: StringName, combo: PadCombo) -> bool:
			return combo.pressed(controls.is_gamepad_binding_pressed(left), controls.is_gamepad_binding_pressed(right), delta)
		var power_pad: bool = together.call(&"attack_left", &"attack_right", _shoulders)
		var spell_pad: bool = together.call(&"attack_left_heavy", &"attack_right_heavy", _triggers)
		if (power_pad or spell_pad) and fighter.state in [Fighter.State.WINDUP, Fighter.State.CHARGE]:
			fighter.cancel()
		power = power or power_pad
		spell = spell or spell_pad
	if not power and not spell:
		return
	var chosen := PowerCatalog.find(progress.chosen_spell() if spell else progress.chosen_power())
	if chosen != null and not _holds_flask and not hushed and fighter.use_power(chosen):
		_input.left.reset()
		_input.right.reset()


func _read_swap() -> void:
	for which: Fighter.Hand in [Fighter.Hand.RIGHT, Fighter.Hand.LEFT]:
		var action := &"swap_right" if which == Fighter.Hand.RIGHT else &"swap_left"
		if Input.is_action_just_pressed(action) and equipment.spare(which) != null \
				and (which == Fighter.Hand.RIGHT or abilities.second_hand):
			_wanted_swap = which
	if _wanted_swap < 0:
		return
	# Tombo, gole, descanso ou morte desfazem o pedido; golpe só adia.
	if fighter.state in [Fighter.State.STAGGER, Fighter.State.DOWN, Fighter.State.USE, Fighter.State.REST, Fighter.State.DEAD]:
		_wanted_swap = -1
	elif not _holds_flask and fighter.swap(_wanted_swap):
		_wanted_swap = -1


func _on_weapons_swapped(which: Fighter.Hand) -> void:
	equipment.swap(which)
	_dress()


func _equip(which: Fighter.Hand, weapon: WeaponData) -> void:
	if fighter.weapon(which) == weapon and _dressed:
		return
	fighter.set_weapon(which, weapon)
	rig.set_part(&"hand_left" if which == Fighter.Hand.LEFT else &"hand_right", weapon.part if weapon != null else null)


## As mãos passam a segurar o que o progresso diz.
func _dress() -> void:
	_equip(Fighter.Hand.RIGHT, GearCatalog.find(progress.in_right).weapon.for_hand(Fighter.Hand.RIGHT))
	_equip(Fighter.Hand.LEFT, GearCatalog.find(progress.in_left).weapon.for_hand(Fighter.Hand.LEFT) if abilities.second_hand else null)
	fighter.defense = equipment.defense()
	rig.wear_looks(equipment.looks())
	motor.band = equipment.band()
	_dressed = true
	gear_changed.emit()


func _on_swung() -> void:
	var held := fighter.weapon(fighter.hand)
	if held != null and held.heavy_shake > 0.0 and fighter.attack == held.heavy:
		shook.emit(held.heavy_shake * lerpf(0.6, 1.0, fighter.charge))
	_swing.begin()


func _on_struck(hit: Hit) -> void:
	if not fighter.receive(hit, facing, motor.is_invulnerable()):
		return
	if fighter.state == Fighter.State.DOWN:
		# Pego no fim da esquiva, ele não termina a cambalhota.
		motor.stop()
		facing = -hit.direction if facing.dot(hit.direction) <= 0.0 else hit.direction
	freeze(hit.freeze_s)
	impact.emit(1.0 if hit.launch_m > 0.0 else 0.3 if fighter.state == Fighter.State.BLOCK else 0.6)


func _on_leap_landed() -> void:
	powers.crush()
	_raise_dust()
	shook.emit(0.5)


func _on_parried(hit: Hit) -> void:
	sparks.burst(global_position + Vector3.UP * 1.05 - hit.direction * 0.5, -hit.direction, true)
	freeze(0.12)
	if is_instance_valid(hit.source) and hit.source.has_method(&"parried"):
		hit.source.call(&"parried")


func _on_blocked(hit: Hit) -> void:
	sparks.burst(global_position + Vector3.UP * 1.05 - hit.direction * 0.5, -hit.direction, false)


func _on_died() -> void:
	# Quem renasce enxerga de novo.
	blind_s = 0.0
	lock.release()
	died.emit()


func _remember_ground(delta: float) -> void:
	if not is_on_floor():
		return
	_ground_y = global_position.y
	_safe_wait -= delta
	if _safe_wait <= 0.0:
		_safe_wait = SAFE_EVERY_S
		_safe_position = global_position


## Sem isso, quem dá Alt+Tab segurando uma tecla volta com ela presa.
func _forget_input() -> void:
	for action in GAME_ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)
	_shift.reset()
	_sprint_toggle = false
	_sprint_idle_s = 0.0
	_input.left.reset()
	_input.right.reset()
	_wanted_wait = 0.0
	if motor != null:
		motor.forget_requests()
	# Sem o dedo no botão, a carga soltaria um golpe que ninguém pediu.
	if fighter != null and fighter.state in [Fighter.State.WINDUP, Fighter.State.CHARGE, Fighter.State.BLOCK]:
		fighter.cancel()


func _raise_dust() -> void:
	if not water_steps.in_water:
		dust.puff()


func _on_ability_changed(ability: StringName) -> void:
	if ability == &"ears":
		fighter.parry_s = Fighter.PARRY_EARS_S if abilities.ears else Fighter.PARRY_S
	if ability == &"second_hand":
		rig.set_part(&"arm_left", ARM_DEMON if abilities.second_hand else ARM_STUMP)
		_dress()
