class_name Aim
extends RefCounted
## Traduz teclado e mouse para direções no mundo.

## Com o cursor mais perto que isto, o personagem mantém a direção.
const DEAD_ZONE_M := 0.35


## `keys` é (direita, baixo), como a tela. W sempre sobe na tela.
static func world_move(keys: Vector2, camera_yaw: float) -> Vector3:
	return Vector3(keys.x, 0.0, keys.y).rotated(Vector3.UP, camera_yaw)


## Direção de `center` até onde o raio do cursor cruza a altura dele.
static func facing(ray_from: Vector3, ray_dir: Vector3, center: Vector3, previous: Vector3) -> Vector3:
	var hit: Variant = Plane(Vector3.UP, center.y).intersects_ray(ray_from, ray_dir)
	if hit == null:
		return previous
	var flat: Vector3 = hit - center
	flat.y = 0.0
	return previous if flat.length() < DEAD_ZONE_M else flat.normalized()
