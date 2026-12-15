// Vento e desvio do jogador, iguais para a grama e para as flores.

global uniform vec3 player_position;

uniform float wind_strength = 0.16;
uniform float push_radius_m = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Rajadas largas passam por cima; cada planta treme no seu tempo.
vec2 wind_lean(vec2 root, float seed) {
	float gust = value_noise(root * 0.35 - vec2(TIME * 0.9, TIME * 0.5));
	float flutter = sin(TIME * 2.6 + seed * TAU) * 0.25;
	return normalize(vec2(1.0, 0.55)) * wind_strength * (gust * 1.6 + flutter * gust);
}

// Abre caminho: xy = para onde deita, z = quanto (0 a 1).
vec3 player_push(vec3 root) {
	vec2 away = root.xz - player_position.xz;
	float dist = length(away);
	float push = 1.0 - smoothstep(push_radius_m * 0.35, push_radius_m, dist);
	// No pulo, a grama se fecha embaixo dele.
	push *= 1.0 - smoothstep(0.1, 0.8, player_position.y - root.y);
	return vec3(away / max(dist, 0.001) * push * 0.42, push);
}
