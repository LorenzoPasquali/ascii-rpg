class_name BellKnight
extends Boss
## O cavaleiro sem cabeça. A badalada é uma onda que se abre em volta dele:
## quem está no chão dentro do círculo apanha uma vez; pular passa por cima.

## Na segunda parte, outra onda vem logo atrás.
const SECOND_WAVE_S := 0.6
const WAVE_MPS := 17.0
const OVER_M := 0.45

@export var rings: Array[GPUParticles3D] = []

## Quantas ondas já saíram nesta luta.
var tolls := 0

var _waves: Array[float] = []
var _second_s := -1.0
var _wave: AttackData


func sleep() -> void:
	_waves.clear()
	_second_s = -1.0
	tolls = 0
	super()


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_inside_tree() or brain.state == BossBrain.State.DEAD:
		return
	if _second_s >= 0.0:
		_second_s -= delta
		if _second_s < 0.0:
			_toll()
	for i in range(_waves.size() - 1, -1, -1):
		var before := _waves[i]
		_waves[i] += WAVE_MPS * delta
		_spread(before, minf(_waves[i], _wave.reach_m))
		if _waves[i] >= _wave.reach_m:
			_waves.remove_at(i)


func _on_swung() -> void:
	super()
	if brain.move.kind != BossMove.Kind.WAVE:
		return
	_wave = brain.attack
	_toll()
	if brain.phase > 1:
		_second_s = SECOND_WAVE_S


func _toll() -> void:
	tolls += 1
	_waves.append(0.0)
	var ring := rings[tolls % rings.size()]
	ring.restart()
	shook.emit(0.55)


## A onda passou de `from` a `to` metros neste quadro.
func _spread(from: float, to: float) -> void:
	if not _has_prey():
		return
	var away := _to_player()
	if away.length() < from or away.length() >= to or _player.global_position.y - global_position.y > OVER_M:
		return
	var hit := Hit.new(_wave.damage, away.normalized() if away.length() > 0.05 else facing, true, self)
	hit.launch_m = _wave.launch_m
	hit.freeze_s = _wave.freeze_s
	hit.parryable = false
	_player.hurtbox.strike(hit)
