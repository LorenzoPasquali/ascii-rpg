class_name EnemySenses
extends RefCounted
## O que um inimigo percebe: vê num cone à frente e ouve em volta. Parede
## tapa os dois.

const WORLD_MASK := 0b0001


static func notices(eye: Vector3, facing: Vector3, target: Vector3, noise_m: float, data: EnemyData) -> bool:
	var to := target - eye
	to.y = 0.0
	var distance := to.length()
	if distance <= noise_m or distance < 0.01:
		return true
	return distance <= data.sight_m and facing.angle_to(to) <= deg_to_rad(data.sight_deg) * 0.5


func sees(space: PhysicsDirectSpaceState3D, eye: Vector3, facing: Vector3, target: Vector3,
		noise_m: float, data: EnemyData) -> bool:
	return notices(eye, facing, target, noise_m, data) \
			and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, target, WORLD_MASK)).is_empty()
