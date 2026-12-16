class_name MudDemonAnimator
extends Node
## Move o demônio da lama: o monte respira e afunda, os braços sobem e
## varrem, e os olhos seguem o jogador e piscam. Metade dos olhos só abre na
## segunda parte da luta.

## Covas dos olhos no monte: posição e raio (o modelo usa as mesmas).
const EYES: Array[Vector4] = [
	Vector4(0.0, 1.55, 1.25, 0.32), Vector4(-0.7, 1.3, 1.45, 0.22), Vector4(0.75, 1.35, 1.4, 0.24),
	Vector4(-1.3, 0.9, 1.35, 0.18), Vector4(1.4, 1.0, 1.2, 0.2), Vector4(-0.35, 0.95, 1.85, 0.14),
	Vector4(0.4, 0.95, 1.85, 0.15), Vector4(-1.75, 0.55, 1.05, 0.13), Vector4(1.8, 0.6, 0.95, 0.14),
	Vector4(0.0, 2.0, 0.6, 0.2), Vector4(-0.9, 1.85, 0.5, 0.16), Vector4(1.0, 1.9, 0.4, 0.17),
	Vector4(-1.6, 1.3, 0.5, 0.12), Vector4(1.7, 1.45, 0.2, 0.13), Vector4(-0.3, 2.2, -0.2, 0.12),
	Vector4(0.6, 2.15, -0.3, 0.11), Vector4(-2.0, 0.8, -0.2, 0.1), Vector4(2.1, 0.9, -0.3, 0.1),
	Vector4(0.2, 0.25, 2.2, 0.1), Vector4(-1.1, 0.3, 1.9, 0.09),
]
const EYE_MESH := preload("res://world/swamp/meshes/mud_eye.res")
const SINK_M := 2.6
const GLOW_ENERGY := 2.6
const DISSOLVE_FROM := 0.7

@export var body: Node3D
@export var arms: Array[Node3D] = []
@export var glow: OmniLight3D
@export var letters: DissolveLetters
@export var material: Material

var _time := 0.0
var _eyes: Array[MeshInstance3D] = []
var _blink: Array[float] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_time = _rng.randf() * 10.0
	for e in EYES:
		var eye := MeshInstance3D.new()
		eye.mesh = EYE_MESH
		eye.material_override = material
		# Salta para fora da cova, olhando de lá.
		var out := (Vector3(e.x, e.y, e.z) - Vector3(0, 0.4, 0)).normalized()
		eye.position = Vector3(e.x, e.y, e.z) + out * e.w * 0.45
		eye.scale = Vector3.ONE * e.w
		body.add_child(eye)
		_eyes.append(eye)
		_blink.append(_rng.randf_range(1.0, 6.0))


func advance_boss(brain: BossBrain, _velocity: Vector3, facing: Vector3, delta: float) -> void:
	_time += delta
	var state := brain.state
	var kind := brain.move.kind if brain.move != null else BossMove.Kind.SWING
	var attacking := state in [BossBrain.State.WINDUP, BossBrain.State.ACTIVE, BossBrain.State.RECOVER]
	var p := brain.progress
	# O monte: respira; afunda no mergulho; incha antes da névoa.
	var down := 0.0
	var swell := 0.0
	if attacking and kind == BossMove.Kind.DIVE:
		match state:
			BossBrain.State.WINDUP: down = smoothstep(0.3, 1.0, p)
			BossBrain.State.ACTIVE: down = 1.0
			BossBrain.State.RECOVER: down = 1.0 - smoothstep(0.0, 0.6, p)
	if attacking and kind == BossMove.Kind.MIST:
		match state:
			BossBrain.State.WINDUP: swell = smoothstep(0.0, 1.0, p)
			BossBrain.State.ACTIVE: swell = 1.0 - p
	var dead := p if state == BossBrain.State.DEAD else 0.0
	if state == BossBrain.State.ROAR:
		swell = sin(PI * p) * 0.6
	body.position.y = 0.06 * sin(_time * 1.1) - SINK_M * (down + 0.9 * smoothstep(0.1, 1.0, dead))
	body.scale = Vector3(1.0 + 0.1 * swell, 1.0 + 0.16 * swell + 0.015 * sin(_time * 1.1), 1.0 + 0.1 * swell)
	_pose_arms(state, kind, p, attacking, dead)
	_look(brain, facing, delta, dead)
	var shine := 0.0
	if state == BossBrain.State.WINDUP and kind in [BossMove.Kind.SWING, BossMove.Kind.MIST]:
		shine = p * p
	glow.light_energy = GLOW_ENERGY * shine
	glow.visible = shine > 0.01
	if dead >= DISSOLVE_FROM:
		letters.rise(Vector3(0, 1.0, 0))


## Em repouso, deitados na lama dos dois lados; na varrida, sobem e vêm
## para a frente; no golpe do chão, mergulham.
func _pose_arms(state: BossBrain.State, kind: BossMove.Kind, p: float, attacking: bool, dead: float) -> void:
	for i in arms.size():
		var side := 1.0 if i == 0 else -1.0
		var rest := Vector3(deg_to_rad(78.0 + 4.0 * sin(_time * 0.9 + i)), side * deg_to_rad(18.0), side * deg_to_rad(-40.0))
		var pose := rest
		if attacking and kind == BossMove.Kind.SWING:
			var up := Vector3(deg_to_rad(-10.0), side * deg_to_rad(40.0), side * deg_to_rad(-70.0))
			var through := Vector3(deg_to_rad(92.0), side * deg_to_rad(-25.0), side * deg_to_rad(-15.0))
			match state:
				BossBrain.State.WINDUP: pose = rest.lerp(up, smoothstep(0.0, 0.7, p))
				BossBrain.State.ACTIVE: pose = up.lerp(through, smoothstep(0.0, 1.0, p))
				BossBrain.State.RECOVER: pose = through.lerp(rest, smoothstep(0.4, 1.0, p))
		elif attacking and kind == BossMove.Kind.GROUND:
			var dug := Vector3(deg_to_rad(150.0), side * deg_to_rad(10.0), side * deg_to_rad(-20.0))
			match state:
				BossBrain.State.WINDUP: pose = rest.lerp(dug, smoothstep(0.0, 0.5, p))
				BossBrain.State.ACTIVE: pose = dug
				BossBrain.State.RECOVER: pose = dug.lerp(rest, smoothstep(0.3, 1.0, p))
		pose = pose.lerp(Vector3(deg_to_rad(95.0), side * deg_to_rad(30.0), side * deg_to_rad(-60.0)), smoothstep(0.0, 0.3, dead))
		arms[i].rotation = pose


func _look(brain: BossBrain, facing: Vector3, delta: float, dead: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var target := player.global_position + Vector3.UP * 1.2 if player != null else body.global_position + facing * 5.0
	for i in _eyes.size():
		var eye := _eyes[i]
		var e := EYES[i]
		_blink[i] -= delta
		if _blink[i] < -0.14:
			_blink[i] = _rng.randf_range(1.5, 6.0)
		# Metade dos olhos dorme até a segunda parte; morto, todos fecham.
		var awake := i % 2 == 0 or brain.phase > 1
		var open := 0.0 if _blink[i] < 0.0 or not awake or dead > 0.05 else 1.0
		var at := eye.global_position
		var way := target - at
		if way.length() > 0.1:
			var look := Basis.looking_at(-way.normalized(), Vector3.UP)
			eye.global_basis = look.scaled(Vector3(e.w * body.scale.x, e.w * lerpf(0.12, 1.0, open), e.w))
