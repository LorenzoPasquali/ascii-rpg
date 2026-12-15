// Corpo do material ASCII. `PEEK` liga o buraco que deixa ver o jogador:
// apagar pixels custa caro, então só as peças altas usam.

#include "res://ascii/ascii_common.gdshaderinc"
#include "res://ascii/ascii_lighting.gdshaderinc"
#include "res://ascii/player_shadow.gdshaderinc"

// Camada 3 (`reflection_only`): só a câmera do reflexo da água a enxerga.
const uint LAYER_REFLECTION = 4u;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale = vec2(1.0);
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 1.0;
// Cor pintada nos vértices da malha, em sRGB. A transparência guarda o vento:
// 1 = firme, 0 = balança inteiro (barra do manto, folhas).
uniform bool use_vertex_color = false;
// 1 = personagem: contorno iluminado e cor também entre os traços, para a
// silhueta não se perder no escuro.
uniform float character = 0.0;
#ifdef PEEK
// Some o que fica entre a câmera e o jogador, num buraco deste raio.
uniform float peek_m = 1.5;
global uniform vec3 player_position;
#endif
uniform float sway_m = 0.05;
uniform vec2 cell_px = vec2(8.0, 12.0);

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 paint;
// Onde a origem da peça cai na tela, em pixels inteiros. A grade de letras
// parte daí: anda junto com a peça, e as letras ficam coladas nela.
varying flat vec2 grid_origin;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (use_vertex_color && COLOR.a < 0.99) {
		// A onda mora no mundo: quem corre atravessa mais ondas, e o pano
		// bate mais depressa.
		float wave = dot(world_pos, vec3(2.1, -4.5, 1.7)) + TIME * 3.2;
		vec3 sway = vec3(sin(wave), 0.0, cos(wave * 0.8 + 1.3)) * sway_m * (1.0 - COLOR.a);
		world_pos += sway;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world_pos, 1.0)).xyz;
	}
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	vec2 ndc = clip.xy / max(clip.w, 1.0);
	// No navegador a imagem é desenhada de cabeça para baixo e desvirada.
	ndc.y *= sign(PROJECTION_MATRIX[1][1]);
	grid_origin = character > 0.0 ? vec2(0.0) : floor(vec2(ndc.x + 1.0, 1.0 - ndc.y) * 0.5 * VIEWPORT_SIZE);
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	UV *= uv_scale;
	paint = use_vertex_color ? pow(COLOR.rgb, vec3(2.2)) : vec3(1.0);
}

#ifdef PEEK
// Letras que tampam o jogador somem; na beira do buraco, só parte delas.
bool hides_player(vec3 camera, vec3 pos, vec2 cell_id) {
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
	float dice = fract(sin(dot(cell_id, vec2(39.35, 11.13))) * 43758.5453);
	// Copas e telhados, bem acima dele, abrem um buraco maior.
	float radius = mix(peek_m, peek_m * 2.8, smoothstep(1.6, 3.0, pos.y - player_position.y));
	return side < radius * mix(0.65, 1.0, dice);
}
#endif

void fragment() {
	vec2 grid_px = FRAGCOORD.xy - grid_origin;
	bool in_reflection = (CAMERA_VISIBLE_LAYERS & LAYER_REFLECTION) != 0u;
#ifdef PEEK
	// A sombra do luar é desenhada sem perspectiva: nela nada some.
	bool in_shadow = PROJECTION_MATRIX[3][3] > 0.5;
	if (!in_reflection && !in_shadow && hides_player(CAMERA_POSITION_WORLD, world_pos, floor(grid_px / cell_px))) {
		discard;
	}
#endif

	// Tudo é medido no centro da célula, para o glifo sair inteiro: anda do
	// pixel até o centro pela derivada. O limite evita exageros nas quinas.
	vec2 to_center = in_reflection ? vec2(0.0) : ascii_cell_center(grid_px, cell_px) - grid_px;
	// dFdy cresce para cima na tela do OpenGL; FRAGCOORD cresce para baixo.
	vec3 dx = dFdx(world_pos);
	vec3 dy = dFdy(world_pos);
	float down = sign(dFdy(FRAGCOORD.y));
	vec3 pos = world_pos + dx * to_center.x + dy * to_center.y * down;
	vec3 normal = normalize(world_normal + dFdx(world_normal) * to_center.x + dFdy(world_normal) * to_center.y * down);
	vec2 uv = UV + dFdx(UV) * to_center.x + dFdy(UV) * to_center.y * down;
	vec2 uv_px = max(fwidth(UV) * max(cell_px.x, cell_px.y), vec2(0.00001));
	vec3 cell_paint = clamp(paint + dFdx(paint) * to_center.x + dFdy(paint) * to_center.y * down, 0.0, 1.0);
	vec3 base = albedo.rgb * cell_paint * textureGrad(albedo_texture, uv, vec2(uv_px.x, 0.0), vec2(0.0, uv_px.y)).rgb;

	vec3 light = ascii_light_at(pos, normal, 0.0);
	if (character > 0.0) {
		vec3 to_camera = normalize(CAMERA_POSITION_WORLD - pos);
		float rim = pow(1.0 - clamp(dot(normal, to_camera), 0.0, 1.0), 2.5);
		// O contorno acompanha a luz do lugar: some no escuro total.
		vec3 around = ascii_light_at(pos, to_camera, 1.0);
		light += around * (0.35 + rim * 1.3);
	}
	if (!in_reflection && character == 0.0) {
		light = apply_player_shadow(light, pos);
	}
	vec3 color = base * light + emission.rgb * emission_energy;
	if (in_reflection) {
		// O reflexo só guarda a cor; quem põe os glifos é a água.
		ALBEDO = color;
	} else {
		float glyph = ascii_glyph(grid_px, cell_px, ascii_varied_index(ascii_brightness(color), floor(grid_px / cell_px)));
		vec3 gap = mix(ascii_background.rgb, color * 0.45, character);
		ALBEDO = mix(gap, ascii_ink(color), glyph);
	}
}
