class_name Enemy
extends CharacterBody3D
## Corpo de um inimigo comum: leva ao cérebro o que percebe, anda, bate e
## apanha. Quem decide é o `EnemyBrain`.

signal gone

## Até onde os olhos veem o contorno de um enterrado.
const OUTLINE_M := 12.0
const HURTBOX_LAYER := 0b0100
const WORLD_MASK := 0b0001
const PLAYER_MASK := 0b0010
const CHEST_M := 0.95
const GRAVITY := 22.0
const ACCEL := 16.0
const SENSE_EVERY := 12
const WHISKER_M := 1.3
const WHISKER_ANGLE := deg_to_rad(35.0)
const NEAR_M := 1.5
const STUCK_S := 3.0
const APPROACH_S := 3.0
const ARRIVED_M := 0.4
const TURN_IN_WINDUP := 0.6
## De quanto em quanto tempo o caminho é refeito.
const PATH_EVERY_S := 0.25
## Mais alto ou mais baixo que isto, o jogador está em outro andar.
const FLOOR_M := 1.4
## Subida mais suave que isto não é parede.
const WALKABLE_Y := 0.7

@export var data: EnemyData
## Voltas da patrulha, a partir do posto. Vazia: fica parado.
@export var patrol_points: PackedVector3Array = []
@export var rig: Node3D
@export var animator: EnemyAnimator
@export var hurtbox: Hurtbox
@export var life_bar: EnemyLifeBar

var health: Health
var brain: EnemyBrain
var facing := Vector3.BACK
## Dividida pelo grupo; sozinho, ele tem a própria.
var turns := AttackTurns.new()
var owns_turns := true
## Nome do posto, para o mundo lembrar quem já caiu.
var post := &""

var _rng := RandomNumberGenerator.new()
var _senses := EnemySenses.new()
var _swing := SwingArea.new()
var _player: Player
var _home := Vector3.ZERO
var _sees := false
var _tick := 0
var _freeze_s := 0.0
var _approach := 0.0
var _point := 0
var _pause := 0.0
var _circle_side := 1.0
var _stuck := 0.0
var _stuck_from := Vector3.ZERO
var _path_wait := 0.0
var _path_goal := Vector3.INF
var _path_step := Vector3.ZERO
## O contorno frio do enterrado, que os olhos enxergam.
@export var outline_mark: Node3D
var _layer := 0
var _posed := false
var _tempo := 1.0


func _ready() -> void:
	add_to_group("lock_target")
	add_to_group("enemy")
	_rng.randomize()
	_tick = _rng.randi_range(0, SENSE_EVERY - 1)
	_circle_side = 1.0 if _rng.randf() < 0.5 else -1.0
	health = Health.new(data.life)
	brain = EnemyBrain.new(data, health, _rng)
	brain.swung.connect(_swing.begin)
	brain.died.connect(_on_died)
	hurtbox.struck.connect(_on_struck)
	life_bar.watch(health)
	if data.buried and data.bury_m <= 0.0:
		# Todas as estátuas na mesma pose, iguais às de enfeite.
		animator.still()
	_home = global_position
	_stuck_from = _home
	facing = Vector3(global_basis.z.x, 0.0, global_basis.z.z).normalized()


func _physics_process(delta: float) -> void:
	# No silêncio, o tempo dele corre mais devagar.
	_tempo = HushZone.ENEMY_TEMPO if HushZone.holds(self, false) else 1.0
	delta *= _tempo
	if _freeze_s > 0.0:
		_freeze_s -= delta
		return
	if owns_turns:
		turns.tick(delta)
	_perceive()
	var distance := _to_player().length() if _player != null else INF
	if _player != null and absf(_player.global_position.y - global_position.y) > FLOOR_M:
		# Em outro andar não adianta bater: continua no caminho até ele.
		distance = maxf(distance, EnemyBrain.ASK_M + 0.1)
	_path_wait -= delta
	brain.step(_sees, distance, _flat(_home - global_position).length(), _ask_turn(distance, delta), delta)
	if brain.state == EnemyBrain.State.GRABBED:
		# Quem segura o põe no lugar; ele só se mexe por dentro.
		rig.rotation.y = atan2(facing.x, facing.z) - rotation.y
		animator.advance(brain, Vector3.ZERO, facing, delta)
		return
	if brain.state == EnemyBrain.State.DEAD and brain.progress >= 1.0:
		gone.emit()
		queue_free()
		return
	_turn(delta)
	_move(delta)
	_sweep()
	if data.buried:
		_show_buried()
	rig.rotation.y = atan2(facing.x, facing.z) - rotation.y
	# Estátua não respira: uma pose só, até acordar.
	if brain.state == EnemyBrain.State.BURIED and data.bury_m <= 0.0:
		if not _posed:
			animator.advance(brain, Vector3.ZERO, facing, 1.0)
			_posed = true
		return
	_posed = false
	animator.advance(brain, velocity, facing, delta)


func can_be_locked() -> bool:
	return brain.state not in [EnemyBrain.State.DEAD, EnemyBrain.State.BURIED]


## O contorno frio do enterrado está à vista (só com os olhos).
func outlined() -> bool:
	return outline_mark != null and outline_mark.visible


## Enterrado: some debaixo da lama e não esbarra em ninguém; subindo, aparece.
func _show_buried() -> void:
	var buried := brain.state == EnemyBrain.State.BURIED
	var down := 0.0
	if buried:
		down = 1.0
	elif brain.state == EnemyBrain.State.RISING:
		down = 1.0 - smoothstep(0.0, 1.0, brain.progress)
	rig.position.y = -data.bury_m * down
	hurtbox.collision_layer = 0 if buried else HURTBOX_LAYER
	# Só quem está debaixo da terra sai do caminho; a estátua é sólida.
	if buried and collision_layer != 0 and data.bury_m > 0.0:
		_layer = collision_layer
		collision_layer = 0
	elif not buried and collision_layer == 0 and brain.state != EnemyBrain.State.DEAD and brain.state != EnemyBrain.State.GRABBED and _layer != 0:
		collision_layer = _layer
	if outline_mark != null:
		var sees := _player != null and _player.abilities.eyes \
				and global_position.distance_to(_player.global_position) <= OUTLINE_M
		outline_mark.visible = buried and sees


func lock_point() -> Vector3:
	return hurtbox.global_position


func _perceive() -> void:
	_tick += 1
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _player == null:
		_sees = false
		return
	if _player.health.is_dead() or _player.is_resting():
		# Larga o corpo caído, ou quem descansa, e volta ao posto.
		_sees = false
		brain.forget()
	elif _tick % SENSE_EVERY == 0:
		_sees = _senses.sees(get_world_3d().direct_space_state, global_position + Vector3.UP * CHEST_M, facing,
				_player.global_position + Vector3.UP * CHEST_M, _player.noise_m(), data)
		# Já caçando, não precisa estar de frente: basta nada tapar.
		if not _sees and brain.is_hunting() and _to_player().length() < data.sight_m:
			_sees = _clear(global_position + Vector3.UP * CHEST_M, _player.global_position + Vector3.UP * CHEST_M)


func _ask_turn(distance: float, delta: float) -> bool:
	if not brain.wants_turn(distance) or not turns.ask(self):
		_approach = 0.0
		turns.release(self)
		return false
	_approach = 0.0 if brain.is_attacking() else _approach + delta
	if _approach > APPROACH_S:
		brain.give_up_turn()
		turns.release(self)
		return false
	return true


func _turn(delta: float) -> void:
	if not brain.can_turn():
		return
	var wanted := facing
	if brain.state in [EnemyBrain.State.PATROL, EnemyBrain.State.RETURN]:
		if _flat(velocity).length() > 0.2:
			wanted = _flat(velocity).normalized()
	elif _player != null:
		wanted = _to_player().normalized()
	if wanted.length() < 0.5:
		return
	var speed := deg_to_rad(data.turn_deg_per_s) * (TURN_IN_WINDUP if brain.state == EnemyBrain.State.WINDUP else 1.0)
	var yaw := rotate_toward(atan2(facing.x, facing.z), atan2(wanted.x, wanted.z), speed * delta)
	facing = Vector3(sin(yaw), 0.0, cos(yaw))
	brain.direction = facing


func _move(delta: float) -> void:
	var forced: Variant = brain.forced_velocity(delta)
	var flat := _flat(velocity)
	if forced != null:
		flat = forced
	else:
		flat = flat.move_toward(_way(delta) * brain.speed(), ACCEL * delta)
	velocity = Vector3(flat.x, 0.0 if is_on_floor() else velocity.y - GRAVITY * delta, flat.z)
	velocity *= _tempo
	move_and_slide()
	velocity /= _tempo
	_watch_progress(delta)


## Rumo pedido pelo estado, já desviado dos obstáculos.
func _way(delta: float) -> Vector3:
	var wanted := Vector3.ZERO
	match brain.state:
		EnemyBrain.State.PATROL: wanted = _patrol(delta)
		EnemyBrain.State.RETURN: wanted = _along(_home)
		EnemyBrain.State.CHASE: wanted = _along(_player.global_position) if _player != null else Vector3.ZERO
		EnemyBrain.State.CIRCLE:
			var to := _to_player()
			var out := clampf(EnemyBrain.CIRCLE_M - to.length(), -1.0, 1.0)
			wanted = to.normalized().rotated(Vector3.UP, PI * 0.5 * _circle_side) - to.normalized() * out * 1.5
	if wanted.length() < 0.05:
		return Vector3.ZERO
	wanted = wanted.normalized()
	var ahead := _blocked(wanted, 0.0)
	if ahead and brain.state == EnemyBrain.State.CIRCLE:
		_circle_side = -_circle_side
		return Vector3.ZERO
	return Steering.direction(wanted, _blocked(wanted, WHISKER_ANGLE), ahead, _blocked(wanted, -WHISKER_ANGLE), _neighbours())


## Rumo até `goal` pelo caminho da área, dando a volta nas paredes.
func _along(goal: Vector3) -> Vector3:
	if _path_wait <= 0.0 or _path_goal.distance_to(goal) > 2.0:
		_path_wait = PATH_EVERY_S
		_path_goal = goal
		_path_step = AreaPaths.next_step(get_world_3d().navigation_map, global_position, goal)
	# Caminho livre: mira onde ele está agora, e não onde estava.
	return _flat((goal if _path_step.is_equal_approx(_path_goal) else _path_step) - global_position)


func _patrol(delta: float) -> Vector3:
	if patrol_points.is_empty():
		return Vector3.ZERO
	var to := _flat(_home + patrol_points[_point] - global_position)
	if to.length() > ARRIVED_M:
		return _along(_home + patrol_points[_point]) if _pause <= 0.0 else Vector3.ZERO
	if _pause <= 0.0:
		_pause = _rng.randf_range(1.5, 3.0)
	_pause -= delta
	if _pause <= 0.0:
		_next_point()
	return Vector3.ZERO


func _next_point() -> void:
	_pause = 0.0
	if not patrol_points.is_empty():
		_point = (_point + 1) % patrol_points.size()


## Andando sem sair do lugar por muito tempo, não há caminho: desiste.
func _watch_progress(delta: float) -> void:
	var walking := brain.state in [EnemyBrain.State.CHASE, EnemyBrain.State.RETURN] \
			or (brain.state == EnemyBrain.State.PATROL and _pause <= 0.0 and not patrol_points.is_empty())
	if not walking or _flat(global_position - _stuck_from).length() > 0.8:
		_stuck = 0.0
		_stuck_from = global_position
		return
	_stuck += delta
	if _stuck < STUCK_S:
		return
	_stuck = 0.0
	match brain.state:
		EnemyBrain.State.CHASE: brain.forget()
		EnemyBrain.State.RETURN: _home = global_position
		EnemyBrain.State.PATROL: _next_point()


func _sweep() -> void:
	if brain.swing_progress < 0.0:
		return
	var chest := global_position + Vector3.UP * CHEST_M
	for box in _swing.sweep(get_world_3d().direct_space_state, chest, facing, brain.attack,
			brain.swing_progress, brain.attack.from_right, PLAYER_MASK):
		var away := _flat(box.global_position - chest)
		var hit := Hit.new(brain.attack.damage, away.normalized() if away.length() > 0.05 else facing,
				brain.attack.damage >= 30.0, self)
		hit.freeze_s = brain.attack.freeze_s
		box.strike(hit)
		_freeze_s = hit.freeze_s


## O agarrão: some do caminho dos outros enquanto está no ar.
func grab() -> bool:
	if brain.state in [EnemyBrain.State.DEAD, EnemyBrain.State.RETURN]:
		return false
	turns.release(self)
	brain.grabbed()
	_layer = collision_layer
	collision_layer = 0
	velocity = Vector3.ZERO
	return true


## Bate no chão em `at`.
func slam(damage: float, at: Vector3) -> void:
	_put_down(at)
	brain.slammed(damage)


func let_go(at: Vector3) -> void:
	_put_down(at)
	brain.released()


func _put_down(at: Vector3) -> void:
	global_position = at
	if brain.state != EnemyBrain.State.DEAD:
		collision_layer = _layer
	reset_physics_interpolation()


## O escudo do jogador devolveu o golpe: cambaleia para trás.
func parried() -> void:
	brain.push = -facing
	brain.parried()


func _on_struck(hit: Hit) -> void:
	if brain.receive(hit):
		_freeze_s = hit.freeze_s


func _on_died() -> void:
	turns.release(self)
	hurtbox.collision_layer = 0
	collision_layer = 0
	collision_mask = WORLD_MASK


func _blocked(way: Vector3, angle: float) -> bool:
	var from := global_position + Vector3.UP * 0.45
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			from, from + way.rotated(Vector3.UP, angle) * (WHISKER_M + data.radius_m), WORLD_MASK))
	return not hit.is_empty() and hit.normal.y < WALKABLE_Y


func _clear(from: Vector3, to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)).is_empty()


func _neighbours() -> PackedVector3Array:
	var near := PackedVector3Array()
	for other: Node3D in get_tree().get_nodes_in_group("enemy"):
		var to := _flat(other.global_position - global_position)
		if other != self and to.length() < NEAR_M:
			near.append(to)
	return near


func _to_player() -> Vector3:
	return _flat(_player.global_position - global_position)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
