class_name ThreatMarks
extends Control
## Os ouvidos: quando alguém vai bater de onde ele não vê (pelas costas ou
## fora da tela), uma marca aparece em volta do meio da tela, do lado de onde
## o golpe vem.

const REACH_M := 8.0
## Além deste ângulo da frente dele, é pelas costas.
const BEHIND_DEG := 100.0
const MOST := 3
## Distância do meio da tela, em partes da altura: longe das barras.
const RING := 0.27

@export var marks: Array[Label] = []

var _player: Player


func watch(player: Player) -> void:
	_player = player


func listening() -> bool:
	return _player != null and _player.abilities.ears


## Índices de quem marcar, do mais perto ao mais longe.
static func pick(from: Vector3, facing: Vector3, places: PackedVector3Array, on_screen: Array) -> PackedInt32Array:
	var found: Array = []
	for i in places.size():
		var to := places[i] - from
		to.y = 0.0
		if to.length() > REACH_M or to.length() < 0.01:
			continue
		var behind := rad_to_deg(facing.angle_to(to.normalized())) > BEHIND_DEG
		if behind or not on_screen[i]:
			found.append([to.length(), i])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var made := PackedInt32Array()
	for entry: Array in found.slice(0, MOST):
		made.append(entry[1])
	return made


## Direção na tela (y para baixo) de algo que está em `way`, no chão.
static func screen_direction(camera: Basis, way: Vector3) -> Vector2:
	var ahead := -camera.z
	ahead.y = 0.0
	var made := Vector2(way.dot(camera.x), -way.dot(ahead.normalized()))
	return made.normalized() if made.length() > 0.001 else Vector2.UP


func _process(_delta: float) -> void:
	var chosen := PackedInt32Array()
	var places := PackedVector3Array()
	var camera := get_viewport().get_camera_3d()
	if listening() and camera != null and not _player.health.is_dead():
		var on_screen: Array = []
		for node: Node in get_tree().get_nodes_in_group("lock_target"):
			var body := node as Node3D
			if body == null or not _about_to_hit(body):
				continue
			places.append(body.global_position)
			var at := body.global_position + Vector3.UP
			on_screen.append(not camera.is_position_behind(at) and get_viewport_rect().has_point(camera.unproject_position(at)))
		chosen = pick(_player.global_position, _player.facing, places, on_screen)
	for i in marks.size():
		marks[i].visible = i < chosen.size()
		if i >= chosen.size():
			continue
		var way := screen_direction(camera.global_basis, places[chosen[i]] - _player.global_position)
		marks[i].position = size * 0.5 + way * size.y * RING - marks[i].size * 0.5
		marks[i].pivot_offset = marks[i].size * 0.5
		marks[i].rotation = way.angle()


static func _about_to_hit(body: Node3D) -> bool:
	if body is Enemy:
		return (body as Enemy).brain.state == EnemyBrain.State.WINDUP
	if body is Boss:
		return (body as Boss).brain.state == BossBrain.State.WINDUP
	return false
