class_name TextBar
extends Label
## Barra feita de caracteres. Serve para vida e stamina.

## Tamanho da barra no começo do jogo; ela cresce com o atributo.
const WIDTH := 20
const START_VALUE := 100.0
const VALUE_PER_EXTRA_BLOCK := 10.0
const FULL := "▓"
const LOST := "▒"
const EMPTY := "░"

## Segundos em que o pedaço recém-perdido ainda aparece, apagado.
@export var lost_s := 0.0

## Blocos da barra, seja qual for o máximo. Zero: cresce com ele.
@export var fixed_width := 0

var _source: RefCounted
var _width := WIDTH
var _ratio := 1.0
var _shown := 1.0
var _wait := 0.0


## Com qualquer resto sobra um bloco aceso: ainda dá para agir. `before` é
## quanto havia antes da perda.
static func format_bar(ratio: float, width: int, before := 0.0) -> String:
	var filled := ceili(clampf(ratio, 0.0, 1.0) * width - 0.0001)
	var lost := maxi(ceili(clampf(before, 0.0, 1.0) * width - 0.0001) - filled, 0)
	return FULL.repeat(filled) + LOST.repeat(lost) + EMPTY.repeat(width - filled - lost)


## `source` tem `current`, `maximum` e o sinal `changed`.
func watch(source: RefCounted) -> void:
	if _source != null:
		_source.changed.disconnect(show_value)
	_source = source
	source.changed.connect(show_value)
	_ratio = source.current / source.maximum
	_shown = _ratio
	show_value(source.current, source.maximum)


func show_value(current: float, maximum: float) -> void:
	_width = fixed_width if fixed_width > 0 else WIDTH + maxi(ceili((maximum - START_VALUE) / VALUE_PER_EXTRA_BLOCK), 0)
	var ratio := current / maximum
	if ratio < _ratio and lost_s > 0.0:
		_wait = lost_s
	elif ratio > _shown or lost_s <= 0.0:
		_shown = ratio
	_ratio = ratio
	text = format_bar(_ratio, _width, _shown)


func _process(delta: float) -> void:
	if _shown <= _ratio:
		return
	_wait -= delta
	if _wait <= 0.0:
		_shown = move_toward(_shown, _ratio, delta * 1.2)
		text = format_bar(_ratio, _width, _shown)
