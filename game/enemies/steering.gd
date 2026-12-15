class_name Steering
extends RefCounted
## Para onde andar: o rumo pedido, desviado do que está à frente e dos
## colegas próximos. A esquerda de quem olha para +Z é +X.

const DODGE_FRONT := deg_to_rad(70.0)
const DODGE_SIDE := deg_to_rad(30.0)
const DODGE_CORNER := deg_to_rad(110.0)
const ROOM_M := 1.5
const PUSH := 1.3


## `neighbours` são vetores até os colegas próximos.
static func direction(wanted: Vector3, blocked_left: bool, blocked_center: bool, blocked_right: bool,
		neighbours: PackedVector3Array) -> Vector3:
	var way := wanted
	if blocked_center:
		if blocked_left and blocked_right:
			way = wanted.rotated(Vector3.UP, DODGE_CORNER)
		else:
			way = wanted.rotated(Vector3.UP, -DODGE_FRONT if blocked_left else DODGE_FRONT)
	elif blocked_left != blocked_right:
		way = wanted.rotated(Vector3.UP, -DODGE_SIDE if blocked_left else DODGE_SIDE)
	for to in neighbours:
		var distance := to.length()
		if distance > 0.01 and distance < ROOM_M:
			way -= to / distance * (1.0 - distance / ROOM_M) * PUSH
	return way.normalized() if way.length() > 0.05 else Vector3.ZERO
