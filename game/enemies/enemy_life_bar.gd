class_name EnemyLifeBar
extends Label3D
## Barrinha sobre a cabeça: aparece com o primeiro dano e some sozinha.

const WIDTH := 10
const SHOW_S := 4.0
const LOST_S := 0.5

var _wait := 0.0
var _lost_wait := 0.0
var _before := 1.0
var _ratio := 1.0


func _ready() -> void:
	visible = false


func watch(health: Health) -> void:
	health.changed.connect(_on_changed)


func _process(delta: float) -> void:
	if not visible:
		return
	_wait -= delta
	_lost_wait -= delta
	if _lost_wait <= 0.0 and _before > _ratio:
		_before = _ratio
		_write()
	if _wait <= 0.0:
		visible = false


func _on_changed(current: float, maximum: float) -> void:
	var ratio := current / maximum
	if ratio >= _ratio:
		# Curou (voltou ao posto): não há o que mostrar.
		_before = ratio
		visible = false
	else:
		_before = maxf(_before, _ratio)
		_wait = SHOW_S if current > 0.0 else LOST_S
		_lost_wait = LOST_S
		visible = true
	_ratio = ratio
	_write()


func _write() -> void:
	text = TextBar.format_bar(_ratio, WIDTH, _before)
