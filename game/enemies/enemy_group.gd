class_name EnemyGroup
extends Node3D
## Um bando: divide a vez de atacar e só volta quando mandam (`reset`), no
## descanso ou na morte do jogador.

signal spawned(enemy: Enemy)
## No instante da morte, antes de o corpo sumir.
signal killed(enemy: Enemy)

## Tipos e postos, na mesma ordem.
var scenes: Array[PackedScene] = []
var posts: PackedVector3Array = []

var _turns := AttackTurns.new()
var _alive: Array[Enemy] = []


func _physics_process(delta: float) -> void:
	_turns.tick(delta)


## Troca o bando. Lista vazia: ninguém.
func set_members(p_scenes: Array[PackedScene], p_posts: PackedVector3Array) -> void:
	scenes = p_scenes
	posts = p_posts
	reset()


## Todos de volta, inteiros, nos postos.
func reset() -> void:
	for enemy in _alive:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_alive.clear()
	_turns = AttackTurns.new()
	for i in scenes.size():
		var enemy: Enemy = scenes[i].instantiate()
		enemy.position = posts[i]
		enemy.rotation.y = randf() * TAU
		enemy.patrol_points = PackedVector3Array([Vector3.ZERO, Vector3(1.8, 0, 0.6), Vector3(0.4, 0, -1.8)])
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
