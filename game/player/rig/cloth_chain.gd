class_name ClothChain
extends Skeleton3D
## Pano solto: uma fila de ossos pendurada, cada um atrasado em relação ao
## de cima, como um chicote. A malha é o primeiro filho e já vem com o peso
## de cada osso (`SdfMesher.hang`).

const TOP_SHARE := 0.6
const TIP_SHARE := 1.3
const STIFFNESS := 130.0
## Abaixo de 1 o pano passa do ponto e volta.
const DAMPING := 0.6
const MAX_BEND := 2.2

@export var bones := 4
@export var length_m := 1.0

var _angles: Array[Vector2] = []
var _speeds: Array[Vector2] = []
var _time := 0.0


func _ready() -> void:
	var skin := Skin.new()
	var gap := length_m / bones
	for i in bones:
		add_bone("pano%d" % i)
		if i > 0:
			set_bone_parent(i, i - 1)
		set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3.DOWN * gap if i > 0 else Vector3.ZERO))
		skin.add_bind(i, Transform3D(Basis.IDENTITY, Vector3.UP * gap * i))
		_angles.append(Vector2.ZERO)
		_speeds.append(Vector2.ZERO)
	reset_bone_poses()
	var mesh: MeshInstance3D = get_child(0)
	mesh.skin = skin
	mesh.skeleton = ^".."


func angle_at(bone: int) -> Vector2:
	return _angles[bone]


## `wind`: x = quanto abre para trás, y = para o lado. `flutter`: 0 a 1.
func blow(wind: Vector2, flutter: float, delta: float) -> void:
	_time += delta
	var above := Vector2.ZERO
	for i in bones:
		var along := float(i) / maxf(bones - 1, 1)
		var stiffness := STIFFNESS / (1.0 + i * 1.2)
		var wave := Vector2(sin(_time * 11.0 - i * 1.3), cos(_time * 8.0 - i * 1.1) * 0.6) * flutter * 0.13 * (along + 0.25)
		var pull := wind * lerpf(TOP_SHARE, TIP_SHARE, along) + wave - _angles[i]
		_speeds[i] += (pull * stiffness - _speeds[i] * 2.0 * sqrt(stiffness) * DAMPING) * delta
		_angles[i] += _speeds[i] * delta
		_angles[i].x = clampf(_angles[i].x, -0.05, MAX_BEND)
		_angles[i].y = clampf(_angles[i].y, -1.0, 1.0)
		var turn := _angles[i] - above
		set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(turn.x, 0.0, turn.y)))
		above = _angles[i]


## Pano deitado por cima de outro com os mesmos ossos: acompanha o de baixo e
## só se descola para fora, nunca para dentro dele.
func drape(under: ClothChain, lift: float, flutter: float, delta: float) -> void:
	_time += delta
	var above := Vector2.ZERO
	for i in bones:
		var along := float(i) / maxf(bones - 1, 1)
		var wave := 0.5 + 0.5 * sin(_time * 9.0 - i * 1.5)
		var loose := (lift + wave * flutter * 0.22) * along
		_angles[i] = under.angle_at(i) + Vector2(maxf(loose, 0.0), 0.0)
		var turn := _angles[i] - above
		set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(turn.x, 0.0, turn.y)))
		above = _angles[i]
