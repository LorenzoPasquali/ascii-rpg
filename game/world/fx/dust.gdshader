shader_type spatial;
// Poeira de letra: nasce cheia e vai ficando rala até sumir.
render_mode unshaded, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;

#include "res://ascii/ascii_common.gdshaderinc"
#include "res://ascii/ascii_lighting.gdshaderinc"

uniform vec4 dust_color : source_color = vec4(0.66, 0.58, 0.47, 1.0);
uniform float brightness = 1.7;
uniform vec2 letter_m = vec2(0.11, 0.165);
// 1 = brilha sozinha, sem depender da luz em volta (faíscas).
uniform float glow : hint_range(0.0, 1.0) = 0.0;
// Posição na rampa, da letra mais cheia à mais rala.
uniform float glyphs[4];

varying flat vec3 tint;
varying flat float glyph_index;

void vertex() {
	vec3 center = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// y = quanto da vida da partícula já passou (0 a 1).
	float age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	glyph_index = glyphs[int(min(age * 4.0, 3.0))];
	float size = length(MODEL_MATRIX[0].xyz);
	VERTEX = (VIEW_MATRIX * vec4(center, 1.0)).xyz + vec3(VERTEX.xy * letter_m * size, 0.0);
	tint = dust_color.rgb * brightness * (1.0 - age * 0.6) * mix(ascii_light_at(center, vec3(0.0, 1.0, 0.0), 0.6), vec3(1.0), glow);
}

void fragment() {
	if (ascii_glyph(UV * ASCII_ATLAS_CELL_PX, ASCII_ATLAS_CELL_PX, glyph_index) < 0.35) {
		discard;
	}
	ALBEDO = tint;
}
