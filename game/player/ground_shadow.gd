class_name GroundShadow
extends RayCast3D
## Marca no chão embaixo do personagem. Vista de cima, é ela que mostra a
## altura do pulo e onde ele vai cair. Quem desenha são os shaders do chão.

const REACH_M := 20.0
const WORLD_LAYER := 0b0001


static func radius_for(height: float) -> float:
	return lerpf(0.5, 0.3, clampf(height / 2.0, 0.0, 1.0))


## Anel claro: só no ar, para a marca aparecer também no escuro.
static func ring_for(height: float) -> float:
	return smoothstep(0.05, 0.35, height)


func _ready() -> void:
	# Começa um pouco acima dos pés, para não nascer dentro do chão.
	target_position = Vector3.DOWN * (REACH_M + position.y)
	collision_mask = WORLD_LAYER
	hit_from_inside = false


func _process(_delta: float) -> void:
	var at := mark()
	RenderingServer.global_shader_parameter_set("player_shadow", at)
	RenderingServer.global_shader_parameter_set("player_shadow_ring", ring_for(_height_over(at.y)) if at.w > 0.0 else 0.0)


## (x, altura do chão, z, raio); raio 0 = nada embaixo.
func mark() -> Vector4:
	if not is_colliding():
		return Vector4.ZERO
	var at := get_global_transform_interpolated().origin
	var ground := get_collision_point().y
	return Vector4(at.x, ground, at.z, radius_for(_height_over(ground)))


func _height_over(ground_y: float) -> float:
	return maxf(get_global_transform_interpolated().origin.y - position.y - ground_y, 0.0)
