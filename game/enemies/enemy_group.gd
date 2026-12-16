class_name EnemyGroup
extends Node3D
## Um bando: divide a vez de atacar e só volta quando mandam (`reset`), no
## descanso ou na morte do jogador.

signal spawned(enemy: Enemy)
## No instante da morte, antes de o corpo sumir.
signal killed(enemy: Enemy)

const ROUND := [Vector3.ZERO, Vector3(1.8, 0, 0.6), Vector3(0.4, 0, -1.8)]


## Um lugar no bando.
class Post:
	var scene: PackedScene
	var at: Vector3
	var route: PackedVector3Array
	## Para onde olha; NAN = qualquer lado.
	var yaw := NAN
	var key := &""


var posts: Array[Post] = []

var _turns := AttackTurns.new()
var _alive: Array[Enemy] = []


func _physics_process(delta: float) -> void:
	_turns.tick(delta)


## Troca o bando. Lista vazia: ninguém.
func set_members(scenes: Array[PackedScene], places: PackedVector3Array) -> void:
	posts.clear()
	for i in scenes.size():
		var post := Post.new()
		post.scene = scenes[i]
		post.at = places[i]
		post.route = PackedVector3Array(ROUND)
		posts.append(post)
	reset()


## Junta ao bando quem guarda este posto. Só aparece no próximo `reset`.
func add_spot(spot: EnemySpot, key: StringName) -> void:
	var post := Post.new()
	post.scene = spot.scene()
	post.at = to_local(spot.global_position)
	post.route = spot.route()
	post.yaw = spot.global_rotation.y
	post.key = key
	posts.append(post)


## Todos de volta, inteiros, nos postos; menos os de `without`.
func reset(without: Array[StringName] = []) -> void:
	for enemy in _alive:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_alive.clear()
	_turns = AttackTurns.new()
	for post in posts:
		if post.key != &"" and post.key in without:
			continue
		var enemy: Enemy = post.scene.instantiate()
		enemy.position = post.at
		enemy.rotation.y = randf() * TAU if is_nan(post.yaw) else post.yaw
		enemy.patrol_points = post.route
		enemy.post = post.key
		enemy.turns = _turns
		enemy.owns_turns = false
		enemy.gone.connect(_on_gone.bind(enemy))
		add_child(enemy)
		enemy.brain.died.connect(killed.emit.bind(enemy))
		_alive.append(enemy)
		spawned.emit(enemy)


func count() -> int:
	return _alive.size()


func _on_gone(enemy: Enemy) -> void:
	_alive.erase(enemy)
