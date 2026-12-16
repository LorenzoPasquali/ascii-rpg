class_name SwingArea
extends RefCounted
## Quem a lâmina alcança: um leque à frente, que se abre junto com o golpe.

const WORLD_MASK := 0b0001
const HEIGHT_M := 1.2
## Colado assim, o golpe pega em qualquer ponto do leque.
const TOUCHING_M := 0.25

var _already: Array[Node3D] = []


## `progress` (0 a 1) é quanto do arco a lâmina já percorreu.
static func covers(origin: Vector3, facing: Vector3, target: Vector3, target_radius: float,
		attack: AttackData, progress: float, from_right: bool) -> bool:
	var to := target - origin
	if absf(to.y) > HEIGHT_M:
		return false
	var distance := Vector2(to.x, to.z).length()
	if distance - target_radius > attack.reach_m:
		return false
	var angle := wrapf(atan2(to.x, to.z) - atan2(facing.x, facing.z), -PI, PI)
	var half := deg_to_rad(attack.arc_deg) * 0.5
	if distance <= target_radius + TOUCHING_M:
		return absf(angle) < PI * 0.6
	# A esquerda de quem bate é o lado positivo.
	if not from_right:
		angle = -angle
	var width := asin(clampf(target_radius / distance, 0.0, 1.0))
	var lead := -half + half * 2.0 * clampf(progress, 0.0, 1.0)
	var tail := maxf(-half, lead - deg_to_rad(attack.width_deg)) if attack.width_deg > 0.0 else -half
	return angle + width >= tail and angle - width <= lead


## Começa um golpe novo: todos podem apanhar de novo.
func begin() -> void:
	_already.clear()


## `origin` é o peito de quem bate. Devolve só quem foi alcançado agora.
func sweep(space: PhysicsDirectSpaceState3D, origin: Vector3, facing: Vector3, attack: AttackData,
		progress: float, from_right: bool, mask: int) -> Array[Hurtbox]:
	var ball := SphereShape3D.new()
	ball.radius = attack.reach_m + 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = origin
	query.collision_mask = mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var reached: Array[Hurtbox] = []
	for found in space.intersect_shape(query):
		var box := found.collider as Hurtbox
		if box == null or box.victim() in _already:
			continue
		var at := box.global_position
		if covers(origin, facing, at, box.radius_m, attack, progress, from_right) and _sees(space, origin, at):
			_keep(reached, box)
	for box in reached:
		_already.append(box.victim())
	return reached


## Uma parte por corpo; se a cabeça está entre elas, é a cabeça.
static func _keep(reached: Array[Hurtbox], box: Hurtbox) -> void:
	for i in reached.size():
		if reached[i].victim() == box.victim():
			if box.part == &"head":
				reached[i] = box
			return
	reached.append(box)


static func _sees(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)).is_empty()
