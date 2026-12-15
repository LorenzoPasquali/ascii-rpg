shader_type spatial;
// Técnica (a): cobre a tela com os glifos da cena desenhada em miniatura
// (um pixel por célula). Fica no fundo, atrás de tudo da camada `fx`.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

#include "res://ascii/ascii_common.gdshaderinc"

uniform sampler2D scene_cells : source_color, filter_linear, repeat_disable;
uniform vec2 cell_px = vec2(8.0, 12.0);
// Quantos pixels da janela a miniatura cobre.
uniform vec2 covered_px = vec2(1920.0, 1080.0);
uniform vec3 background : source_color = vec3(0.02, 0.027, 0.043);

void vertex() {
	// Profundidade quase no infinito: no Compatibility o Z vai de 1 (perto)
	// a -1 (longe), e tudo da camada `fx` tem que passar na frente.
	POSITION = vec4(VERTEX.xy, -0.999999, 1.0);
}

void fragment() {
	vec3 color = texture(scene_cells, ascii_cell_center(FRAGCOORD.xy, cell_px) / covered_px).rgb;
	float glyph = ascii_glyph(FRAGCOORD.xy, cell_px, ascii_ramp_index(ascii_brightness(color)));
	ALBEDO = mix(background, ascii_ink(color), glyph);
}
