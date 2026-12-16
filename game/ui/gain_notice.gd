class_name GainNotice
extends Label
## Diz, por um instante, o que ele acabou de ganhar.

const SHOWN_S := 3.0
const FADE_S := 0.5

var _tween: Tween


func _ready() -> void:
	visible = false


func show_gain(what: String) -> void:
	if _tween != null:
		_tween.kill()
	text = "+ " + what
	modulate.a = 0.0
	visible = true
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	_tween.tween_interval(SHOWN_S)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_S)
	_tween.tween_callback(hide)
