class_name Fade
extends ColorRect
## Escurece a tela, faz algo escondido e clareia de novo.

const FADE_S := 0.6
const DARK_S := 0.35

var _tween: Tween


func _ready() -> void:
	color = Color(0.01, 0.014, 0.02, 0.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func cross(hidden_action: Callable) -> void:
	if _tween != null and _tween.is_valid():
		return
	_tween = create_tween()
	_tween.tween_property(self, "color:a", 1.0, FADE_S)
	_tween.tween_callback(hidden_action)
	_tween.tween_interval(DARK_S)
	_tween.tween_property(self, "color:a", 0.0, FADE_S)
