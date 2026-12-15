class_name StrikingDummy
extends TrainingDummy
## O poste que bate de volta: recua o braço e acende, como aviso, e depois
## dá uma volta inteira. Serve para treinar escudo e esquiva.

signal struck_out

const EVERY_S := 2.5
const WARNING_S := 0.6
const SPIN_S := 0.42
const PULL_BACK := 0.55
const PLAYER_LAYER := 0b0010
## Só se mexe com o jogador por perto.
const WAKE_M := 4.0

@export var arm: Node3D
@export var lamp: OmniLight3D
@export var always_on := false

var spinning := false
var warning := false

var _clock := 0.0
var _swing := SwingArea.new()
var _blow := AttackData.new()


func _ready() -> void:
	super()
	_blow.damage = 25.0
	_blow.reach_m = 1.8
	_blow.arc_deg = 360.0
	_blow.freeze_s = 0.08


func _step(delta: float) -> void:
	super(delta)
	if is_down() or (_clock == 0.0 and not _player_near()):
		_rest()
		return
	_clock += delta
	var calm := EVERY_S - WARNING_S
	warning = _clock >= calm and _clock < EVERY_S
	if warning:
		var t := (_clock - calm) / WARNING_S
		arm.rotation.y = -PULL_BACK * smoothstep(0.0, 0.6, t) + sin(_clock * 70.0) * 0.02 * t
		lamp.visible = true
		lamp.light_energy = 2.2 * t
	elif _clock >= EVERY_S:
		_spin((_clock - EVERY_S) / SPIN_S)


func _spin(t: float) -> void:
	if not spinning:
		spinning = true
		_swing.begin()
		struck_out.emit()
	var progress := clampf(t, 0.0, 1.0)
	arm.rotation.y = lerpf(-PULL_BACK, TAU, progress)
	lamp.light_energy = 2.2 * (1.0 - progress)
	# O leque começa às costas do "olhar": aqui, onde o braço descansa.
	var facing := -global_basis.z
	var origin := global_position + Vector3.UP * 1.0
	for box in _swing.sweep(get_world_3d().direct_space_state, origin, facing, _blow,
			arm.rotation.y / TAU, true, PLAYER_LAYER):
		var away := box.global_position - origin
		away.y = 0.0
		var hit := Hit.new(_blow.damage, away.normalized(), false, self)
		hit.freeze_s = _blow.freeze_s
		box.strike(hit)
	if progress >= 1.0:
		_rest()


func _rest() -> void:
	_clock = 0.0
	spinning = false
	warning = false
	arm.rotation.y = 0.0
	lamp.light_energy = 0.0
	lamp.visible = false


func _player_near() -> bool:
	if always_on:
		return true
	var player := get_tree().get_first_node_in_group("player") as Node3D
	return player != null and player.global_position.distance_to(global_position) < WAKE_M
