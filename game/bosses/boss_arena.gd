@tool
class_name BossArena
extends Node3D
## Lugar de uma luta de chefe. O chefe nasce aqui, dormindo, virado para a
## seta azul (Z). Quem entra na caixa começa a luta e a porta se fecha;
## vencer abre a porta, mostra o pedaço e vale para sempre.

signal spawned(boss: Boss)
signal started(boss: Boss)
## A luta parou sem vencedor: o jogador morreu ou saiu.
signal ended
## No instante em que o chefe cai.
signal won(boss: Boss)

const TALL_M := 4.0

## Nome do demônio: `boss_0`, `boss_1`…
@export var demon: StringName
@export var boss_scene: PackedScene
## O pedaço que aparece quando ele cai.
@export var piece: DemonPiece
## A grade que se fecha atrás do jogador (do tipo "Da arena").
@export var door: Gate
## Chão onde a luta começa, centrado nesta peça. Deixe folga até a porta.
@export var size_m := Vector2(16, 16):
	set(value):
		size_m = value
		if Engine.is_editor_hint() and is_inside_tree():
			_draw_editor()

var boss: Boss
var fighting := false

var _progress: Progress


static func won_id(demon_id: StringName) -> StringName:
	return StringName("slain_%s" % demon_id)


func _ready() -> void:
	set_physics_process(false)
	if Engine.is_editor_hint():
		_draw_editor()


## Arquivo antigo, de quando o pedaço não tinha dono, também conta como vitória.
func begin(progress: Progress) -> void:
	_progress = progress
	if is_won():
		return
	piece.wait_for_boss()
	_spawn()


func is_won() -> bool:
	return _progress != null and (_progress.is_opened(won_id(demon)) or _progress.has_had_piece(demon))


## O jogador morreu: tudo volta ao começo da luta, se ela não foi vencida.
func reset() -> void:
	if fighting:
		fighting = false
		ended.emit()
	if is_won() or boss == null:
		return
	boss.sleep()
	door.let_through()
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.health.is_dead() or not holds(player.global_position):
		return
	set_physics_process(false)
	fighting = true
	door.shut()
	boss.begin(player)
	started.emit(boss)


func holds(at: Vector3) -> bool:
	var local := to_local(at)
	return absf(local.x) <= size_m.x * 0.5 and absf(local.z) <= size_m.y * 0.5 and absf(local.y) <= TALL_M


func _spawn() -> void:
	boss = boss_scene.instantiate()
	add_child(boss)
	boss.slain.connect(_on_slain)
	boss.gone.connect(_on_gone)
	set_physics_process(true)
	spawned.emit(boss)


func _on_slain(_boss: Boss) -> void:
	fighting = false
	_progress.open(won_id(demon))
	door.let_through()
	won.emit(boss)


func _on_gone() -> void:
	boss = null
	piece.appear()


## Só no editor: o contorno da caixa onde a luta começa.
func _draw_editor() -> void:
	var old := get_node_or_null(^"Outline")
	if old != null:
		remove_child(old)
		old.queue_free()
	var box := MeshInstance3D.new()
	box.name = "Outline"
	box.mesh = BoxMesh.new()
	box.mesh.size = Vector3(size_m.x, 0.1, size_m.y)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.8, 0.2, 0.2, 0.35)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box.material_override = paint
	add_child(box)
