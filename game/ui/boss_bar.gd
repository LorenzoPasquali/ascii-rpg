class_name BossBar
extends VBoxContainer
## Nome e vida do chefe, embaixo no centro, só durante a luta.

const FADE_S := 0.5

@export var title: Label
@export var bar: TextBar

var _tween: Tween


func _ready() -> void:
	visible = false


func watch(boss: Boss) -> void:
	title.text = boss.data.title
	bar.watch(boss.health)
	visible = true
	_fade(1.0)


## Some aos poucos: dá tempo de ver a barra vazia.
func leave() -> void:
	if visible:
		_fade(0.0, 1.0)


## Some já (troca de área).
func clear() -> void:
	if _tween != null:
		_tween.kill()
	visible = false
	modulate.a = 0.0


func _fade(to: float, wait := 0.0) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(wait)
	_tween.tween_property(self, "modulate:a", to, FADE_S)
	if to <= 0.0:
		_tween.tween_callback(hide)
