class_name TrainingDummy
extends Node3D
## Boneco de treino: balança na direção do golpe, tomba sem vida e levanta
## inteiro depois de um tempo.

const LIFE := 120.0
const DOWN_S := 3.0
const FALL_S := 0.45
const RISE_S := 0.7
## Mola do balanço.
const STIFFNESS := 130.0
const DAMPING := 7.0
const PUSH := 4.2
const PUSH_HEAVY := 8.0
const MAX_TILT := 0.8

@export var pivot: Node3D
@export var hurtbox: Hurtbox

var health := Health.new(LIFE)

## Inclinação no plano do chão, em radianos (x, z).
var _tilt := Vector2.ZERO
var _speed := Vector2.ZERO
var _fall_direction := Vector2.DOWN
var _down_s := -1.0
var _freeze_s := 0.0
var _layer := 0


func _ready() -> void:
	add_to_group("lock_target")
	_layer = hurtbox.collision_layer
	hurtbox.struck.connect(_on_struck)


func _physics_process(delta: float) -> void:
	if _freeze_s > 0.0:
		_freeze_s -= delta
		return
	_step(delta)


func is_down() -> bool:
	return _down_s >= 0.0


func can_be_locked() -> bool:
	return not is_down() and is_visible_in_tree()


func lock_point() -> Vector3:
	return hurtbox.global_position


func _step(delta: float) -> void:
	if is_down():
		_down_s += delta
		var fallen := smoothstep(0.0, FALL_S, _down_s) - smoothstep(DOWN_S, DOWN_S + RISE_S, _down_s)
		# Cai acelerando, como peso morto.
		_tilt = _fall_direction * fallen * fallen * 1.45
		if _down_s >= DOWN_S + RISE_S:
			_down_s = -1.0
			_speed = Vector2.ZERO
			health.refill()
			hurtbox.collision_layer = _layer
	else:
		_speed += (-_tilt * STIFFNESS - _speed * DAMPING) * delta
		_tilt = (_tilt + _speed * delta).limit_length(MAX_TILT)
	_lean()


func _lean() -> void:
	var angle := _tilt.length()
	if angle < 0.0001:
		pivot.basis = Basis.IDENTITY
		return
	var direction := Vector3(_tilt.x, 0.0, _tilt.y) / angle
	var local := global_basis.inverse() * direction
	pivot.basis = Basis(Vector3.UP.cross(local).normalized(), angle)


func _on_struck(hit: Hit) -> void:
	if is_down():
		return
	var push := Vector2(hit.direction.x, hit.direction.z)
	_speed += push * (PUSH_HEAVY if hit.heavy else PUSH)
	_freeze_s = hit.freeze_s
	health.take(hit.damage)
	if health.is_dead():
		_fall_direction = push.normalized()
		_down_s = 0.0
		hurtbox.collision_layer = 0
