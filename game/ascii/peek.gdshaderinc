// O buraco que deixa ver o jogador atrás das coisas. Quem inclui declara antes
// `global uniform vec3 player_position`.

// Some o que fica entre a câmera e o jogador, num buraco deste raio.
uniform float peek_m = 1.5;

float peek_dice(vec2 cell_id) {
	return fract(sin(dot(cell_id, vec2(39.35, 11.13))) * 43758.5453);
}

// `dice` (0 a 1) desfia a beira do buraco: ali só parte das letras some.
bool hides_player(vec3 camera, vec3 pos, float dice) {
	if (pos.y < player_position.y + 0.35) {
		return false;
	}
	vec3 to_player = player_position + vec3(0.0, 0.9, 0.0) - camera;
	float reach = length(to_player);
	vec3 line = to_player / reach;
	float along = dot(pos - camera, line);
	if (along > reach - 0.7) {
		return false;
	}
	float side = length(pos - camera - line * along) * reach / max(along, 0.5);
	// Copas e telhados, bem acima dele, abrem um buraco maior.
	float radius = mix(peek_m, peek_m * 2.8, smoothstep(1.6, 3.0, pos.y - player_position.y));
	return side < radius * mix(0.65, 1.0, dice);
}
