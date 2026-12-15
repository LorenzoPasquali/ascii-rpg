shader_type spatial;
// Grama de fiapos: balança com o vento e se abre perto do jogador.
render_mode unshaded, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;

#include "res://ascii/ascii_lighting.gdshaderinc"
#include "res://ascii/player_shadow.gdshaderinc"

global uniform vec3 player_position;

uniform vec4 grass_color : source_color = vec4(0.184, 0.365, 0.204, 1.0);
uniform float blade_width_m = 0.028;
uniform float wind_strength = 0.16;
uniform float push_radius_m = 1.0;
uniform float brightness = 4.6;

varying flat vec3 tint;
varying float along;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float seed = hash(root.xz);
	float height = length(MODEL_MATRIX[1].xyz) * VERTEX.y;
	along = UV.y;
	float bend = along * along;

	// Cada fiapo tem um caimento próprio, e rajadas largas passam por cima.
	float angle = seed * TAU;
	vec2 lean = vec2(cos(angle), sin(angle)) * 0.12;
	float gust = value_noise(root.xz * 0.35 - vec2(TIME * 0.9, TIME * 0.5));
	float flutter = sin(TIME * 2.6 + seed * TAU) * 0.25;
	lean += normalize(vec2(1.0, 0.55)) * wind_strength * (gust * 1.6 + flutter * gust);

	// Abre caminho: deita para longe do jogador.
	vec2 away = root.xz - player_position.xz;
	float dist = length(away);
	float push = 1.0 - smoothstep(push_radius_m * 0.35, push_radius_m, dist);
	// No pulo, a grama se fecha embaixo dele.
	push *= 1.0 - smoothstep(0.1, 0.8, player_position.y - root.y);
	lean += away / max(dist, 0.001) * push * 0.42;
	height *= 1.0 - 0.55 * push;

	// A tira sempre mostra a largura para a câmera: nunca some de perfil.
	vec3 side = normalize(INV_VIEW_MATRIX[0].xyz);
	float width = (UV.x - 0.5) * blade_width_m * (1.0 - along * 0.7);
	vec3 world = root + side * width + vec3(lean.x * bend, height, lean.y * bend);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;

	// Manchas largas de claro e escuro, como luar passando entre nuvens.
	float patches = mix(0.35, 1.15, value_noise(root.xz * 0.22 + 7.0));
	vec3 base = grass_color.rgb * mix(0.55, 1.35, seed) * patches * brightness;
	vec3 light = ascii_light_at(root + vec3(0.0, 0.3, 0.0), vec3(0.0, 1.0, 0.0), 0.6);
	tint = base * apply_player_shadow(light, root);
}

void fragment() {
	ALBEDO = tint * mix(0.15, 1.0, along);
}
