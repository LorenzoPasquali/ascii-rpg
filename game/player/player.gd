class_name Player
extends CharacterBody3D
## O personagem: lê os controles, pergunta ao motor a velocidade, move o
## corpo e gira o boneco para o cursor.

signal stepped_in_water(position: Vector3)
signal hit_landed(target: Hurtbox, hit: Hit)
## Pancada dada ou levada, de 0 a 1: a câmera treme com isto.
signal impact(strength: float)
signal died

const GAME_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"attack_left", &"attack_right", &"dodge", &"jump",
]
const ARM_STUMP := preload("res://player/rig/parts/arm_left_stump.tscn")
const ARM_DEMON := preload("res://player/rig/parts/arm_left_demon.tscn")
## Altura do plano onde o cursor é lido: o meio do corpo.
const AIM_HEIGHT_M := 0.9
const TURN_PER_S := 18.0
const SINK_M := 0.35
const ENEMY_MASK := 0b0100
const FALL_LIMIT_Y := -10.0
const SAFE_EVERY_S := 0.5

@export var tuning: PlayerTuning
@export var abilities: PlayerAbilities
@export var rig: PlayerRig
@export var animator: RigAnimator
## Luz que ele carrega na masmorra.
@export var lantern: OmniLight3D
@export var water_steps: WaterSteps
@export var dust: PlayerDust
@export_group("Combate")
@export var life := 100.0
@export var hurtbox: Hurtbox
@export var sparks: HitSparks
@export var trail: BladeTrail
@export var right_weapon: WeaponData
## O que a mão esquerda pode segurar; a primeira é a garra.
@export var left_options: Array[WeaponData] = []

var motor: PlayerMotor
var stamina: Stamina
var facing := Vector3.BACK
var health: Health
var fighter: Fighter
var lock := LockOn.new()
var left_choice := 0

var _input := PlayerInput.new()
var _shift := TapOrHold.new()
var _safe_position := Vector3.ZERO
var _safe_wait := 0.0
var _ground_y := 0.0
var _start_position := Vector3.ZERO
var _swing := SwingArea.new()
var _freeze_s := 0.0
## O quadro anterior estava congelado.
var _kept := false


func _ready() -> void:
	# Cópia própria: recuperar uma habilidade não pode mudar o arquivo.
	abilities = abilities.duplicate()
	abilities.changed_ability.connect(_on_ability_changed)
	stamina = Stamina.new(tuning.stamina_max, tuning.regen_per_s, tuning.regen_delay_s)
	motor = PlayerMotor.new(tuning, abilities, stamina)
	health = Health.new(life)
	health.died.connect(_on_died)
	fighter = Fighter.new(stamina, health)
	fighter.swung.connect(_on_swung)
	fighter.blocked.connect(_on_blocked)
	motor.fighter = fighter
	animator.fighter = fighter
	hurtbox.struck.connect(_on_struck)
	_equip(Fighter.Hand.RIGHT, right_weapon)
	_equip_left()
	motor.landed.connect(_raise_dust)
	motor.dodged.connect(_raise_dust)
	water_steps.stepped.connect(stepped_in_water.emit)
	_start_position = global_position
	_safe_position = global_position
	_ground_y = global_position.y


func _process(_delta: float) -> void:
	RenderingServer.global_shader_parameter_set("player_position", get_global_transform_interpolated().origin)


func _physics_process(delta: float) -> void:
	if global_position.y < FALL_LIMIT_Y:
		respawn()
	_read_input(delta)
	if _freeze_s > 0.0:
		_freeze_s -= delta
		return
	fighter.step(_input, is_on_floor() and motor.state == PlayerMotor.State.GROUND, delta)
	velocity = motor.step(_input, is_on_floor(), delta)
	move_and_slide()
	# Devolve a velocidade real: encostado na parede, ele está parado.
	motor.velocity = velocity
	_remember_ground(delta)
	water_steps.advance(global_position, is_on_floor())
	dust.set_running(motor.running and is_on_floor() and not water_steps.in_water)
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-TURN_PER_S * delta))
	rig.position.y = move_toward(rig.position.y, -SINK_M if water_steps.in_water else 0.0, delta)
	animator.advance(motor, facing, delta)
	_sweep()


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


## Depois da morte: volta ao começo, inteiro.
func revive() -> void:
	_safe_position = _start_position
	health.refill()
	stamina.refill()
	fighter.revive()
	_freeze_s = 0.0
	_forget_input()
	respawn()


## Para só ele por um instante; o mundo continua.
func freeze(seconds: float) -> void:
	_freeze_s = maxf(_freeze_s, seconds)


## Até onde os inimigos ouvem o que ele está fazendo.
func noise_m() -> float:
	if motor.running or fighter.swing_progress >= 0.0:
		return 6.0
	return 2.5 if Vector2(velocity.x, velocity.z).length() > 0.5 else 0.0


## Passa para a próxima opção da mão esquerda.
func cycle_left_weapon() -> void:
	left_choice = (left_choice + 1) % left_options.size()
	_equip_left()


func _read_input(delta: float) -> void:
	_shift.update(Input.is_action_just_pressed("dodge"), Input.is_action_just_released("dodge"),
			delta, Engine.get_process_frames())
	var camera := get_viewport().get_camera_3d()
	var yaw := camera.global_rotation.y if camera != null else 0.0
	_input.move = Aim.world_move(Input.get_vector("move_left", "move_right", "move_forward", "move_back"), yaw)
	_input.run = _shift.holding
	# Congelado, ninguém consome os pedidos: guarda até voltar.
	var frozen := _freeze_s > 0.0
	_input.dodge = _shift.tapped or (_kept and _input.dodge)
	_input.jump = Input.is_action_just_pressed("jump") or (_kept and _input.jump)
	_kept = frozen
	var left_clicked := Input.is_action_just_pressed("attack_left")
	var left_held := Input.is_action_pressed("attack_left")
	var right_clicked := Input.is_action_just_pressed("attack_right")
	var right_held := Input.is_action_pressed("attack_right")
	if fighter.weapon(Fighter.Hand.LEFT) == null:
		# Com uma mão só, os dois botões são dela.
		right_clicked = right_clicked or left_clicked
		right_held = right_held or left_held
		left_clicked = false
		left_held = false
	_input.left.update(left_clicked, left_held, delta)
	_input.right.update(right_clicked, right_held, delta)
	_read_lock()
	if fighter.can_turn():
		if lock.target != null:
			facing = lock.facing(global_position, facing)
		elif camera != null:
			facing = _cursor_facing(camera)
	_input.facing = facing


func _cursor_facing(camera: Camera3D) -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	if camera is GameCamera:
		origin -= (camera as GameCamera).shake_offset
	return Aim.facing(origin, camera.project_ray_normal(mouse), aim_center(), facing)


func _read_lock() -> void:
	lock.refresh(global_position)
	var wants_toggle := Input.is_action_just_pressed("lock_target")
	var wants_next := Input.is_action_just_pressed("switch_target")
	if health.is_dead() or not (wants_toggle or wants_next):
		return
	var targets: Array[Node3D] = []
	targets.assign(get_tree().get_nodes_in_group("lock_target"))
	if wants_toggle:
		lock.toggle(global_position, facing, targets)
	else:
		lock.next(global_position, targets)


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


func _equip(which: Fighter.Hand, weapon: WeaponData) -> void:
	fighter.set_weapon(which, weapon)
	rig.set_part(&"hand_left" if which == Fighter.Hand.LEFT else &"hand_right", weapon.part if weapon != null else null)


func _equip_left() -> void:
	_equip(Fighter.Hand.LEFT, left_options[left_choice] if abilities.second_hand and not left_options.is_empty() else null)


func _on_swung() -> void:
	_swing.begin()


func _on_struck(hit: Hit) -> void:
	if not fighter.receive(hit, facing, motor.is_invulnerable()):
		return
	freeze(hit.freeze_s)
	impact.emit(0.3 if fighter.state == Fighter.State.BLOCK else 0.6)


func _on_blocked(hit: Hit) -> void:
	sparks.burst(global_position + Vector3.UP * 1.05 - hit.direction * 0.5, -hit.direction, false)


func _on_died() -> void:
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
		Input.action_release(action)
	_shift.reset()
	_input.left.reset()
	_input.right.reset()
	if motor != null:
		motor.forget_requests()
	# Sem o dedo no botão, a carga soltaria um golpe que ninguém pediu.
	if fighter != null and fighter.state in [Fighter.State.WINDUP, Fighter.State.CHARGE, Fighter.State.BLOCK]:
		fighter.cancel()


func _raise_dust() -> void:
	if not water_steps.in_water:
		dust.puff()


func _on_ability_changed(ability: StringName) -> void:
	if ability == &"second_hand":
		rig.set_part(&"arm_left", ARM_DEMON if abilities.second_hand else ARM_STUMP)
		_equip_left()
