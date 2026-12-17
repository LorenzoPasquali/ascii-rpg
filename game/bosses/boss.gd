class_name Boss
extends CharacterBody3D
## Corpo de um chefe: leva ao cérebro onde o jogador está, anda, bate e
## apanha. Dorme até `begin`. Quem decide é o `BossBrain`.

## No instante da morte, antes de o corpo sumir.
signal slain(boss: Boss)
signal gone
## Pancada no chão, de 0 a 1: a câmera treme com isto.
signal shook(strength: float)

const WORLD_MASK := 0b0001
const PLAYER_MASK := 0b0010
const CHEST_M := 0.95
const GRAVITY := 22.0
const ACCEL := 9.0
const TURN_IN_WINDUP := 0.55
const PATH_EVERY_S := 0.25
const WALKABLE_Y := 0.7
const HEAVY := 30.0

@export var data: BossData
@export var rig: Node3D
## Precisa ter `advance_boss(cérebro, velocidade, frente, delta)`.
@export var animator: Node
@export var hurtboxes: Array[Hurtbox] = []
## Onde fica o anel da mira travada.
@export var lock_mark: Node3D
## Corpos que giram com ele, num chefe comprido.
@export var turning_shapes: Array[CollisionShape3D] = []
## Só em quem cospe fogo; o animador precisa ter `mouth()`.
@export var fire: FireBreath
## Não se afasta mais que isto de onde nasceu.
@export var roam_m := 14.0

var health: Health
var brain: BossBrain
var facing := Vector3.BACK

var _player: Player
var _swing := SwingArea.new()
var _home := Transform3D.IDENTITY
var _freeze_s := 0.0
## Menos que 1 dentro do silêncio do jogador.
var _tempo := 1.0
var _path_wait := 0.0
var _path_step := Vector3.ZERO
var _shape_homes: Array[Vector3] = []


func _ready() -> void:
	add_to_group("lock_target")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	health = Health.new(data.life)
	brain = BossBrain.new(data, health, rng)
	brain.swung.connect(_on_swung)
	brain.died.connect(_on_died)
	for box in hurtboxes:
		box.body = self
		box.struck.connect(_on_struck.bind(box))
	for shape in turning_shapes:
		_shape_homes.append(shape.position)
	_home = global_transform
	_face_home()


func _physics_process(delta: float) -> void:
	_tempo = HushZone.BOSS_TEMPO if HushZone.holds(self, false) else 1.0
	delta *= _tempo
	if _freeze_s > 0.0:
		_freeze_s -= delta
		return
	var to := _to_player()
	var angle := rad_to_deg(wrapf(atan2(to.x, to.z) - atan2(facing.x, facing.z), -PI, PI)) if _has_prey() else 0.0
	brain.step(to.length() if _has_prey() else INF, angle, delta)
	if brain.state == BossBrain.State.DEAD and brain.progress >= 1.0:
		gone.emit()
		queue_free()
		return
	_turn(delta)
	_move(delta)
	_sweep()
	rig.rotation.y = atan2(facing.x, facing.z) - rotation.y
	for i in turning_shapes.size():
		turning_shapes[i].position = _shape_homes[i].rotated(Vector3.UP, rig.rotation.y)
	animator.call(&"advance_boss", brain, velocity, facing, delta)
	_burn(delta)


## A luta começa.
func begin(player: Player) -> void:
	_player = player
	brain.wake()


## Volta ao lugar, inteiro, e espera a próxima luta.
func sleep() -> void:
	_player = null
	_freeze_s = 0.0
	if fire != null:
		fire.stop()
	velocity = Vector3.ZERO
	global_transform = _home
	_face_home()
	brain.sleep()
	reset_physics_interpolation()


func can_be_locked() -> bool:
	return brain.is_fighting()


func lock_point() -> Vector3:
	return lock_mark.global_position


func _face_home() -> void:
	facing = Vector3(global_basis.z.x, 0.0, global_basis.z.z).normalized()


## Há alguém vivo com quem lutar?
func _has_prey() -> bool:
	return is_instance_valid(_player) and not _player.health.is_dead()


func _to_player() -> Vector3:
	return _flat(_player.global_position - global_position) if is_instance_valid(_player) else Vector3.ZERO


func _turn(delta: float) -> void:
	var wanted := _to_player()
	if not brain.can_turn() or not _has_prey() or wanted.length() < 0.1:
		return
	var speed := deg_to_rad(data.turn_deg_per_s) * (TURN_IN_WINDUP if brain.state == BossBrain.State.WINDUP else 1.0)
	var yaw := rotate_toward(atan2(facing.x, facing.z), atan2(wanted.x, wanted.z), speed * delta)
	facing = Vector3(sin(yaw), 0.0, cos(yaw))


func _move(delta: float) -> void:
	var flat := _flat(velocity)
	if brain.state == BossBrain.State.ACTIVE:
		flat = facing * brain.advance_m() / delta
	else:
		flat = flat.move_toward(_way(delta) * brain.speed(), ACCEL * delta)
	# Na beira do que é dele, não vai além.
	var out := _flat(global_position - _home.origin)
	if out.length() > roam_m and flat.dot(out) > 0.0:
		flat -= out.normalized() * flat.dot(out.normalized())
	velocity = Vector3(flat.x, 0.0 if is_on_floor() else velocity.y - GRAVITY * delta, flat.z)
	velocity *= _tempo
	move_and_slide()
	velocity /= _tempo


func _way(delta: float) -> Vector3:
	if not _has_prey() or brain.speed() <= 0.0:
		return Vector3.ZERO
	_path_wait -= delta
	if _path_wait <= 0.0:
		_path_wait = PATH_EVERY_S
		_path_step = AreaPaths.next_step(get_world_3d().navigation_map, global_position, _player.global_position)
	var wanted := _flat(_path_step - global_position)
	if wanted.length() < 0.05:
		return Vector3.ZERO
	wanted = wanted.normalized()
	# De costas para ele, primeiro vira; assim não anda de lado.
	var pace := clampf(wanted.dot(facing), 0.15, 1.0)
	return Steering.direction(wanted, _blocked(wanted, 0.6), _blocked(wanted, 0.0), _blocked(wanted, -0.6), []) * pace


func _blocked(way: Vector3, angle: float) -> bool:
	var from := global_position + Vector3.UP * 0.6
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			from, from + way.rotated(Vector3.UP, angle) * (data.radius_m + 0.8), WORLD_MASK))
	return not hit.is_empty() and hit.normal.y < WALKABLE_Y


func _sweep() -> void:
	if brain.swing_progress < 0.0 or brain.move.kind not in [BossMove.Kind.SWING, BossMove.Kind.SPIN]:
		return
	var attack := brain.attack
	var chest := global_position + Vector3.UP * CHEST_M
	for box in _swing.sweep(get_world_3d().direct_space_state, chest, facing, attack,
			brain.swing_progress, attack.from_right, PLAYER_MASK):
		var away := _flat(box.global_position - chest)
		var hit := Hit.new(attack.damage, away.normalized() if away.length() > 0.05 else facing, attack.damage >= HEAVY, self)
		hit.freeze_s = attack.freeze_s
		hit.launch_m = attack.launch_m
		hit.parryable = attack.parryable
		box.strike(hit)
		_freeze_s = hit.freeze_s


## O fogo sai de onde a boca está neste quadro.
func _burn(delta: float) -> void:
	if fire == null:
		return
	var breathing := brain.move != null and brain.move.kind == BossMove.Kind.FIRE
	if breathing and brain.state == BossBrain.State.ACTIVE:
		if not fire.burning:
			fire.start(brain.attack, self)
		var side := DragonAnimator.fire_angle(brain.attack, brain.progress)
		fire.burn(animator.call(&"mouth"), facing.rotated(Vector3.UP, side), delta)
	elif fire.burning:
		fire.stop()
	elif breathing and brain.state == BossBrain.State.WINDUP:
		fire.charge(animator.call(&"mouth"), brain.progress)


func _on_swung() -> void:
	_swing.begin()
	if brain.move.kind in [BossMove.Kind.SWING, BossMove.Kind.SPIN]:
		shook.emit(clampf(brain.attack.damage / 70.0, 0.0, 0.6))


## O escudo do jogador devolveu o golpe.
func parried() -> void:
	brain.parried()


func _on_struck(hit: Hit, box: Hurtbox) -> void:
	if brain.receive(hit, box.part == &"head"):
		_freeze_s = hit.freeze_s * 0.6


func _on_died() -> void:
	if fire != null:
		fire.stop()
	for box in hurtboxes:
		box.collision_layer = 0
	collision_layer = 0
	collision_mask = WORLD_MASK
	slain.emit(self)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
