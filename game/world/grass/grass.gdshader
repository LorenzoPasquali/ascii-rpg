shader_type spatial;
// Grama de fiapos retos: inclina com o vento e se abre perto do jogador.
render_mode unshaded, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;

#include "res://ascii/ascii_lighting.gdshaderinc"
#include "res://ascii/player_shadow.gdshaderinc"
#include "res://world/grass/grass_wind.gdshaderinc"
#include "res://ascii/peek.gdshaderinc"

uniform vec4 grass_color : source_color = vec4(0.262, 0.29, 0.226, 1.0);
uniform float blade_width_m = 0.026;
uniform float brightness = 3.4;

varying flat vec3 tint;
varying float along;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float seed = hash(root.xz);
	float height = length(MODEL_MATRIX[1].xyz) * VERTEX.y;
	along = UV.y;

	// Riscos retos: cada fiapo pende inteiro para um lado, sem curva.
	float angle = seed * TAU;
	vec3 push = player_push(root, seed);
	vec2 lean = vec2(cos(angle), sin(angle)) * 0.13 + wind_lean(root.xz, seed) + push.xy;
	height *= 1.0 - 0.4 * push.z;
	// Num andar de cima, a grama na frente dele também se abre.
	float there = hides_player(CAMERA_POSITION_WORLD, root, seed) ? 0.0 : 1.0;
	height *= there;

	// A tira sempre mostra a largura para a câmera: nunca some de perfil.
	vec3 side = normalize(INV_VIEW_MATRIX[0].xyz);
	float width = (UV.x - 0.5) * blade_width_m * there;
	vec3 world = root + side * width + vec3(lean.x * along, height, lean.y * along);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;

	// Manchas largas de claro e escuro, como luar passando entre nuvens.
	float patches = mix(0.35, 1.15, value_noise(root.xz * 0.22 + 7.0));
	// Alguns fiapos puxam para o azul frio da noite.
	vec3 hue = mix(grass_color.rgb, grass_color.rgb * vec3(0.85, 0.95, 1.15), step(0.8, hash(root.zx)));
	vec3 base = hue * mix(0.55, 1.35, seed) * patches * brightness;
	vec3 light = ascii_light_at(root + vec3(0.0, 0.3, 0.0), vec3(0.0, 1.0, 0.0), 0.6);
	tint = base * apply_player_shadow(light, root);
}

void fragment() {
	ALBEDO = tint * mix(0.5, 1.0, along);
}
