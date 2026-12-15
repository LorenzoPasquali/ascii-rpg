class_name RippleSources
extends RefCounted
## Guarda os últimos passos dentro da água, de onde saem os anéis.

const MAX_RIPPLES := 8
## Vaga nunca usada: um anel tão antigo que já sumiu.
const EMPTY := Vector3(0, 0, -1000)

var _ripples: Array[Vector3] = []


func _init() -> void:
	_ripples.resize(MAX_RIPPLES)
	_ripples.fill(EMPTY)


## Quando não há vaga, substitui o anel mais antigo.
func add(position_xz: Vector2, start_time: float) -> void:
	var oldest := 0
	for i in _ripples.size():
		if _ripples[i].z < _ripples[oldest].z:
			oldest = i
	_ripples[oldest] = Vector3(position_xz.x, position_xz.y, start_time)


## Sempre MAX_RIPPLES itens (x, z, início), no formato do shader.
func to_uniform() -> PackedVector3Array:
	return PackedVector3Array(_ripples)
