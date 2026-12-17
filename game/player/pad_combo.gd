class_name PadCombo
extends RefCounted
## Dois botões do controle apertados juntos: vale se o segundo vier logo
## depois do primeiro.

const WITHIN_S := 0.12

var _held_s := 0.0
var _both := false


func pressed(left: bool, right: bool, delta: float) -> bool:
	_held_s = _held_s + delta if left or right else 0.0
	var now := left and right and not _both and _held_s <= WITHIN_S + delta
	_both = left and right
	return now
