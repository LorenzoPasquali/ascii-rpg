class_name Altar
extends Node3D
## Altar de um demônio. Apagado até receber o pedaço dele; aceso para sempre
## depois. Os apagados mostram quantos faltam.

signal offered(altar: Altar)

## Nome do demônio: `boss_0`, `boss_1`…
@export var demon: StringName
@export var fire: Fire
## O pedaço deixado em cima, visível só depois da entrega.
@export var gift: Node3D

var lit := false

var _progress: Progress


func _ready() -> void:
	add_to_group(Interactor.GROUP)
	_show()


func begin(progress: Progress) -> void:
	_progress = progress
	lit = demon in progress.altars
	_show()


func prompt() -> String:
	return "entregar"


func can_interact() -> bool:
	return not lit and _progress != null and demon in _progress.pieces


func interact(_player: Player) -> void:
	if not can_interact() or not _progress.offer(demon):
		return
	lit = true
	_show()
	fire.flare()
	offered.emit(self)


func _show() -> void:
	fire.visible = lit
	gift.visible = lit
