class_name Singer
extends Boss
## O cantor sem boca: usa as mesmas magias que a voz devolve. Na segunda
## parte, o lamento sai em três.

const FAN_DEG := 32.0
## Altura do peito, de onde a voz sai.
const THROAT_M := 2.0

var _sung: Array[Node3D] = []


func sleep() -> void:
	_quiet()
	super()


## As magias que ainda estão no mundo acabam com ele.
func _quiet() -> void:
	for node in _sung:
		if is_instance_valid(node):
			node.queue_free()
	_sung.clear()


func _on_swung() -> void:
	super()
	if not _has_prey():
		return
	match brain.move.kind:
		BossMove.Kind.LAMENT:
			var fan := [0.0] if brain.phase < 2 else [0.0, -FAN_DEG, FAN_DEG]
			for side: float in fan:
				_sung.append(Lament.open(self, facing.rotated(Vector3.UP, deg_to_rad(side)), _player,
						brain.attack.damage, brain.attack.reach_m, true, data.radius_m + 0.5))
		BossMove.Kind.HUSH:
			_sung.append(HushZone.open(self, Vector3(_player.global_position.x, global_position.y, _player.global_position.z), true))
		BossMove.Kind.SWING:
			if brain.move.id == &"shout":
				VoiceBurst.open(self, facing, brain.attack.reach_m, brain.attack.arc_deg, THROAT_M)
				shook.emit(0.35)


func _on_died() -> void:
	_quiet()
	super()
