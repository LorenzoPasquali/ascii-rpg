// Marca do personagem no chão, escrita por `GroundShadow`.

// (x, altura do chão, z, raio); raio 0 = sem marca.
global uniform vec4 player_shadow;
global uniform float player_shadow_ring;

vec3 apply_player_shadow(vec3 light, vec3 pos) {
	// Só o chão: nada acima de 15 cm dele recebe a marca.
	if (player_shadow.w <= 0.0 || abs(pos.y - player_shadow.y) > 0.15) {
		return light;
	}
	float dist = length(pos.xz - player_shadow.xz);
	float inside = 1.0 - smoothstep(player_shadow.w * 0.7, player_shadow.w, dist);
	float ring = 1.0 - smoothstep(0.04, 0.12, abs(dist - player_shadow.w - 0.1));
	// Andando, só um escurinho nos pés; no pulo, a marca forte.
	float dark = mix(0.3, 0.8, player_shadow_ring);
	return light * (1.0 - dark * inside) + vec3(1.6, 1.85, 2.1) * ring * player_shadow_ring;
}
