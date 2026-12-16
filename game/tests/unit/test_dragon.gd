extends GutTest
# O corpo do dragão: pisa, aponta e gira onde os golpes dizem que ele está.

const St := BossBrain.State
const STEP := 1.0 / 60.0

var dragon: Boss
var animator: DragonAnimator


func before_each():
	dragon = load("res://bosses/types/dragon.tscn").instantiate()
	add_child_autofree(dragon)
	dragon.set_physics_process(false)
	animator = dragon.animator


func _advance(seconds: float, velocity := Vector3.ZERO, facing := Vector3.BACK) -> void:
	for i in int(seconds / STEP):
		animator.advance_boss(dragon.brain, velocity, facing, STEP)


func _move(id: StringName) -> BossMove:
	for move in dragon.data.moves:
		if move.id == id:
			return move
	return null


## Passa pelo golpe inteiro e chama `check` a cada quadro que bate.
func _play(id: StringName, check: Callable) -> void:
	var brain := dragon.brain
	brain.move = _move(id)
	brain.attack = brain.move.attack
	while brain.attack != null:
		for part: Array in [[St.WINDUP, brain.attack.windup_s], [St.ACTIVE, brain.attack.active_s], [St.RECOVER, brain.attack.recover_s]]:
			brain.state = part[0]
			for i in int(part[1] / STEP):
				brain.progress = (i + 1) * STEP / part[1]
				animator.advance_boss(brain, Vector3.ZERO, Vector3.BACK, STEP)
				check.call(brain.state, brain.progress)
		brain.attack = brain.attack.next


func _paws() -> Array:
	return dragon.find_children("Paw", "Node3D", true, false)


func test_the_feet_stay_on_the_ground():
	dragon.brain.state = St.WALK
	for i in 120:
		_advance(STEP, Vector3.BACK * dragon.data.walk_mps)
		var lowest := 9.0
		for paw: Node3D in _paws():
			lowest = minf(lowest, paw.global_position.y)
		assert_between(lowest, 0.12, 0.18)


func test_a_planted_foot_does_not_slide():
	dragon.brain.state = St.WALK
	var speed := Vector3.BACK * dragon.data.walk_mps
	_advance(2.0, speed)
	var paw: Node3D = _paws()[0]
	var worst := 0.0
	for i in 120:
		var before := paw.global_position
		dragon.position += speed * STEP
		_advance(STEP, speed)
		if before.y < 0.1535 and paw.global_position.y < 0.1535:
			worst = maxf(worst, Vector2(paw.global_position.x - before.x, paw.global_position.z - before.z).length() / STEP)
	assert_lt(worst, 0.2, "m/s no chão")


func test_nothing_goes_under_the_ground():
	var lowest := [9.0]
	var bones: Array = animator.tail + [animator.sting, animator.head, animator.muzzle]
	var look := func(_state: int, _progress: float) -> void:
		for bone: Node3D in bones:
			lowest[0] = minf(lowest[0], bone.global_position.y)
	for move in dragon.data.moves:
		_play(move.id, look)
	assert_gt(lowest[0], 0.1)


func test_the_mouth_points_at_the_fire():
	var attack := _move(&"fire").attack
	var worst := [0.0]
	_play(&"fire", func(state: int, progress: float) -> void:
		if state == St.ACTIVE and progress > 0.1:
			var out := -animator.mouth().basis.z
			var angle := atan2(out.x, out.z)
			worst[0] = maxf(worst[0], absf(angle_difference(angle, DragonAnimator.fire_angle(attack, progress)))))
	assert_lt(rad_to_deg(worst[0]), 8.0)


func test_the_tail_is_where_it_hurts():
	var attack := _move(&"tail").attack
	var missed := [0]
	_play(&"tail", func(state: int, progress: float) -> void:
		if state != St.ACTIVE or progress < 0.25 or progress > 0.95:
			return
		var tip := animator.tail_tip()
		tip.y = 0.0
		assert_between(tip.length(), 3.5, attack.reach_m + 0.8)
		var at := tip.limit_length(attack.reach_m - 0.2)
		if not SwingArea.covers(Vector3.ZERO, Vector3.BACK, at, 0.35, attack, progress, true):
			missed[0] += 1)
	assert_eq(missed[0], 0)


func test_every_move_has_its_pose():
	for move in dragon.data.moves:
		var attack := move.attack
		while attack != null:
			assert_true(DragonPoses.POSES.has(StringName(String(attack.pose).trim_suffix("_left"))), move.id)
			attack = attack.next


func test_the_moves_flow_without_jumps():
	for move in dragon.data.moves:
		if move.kind == BossMove.Kind.SPIN:
			continue
		dragon.brain.state = St.WALK
		_advance(0.5)
		var last := [animator.mouth().origin]
		var worst := [0.0]
		_play(move.id, func(_state: int, _progress: float) -> void:
			worst[0] = maxf(worst[0], animator.mouth().origin.distance_to(last[0]))
			last[0] = animator.mouth().origin)
		assert_lt(worst[0], 0.6, move.id)


func test_the_dragon_is_light_enough():
	var triangles := 0
	for part: MeshInstance3D in dragon.find_children("*", "MeshInstance3D", true, false):
		var mesh := part.mesh as ArrayMesh
		if mesh != null:
			var count := mesh.surface_get_array_index_len(0)
			triangles += (count if count > 0 else mesh.surface_get_array_len(0)) / 3
	assert_between(triangles, 15000, 38000)


func test_the_head_hurts_more():
	dragon.brain.wake()
	var head: Hurtbox
	for box in dragon.hurtboxes:
		if box.part == &"head":
			head = box
	head.strike(Hit.new(100.0, Vector3.FORWARD, false, null))
	assert_almost_eq(dragon.health.current, 1000.0 - 130.0, 0.01)
