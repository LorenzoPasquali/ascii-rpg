class_name MoneyLetters
extends MultiMeshInstance3D
## Letras que saltam de um lugar e voam até outro: de quem morreu para o
## jogador, e do jogador para o fogo. É só enfeite: a conta já foi feita.

const GLYPHS := "&8*."
const MAX_LETTERS := 48
const MONEY_PER_LETTER := 3.5
const HOVER_S := 0.45
const FLIGHT_S := 0.5
const CHEST := Vector3(0, 1.0, 0)

@export var ramp: GlyphRamp
## Para quem voam, se ninguém disser outra coisa.
@export var target: Node3D

## Cada letra: de onde sai, para onde salta, quanto já viveu.
var _from: PackedVector3Array = []
var _hover: PackedVector3Array = []
var _age: PackedFloat32Array = []
var _to: Array[Node3D] = []


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var indices := PackedFloat32Array()
	for ch in GLYPHS:
		indices.append(float(ramp.index_of(ch)))
	(material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)
	multimesh = multimesh.duplicate()
	multimesh.instance_count = MAX_LETTERS
	multimesh.visible_instance_count = 0


func burst(at: Vector3, amount: int, to: Node3D = target) -> void:
	for i in mini(ceili(amount / MONEY_PER_LETTER), MAX_LETTERS - _age.size()):
		var out := Vector3(randfn(0.0, 0.35), randf_range(0.1, 0.8), randfn(0.0, 0.35))
		_from.append(at)
		_to.append(to)
		_hover.append(at + out)
		# Saem em fila, e não todas de uma vez.
		_age.append(-i * 0.018)


func flying() -> int:
	return _age.size()


func _process(delta: float) -> void:
	if _age.is_empty():
		return
	for i in range(_age.size() - 1, -1, -1):
		_age[i] += delta
		# O destino pode ter sumido junto com a área.
		if _age[i] >= HOVER_S + FLIGHT_S or not is_instance_valid(_to[i]):
			_from.remove_at(i)
			_hover.remove_at(i)
			_age.remove_at(i)
			_to.remove_at(i)
	multimesh.visible_instance_count = _age.size()
	for i in _age.size():
		# No jogador, o peito; no fogo, a própria chama.
		var goal := _to[i].get_global_transform_interpolated().origin + (CHEST if _to[i] == target else Vector3.ZERO)
		var up := clampf(_age[i] / HOVER_S, 0.0, 1.0)
		var fly := clampf((_age[i] - HOVER_S) / FLIGHT_S, 0.0, 1.0)
		var at := _from[i].lerp(_hover[i], 1.0 - pow(1.0 - up, 3.0)).lerp(goal, fly * fly)
		var size := smoothstep(0.0, 0.15, up) * (1.0 - 0.5 * fly)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), at))
		# O shader lê a idade no segundo número, como nas partículas.
		multimesh.set_instance_custom_data(i, Color(0.0, fly * 0.7, 0.0, 0.0))
