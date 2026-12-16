class_name BellKnightAnimator
extends BipedBossAnimator
## O cavaleiro anda como gente grande, e o sino no lugar da cabeça pende das
## correntes: balança com o corpo e bate na badalada.

const SPRING := 46.0
const DAMP := 3.2
const PULL := 0.55

var _swing := Vector2.ZERO
var _swing_speed := Vector2.ZERO
var _lean_before := Vector2.ZERO


func advance_boss(brain: BossBrain, velocity: Vector3, facing: Vector3, delta: float) -> void:
	# O boneco está em escala: o passo é medido no tamanho dele.
	super(brain, velocity / rig.scale.x, facing, delta)
	var lean := Vector2(torso.rotation.x, torso.rotation.z)
	var pushed := (lean - _lean_before) / maxf(delta, 0.0001) * PULL
	_lean_before = lean
	var left := minf(delta, 0.05)
	_swing_speed += (-_swing * SPRING - _swing_speed * DAMP) * left - pushed * left * 12.0
	_swing += _swing_speed * left
	_swing = _swing.limit_length(1.1)
	# O sino fica de pé no mundo, mais o balanço.
	head.rotation = Vector3(-torso.rotation.x + _swing.x, 0.0, -torso.rotation.z + _swing.y)
