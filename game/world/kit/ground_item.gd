@tool
class_name GroundItem
extends Node3D
## Coisa largada no chão: um equipamento ou utilizáveis. Mostra o nome quando
## ele chega perto; E pega. Com `id`, fica pego para sempre; sem `id` (o que
## inimigo deixa cair), some no próximo descanso.

signal picked(found: GroundItem)

const NAME_M := 3.0

## Um nome que nenhum outro tenha. Vazio só no que cai de inimigo.
@export var id: StringName
## Como em `GearCatalog`.
@export var gear: StringName
## Como em `ItemCatalog`.
@export var item: StringName
@export_range(1, 99) var count := 1
@export var glyph_label: Label3D
@export var name_label: Label3D

var _progress: Progress
var _belt: Belt
var _taken := false
var _time := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(Interactor.GROUP)
	name_label.visible = false
	name_label.text = title()
	var found: Variant = _found()
	glyph_label.text = found.glyph if found != null else "?"
	_time = fposmod(global_position.x * 3.1 + global_position.z * 1.7, TAU)


func begin(progress: Progress, belt: Belt) -> void:
	_progress = progress
	_belt = belt
	if id != &"" and progress.is_opened(id):
		_taken = true
		queue_free()


func title() -> String:
	var found: Variant = _found()
	if found == null:
		return "?"
	return found.title if count <= 1 else "%s ×%d" % [found.title, count]


func prompt() -> String:
	return "pegar"


func can_interact() -> bool:
	return not _taken and _progress != null


## É dele antes de qualquer efeito: fechar a aba logo depois não perde nada.
func interact(_player: Player) -> void:
	if not can_interact():
		return
	_taken = true
	if gear != &"":
		_progress.gain(gear)
	if item != &"":
		if _belt != null:
			_belt.add(item, count)
		else:
			ItemCatalog.add(_progress, item, count)
	if id != &"":
		_progress.open(id)
	picked.emit(self)
	queue_free()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	glyph_label.position.y = 0.35 + 0.05 * sin(_time * 2.0)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	name_label.visible = player != null and player.global_position.distance_to(global_position) <= NAME_M


func _found() -> Variant:
	if gear != &"":
		return GearCatalog.find(gear)
	return ItemCatalog.find(item)


func _get_configuration_warnings() -> PackedStringArray:
	return ["Diga o que é, em Gear ou em Item."] if gear == &"" and item == &"" else []
