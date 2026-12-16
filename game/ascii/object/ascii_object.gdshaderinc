// Corpo do material ASCII. `PEEK` liga o buraco que deixa ver o jogador:
// apagar pixels custa caro, então só as peças altas usam.

#include "res://ascii/ascii_common.gdshaderinc"
#include "res://ascii/ascii_lighting.gdshaderinc"
#include "res://ascii/player_shadow.gdshaderinc"
#ifdef PEEK
global uniform vec3 player_position;
#include "res://ascii/peek.gdshaderinc"
#endif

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
uniform float sway_m = 0.05;
uniform vec2 cell_px = vec2(8.0, 12.0);

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 paint;
// Lugar na folha de letras do cenário, em pixels vistos à distância do foco.
// A folha é presa à peça e só depende de para onde a câmera olha, nunca de
// onde ela está: andando, nenhuma letra escorrega, treme ou troca.
varying vec2 sheet_px;
// Distância, em metros, em que uma letra tem o tamanho pedido em `cell_px`.
global uniform float ascii_focus_m;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Antes do vento, para as letras balançarem junto com a folha.
	vec3 from_origin = world_pos - MODEL_MATRIX[3].xyz;
	float px_per_m = VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / ascii_focus_m;
	sheet_px = vec2(dot(from_origin, INV_VIEW_MATRIX[0].xyz), -dot(from_origin, INV_VIEW_MATRIX[1].xyz)) * px_per_m;
	if (use_vertex_color && COLOR.a < 0.99) {
		// A onda mora no mundo: quem corre atravessa mais ondas, e o pano
		// bate mais depressa.
		float wave = dot(world_pos, vec3(2.1, -4.5, 1.7)) + TIME * 3.2;
		vec3 sway = vec3(sin(wave), 0.0, cos(wave * 0.8 + 1.3)) * sway_m * (1.0 - COLOR.a);
		world_pos += sway;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world_pos, 1.0)).xyz;
	}
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	UV *= uv_scale;
	paint = use_vertex_color ? pow(COLOR.rgb, vec3(2.2)) : vec3(1.0);
}

void fragment() {
	// O boneco se mexe o tempo todo: a grade dele é a da própria tela.
	vec2 grid_px = character > 0.0 ? FRAGCOORD.xy : sheet_px;
	bool in_reflection = (CAMERA_VISIBLE_LAYERS & LAYER_REFLECTION) != 0u;
#ifdef PEEK
	// A sombra do luar é desenhada sem perspectiva: nela nada some.
	bool in_shadow = PROJECTION_MATRIX[3][3] > 0.5;
	if (!in_reflection && !in_shadow && hides_player(CAMERA_POSITION_WORLD, world_pos, peek_dice(floor(grid_px / cell_px)))) {
		discard;
	}
#endif

	// Tudo é medido no centro da célula, para o glifo sair inteiro: anda do
	// pixel até o centro pela derivada. O limite evita exageros nas quinas.
	vec3 dx = dFdx(world_pos);
	vec3 dy = dFdy(world_pos);
	vec2 grid_dx = dFdx(grid_px);
	vec2 grid_dy = dFdy(grid_px);
	// Quantos pixels da folha cabem num pixel da tela.
	float turn = grid_dx.x * grid_dy.y - grid_dy.x * grid_dx.y;
	float shrink = sqrt(max(abs(turn), 0.0001));
	// Muito perto da câmera (telhados), as letras sairiam enormes: ali cabem
	// duas no lugar de uma.
	vec2 cell = shrink < 0.62 ? cell_px * 0.5 : cell_px;
	vec2 to_center = vec2(0.0);
	if (!in_reflection && abs(turn) > 0.0001) {
		vec2 left = ascii_cell_center(grid_px, cell) - grid_px;
		to_center = vec2(left.x * grid_dy.y - left.y * grid_dy.x, left.y * grid_dx.x - left.x * grid_dx.y) / turn;
		to_center = clamp(to_center, -cell * 2.0, cell * 2.0);
	}
	vec3 pos = world_pos + dx * to_center.x + dy * to_center.y;
	vec3 normal = normalize(world_normal + dFdx(world_normal) * to_center.x + dFdy(world_normal) * to_center.y);
	vec2 uv = UV + dFdx(UV) * to_center.x + dFdy(UV) * to_center.y;
	vec2 uv_px = max(fwidth(UV) * max(cell_px.x, cell_px.y), vec2(0.00001));
	vec3 cell_paint = clamp(paint + dFdx(paint) * to_center.x + dFdy(paint) * to_center.y, 0.0, 1.0);
	vec3 base = albedo.rgb * cell_paint * textureGrad(albedo_texture, uv, vec2(uv_px.x, 0.0), vec2(0.0, uv_px.y)).rgb;

	vec3 light = ascii_light_at(pos, normal, 0.0);
	if (character > 0.0) {
		vec3 to_camera = normalize(CAMERA_POSITION_WORLD - pos);
		float rim = pow(1.0 - clamp(dot(normal, to_camera), 0.0, 1.0), 2.5);
		// O contorno acompanha a luz do lugar: some no escuro total.
		vec3 around = ascii_light_at(pos, to_camera, 1.0);
		light += around * (0.5 + rim * 3.2);
	}
	if (!in_reflection && character == 0.0) {
		light = apply_player_shadow(light, pos);
	}
	vec3 color = base * light + emission.rgb * emission_energy;
	if (in_reflection) {
		// O reflexo só guarda a cor; quem põe os glifos é a água.
		ALBEDO = color;
	} else {
		// O lugar é da peça, mas a letra fica sempre em pé na tela.
		vec2 from_center = -vec2(to_center.x, to_center.y * sign(dFdy(FRAGCOORD.y)));
		float glyph = ascii_glyph_at(from_center, cell / shrink, ascii_varied_index(ascii_brightness(color), floor(grid_px / cell)));
		vec3 gap = mix(ascii_background.rgb, color * 0.45, character);
		ALBEDO = mix(gap, ascii_ink(color), glyph);
	}
}
