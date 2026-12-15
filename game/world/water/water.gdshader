shader_type spatial;
// Água: um glifo de ondulação por célula, mais denso onde o reflexo brilha.
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://ascii/ascii_common.gdshaderinc"
#include "res://ascii/ascii_lighting.gdshaderinc"
#include "res://ascii/player_shadow.gdshaderinc"

const int MAX_RIPPLES = 8;
const float RIPPLE_LIFE_S = 1.5;
const float RIPPLE_SPEED = 1.0;

uniform sampler2D reflection_texture : source_color, filter_linear, repeat_disable;
uniform vec2 cell_px = vec2(8.0, 12.0);
uniform vec4 water_color : source_color = vec4(0.11, 0.208, 0.314, 1.0);
// Posição na rampa de: - ~ = / \ ( )
uniform float wave_glyphs[7];
uniform vec3 ripples[MAX_RIPPLES];
uniform float ripple_time = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Altura da onda calma: três ondas largas em direções diferentes.
float calm_wave(vec2 p) {
	return sin(p.x * 1.7 + p.y * 0.6 + ripple_time * 0.9) * 0.5
			+ sin(p.y * 2.3 - p.x * 0.8 - ripple_time * 0.7) * 0.35
			+ sin((p.x + p.y) * 3.9 + ripple_time * 1.6) * 0.15;
}

void fragment() {
	// Ponto da água bem no centro da célula: raio da câmera até o plano.
	vec2 center = ascii_cell_center(FRAGCOORD.xy, cell_px);
	vec2 center_uv = center / VIEWPORT_SIZE;
	vec2 ndc = vec2(center_uv.x, 1.0 - center_uv.y) * 2.0 - 1.0;
	// abs: no navegador a Godot desenha de cabeça para baixo e desvira no
	// fim, e esse sinal trocado espelharia os anéis para longe dos pés.
	vec3 view_dir = vec3(ndc.x / PROJECTION_MATRIX[0][0], ndc.y / abs(PROJECTION_MATRIX[1][1]), -1.0);
	vec3 ray = (INV_VIEW_MATRIX * vec4(view_dir, 0.0)).xyz;
	vec3 pos = CAMERA_POSITION_WORLD + ray * ((world_pos.y - CAMERA_POSITION_WORLD.y) / ray.y);

	float wave = calm_wave(pos.xz);

	// Anéis: crescem a partir de cada passo e somem.
	float ring = 0.0;
	vec2 ring_dir = vec2(0.0);
	for (int i = 0; i < MAX_RIPPLES; i++) {
		float age = ripple_time - ripples[i].z;
		if (age < 0.0 || age > RIPPLE_LIFE_S) {
			continue;
		}
		vec2 from = pos.xz - ripples[i].xy;
		float dist = length(from);
		float band = 1.0 - smoothstep(0.0, 0.12, abs(dist - age * RIPPLE_SPEED));
		float strength = band * (1.0 - age / RIPPLE_LIFE_S);
		if (strength > ring) {
			ring = strength;
			ring_dir = from / max(dist, 0.001);
		}
	}

	// Reflexo levemente torto pela onda. A imagem vem de cabeça para baixo.
	vec2 bent = center_uv + vec2(wave * 0.006 + ring * 0.01, wave * 0.004);
	vec3 mirrored = texture(reflection_texture, vec2(bent.x, 1.0 - bent.y)).rgb;

	vec3 light = apply_player_shadow(ascii_light_at(pos, vec3(0.0, 1.0, 0.0), 0.5), pos);
	float crest = smoothstep(0.1, 0.75, wave);
	vec3 surface = water_color.rgb * light * (0.45 + crest * 0.5) + light * ring * 0.3;

	// Direção do traço vista na tela: ( ) dos lados, / \ nas diagonais.
	float index;
	if (ring > 0.08) {
		vec3 d = (VIEW_MATRIX * vec4(ring_dir.x, 0.0, ring_dir.y, 0.0)).xyz;
		vec2 s = normalize(d.xy + vec2(0.0001));
		float steep = abs(s.x);
		if (steep < 0.4) {
			index = wave_glyphs[1];
		} else if (steep > 0.88) {
			index = s.x < 0.0 ? wave_glyphs[5] : wave_glyphs[6];
		} else {
			index = s.x * s.y > 0.0 ? wave_glyphs[4] : wave_glyphs[3];
		}
	} else {
		// Um pouco de acaso por célula quebra as fileiras de glifos iguais.
		float dice = fract(sin(dot(floor(FRAGCOORD.xy / cell_px), vec2(12.9898, 78.233))) * 43758.5453);
		float rough = wave + (dice - 0.5) * 0.7;
		index = rough > 0.55 ? wave_glyphs[2] : (rough > 0.0 ? wave_glyphs[1] : wave_glyphs[0]);
	}

	// Onde o reflexo é claro, ele manda no glifo (a lua vira letras cheias).
	vec3 color = surface + mirrored * 0.85;
	float bright = ascii_brightness(mirrored);
	if (bright > 0.26) {
		index = max(index, ascii_varied_index(bright, floor(FRAGCOORD.xy / cell_px)));
	}
	float glyph = ascii_glyph(FRAGCOORD.xy, cell_px, index);
	// Fundo levemente azul, que some junto com a luz (masmorra).
	vec3 deep = ascii_background.rgb + water_color.rgb * min(light, vec3(1.0)) * 0.15;
	ALBEDO = mix(deep, ascii_ink(color), glyph);
}
