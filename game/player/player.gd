class_name Player
extends CharacterBody3D
## O personagem: lê os controles, pergunta ao motor a velocidade, move o
## corpo e gira o boneco para o cursor.

signal stepped_in_water(position: Vector3)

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

var motor: PlayerMotor
var stamina: Stamina
var facing := Vector3.BACK

var _input := PlayerInput.new()
var _shift := TapOrHold.new()
var _safe_position := Vector3.ZERO
var _safe_wait := 0.0
var _ground_y := 0.0


func _ready() -> void:
	# Cópia própria: recuperar uma habilidade não pode mudar o arquivo.
	abilities = abilities.duplicate()
	abilities.changed_ability.connect(_on_ability_changed)
	stamina = Stamina.new(tuning.stamina_max, tuning.regen_per_s, tuning.regen_delay_s)
	motor = PlayerMotor.new(tuning, abilities, stamina)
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
	reset_physics_interpolation()


func _read_input(delta: float) -> void:
	_shift.update(Input.is_action_just_pressed("dodge"), Input.is_action_just_released("dodge"),
			delta, Engine.get_process_frames())
	var camera := get_viewport().get_camera_3d()
	var yaw := camera.global_rotation.y if camera != null else 0.0
	_input.move = Aim.world_move(Input.get_vector("move_left", "move_right", "move_forward", "move_back"), yaw)
	_input.run = _shift.holding
	_input.dodge = _shift.tapped
	_input.jump = Input.is_action_just_pressed("jump")
	if camera != null:
		var mouse := get_viewport().get_mouse_position()
		facing = Aim.facing(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse),
				aim_center(), facing)
	_input.facing = facing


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
	if motor != null:
		motor.forget_requests()


func _raise_dust() -> void:
	if not water_steps.in_water:
		dust.puff()


func _on_ability_changed(ability: StringName) -> void:
	if ability == &"second_hand":
		rig.set_part(&"arm_left", ARM_DEMON if abilities.second_hand else ARM_STUMP)
