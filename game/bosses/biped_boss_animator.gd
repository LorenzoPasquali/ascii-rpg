class_name BipedBossAnimator
extends EnemyAnimator
## Chefe de duas pernas: anda e bate como um inimigo comum, com poses dele.

const STATES := {
	BossBrain.State.SLEEP: EnemyBrain.State.PATROL,
	BossBrain.State.WALK: EnemyBrain.State.CHASE,
	BossBrain.State.WINDUP: EnemyBrain.State.WINDUP,
	BossBrain.State.ACTIVE: EnemyBrain.State.ACTIVE,
	BossBrain.State.RECOVER: EnemyBrain.State.RECOVER,
	BossBrain.State.ROAR: EnemyBrain.State.ALERT,
	BossBrain.State.DEAD: EnemyBrain.State.DEAD,
	BossBrain.State.STAGGER: EnemyBrain.State.PARRIED,
}


func advance_boss(brain: BossBrain, velocity: Vector3, facing: Vector3, delta: float) -> void:
	# Pesado demais para o golpe o empurrar: morto, cai para a frente.
	# Aparado, a guarda abre para trás.
	var shove := -facing if brain.state == BossBrain.State.STAGGER else facing
	# Boneco em escala: o passo é medido no tamanho dele.
	show_state(STATES[brain.state], brain.progress, brain.attack, shove, velocity / rig.scale.x, facing, delta)
