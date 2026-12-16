@tool
class_name Chest
extends Node3D
## Baú: dá moeda, equipamento ou os dois, uma vez só. Aberto, fica aberto
## para sempre. A frente é a seta azul (Z).

signal looted(chest: Chest)

const OPEN_DEG := -105.0
const OPEN_S := 0.7

@export var id: StringName:
	set(value):
		id = value
		update_configuration_warnings()
@export_range(0, 100000) var money := 0
## Nome do equipamento, como em `GearCatalog`.
@export var gear: StringName
@export var lid: Node3D
## Uma luz fria que o faz ser visto de longe; apaga quando ele se esvazia.
@export var glow: OmniLight3D
@export var ramp: GlyphRamp
## Sobem dele enquanto está fechado.
@export var letters: GPUParticles3D

var is_open := false

var _progress: Progress


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(Interactor.GROUP)
	var indices := PackedFloat32Array()
	for ch in DroppedMoney.GLYPHS:
		indices.append(float(ramp.index_of(ch)))
	(letters.material_override as ShaderMaterial).set_shader_parameter("glyphs", indices)


func begin(progress: Progress) -> void:
	_progress = progress
	if progress.is_opened(id):
		is_open = true
		lid.rotation_degrees.x = OPEN_DEG
		glow.visible = false
		letters.emitting = false
		letters.visible = false


func prompt() -> String:
	return "abrir"


func can_interact() -> bool:
	return not is_open and _progress != null


## O prêmio é dele antes de a tampa subir: fechar a aba no meio não o perde.
func interact(_player: Player) -> void:
	if not can_interact():
		return
	is_open = true
	letters.emitting = false
	_progress.open(id)
	if gear != &"":
		_progress.gain(gear)
	if money > 0:
		_progress.earn(money)
	var tween := create_tween().set_parallel()
	tween.tween_property(lid, "rotation_degrees:x", OPEN_DEG, OPEN_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(glow, "light_energy", 0.0, OPEN_S * 2.0)
	looted.emit(self)


## O que sai dele, para o aviso na tela.
func prize() -> String:
	var parts := PackedStringArray()
	var found := GearCatalog.find(gear)
	if found != null:
		parts.append(found.title)
	if money > 0:
		parts.append("%s %d" % [MoneyLabel.SYMBOL, money])
	return " + ".join(parts)


func _get_configuration_warnings() -> PackedStringArray:
	return ["Dê um nome a este baú no campo Id."] if id == &"" else []
