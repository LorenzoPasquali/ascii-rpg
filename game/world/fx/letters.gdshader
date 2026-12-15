shader_type spatial;
// Letras soltas no mundo, viradas para a câmera: rastro da lâmina e anel do
// alvo. Cada uma traz em INSTANCE_CUSTOM: glifo, nascimento, duração (0 =
// não some) e tamanho.
render_mode unshaded, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;

#include "res://ascii/ascii_common.gdshaderinc"

uniform vec4 color : source_color = vec4(0.86, 0.85, 0.8, 1.0);
uniform float brightness = 1.3;
uniform vec2 letter_m = vec2(0.11, 0.165);
// Puxa para perto da câmera, para a grama não cobrir.
uniform float toward_camera_m = 0.0;
uniform float now = 0.0;

varying flat float glyph_index;
varying flat float strength;

void vertex() {
	vec3 center = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	glyph_index = INSTANCE_CUSTOM.x;
	float age = INSTANCE_CUSTOM.z > 0.0 ? clamp((now - INSTANCE_CUSTOM.y) / INSTANCE_CUSTOM.z, 0.0, 1.0) : 0.0;
	strength = 1.0 - age;
	float size = age >= 1.0 ? 0.0 : INSTANCE_CUSTOM.w;
	vec3 at = (VIEW_MATRIX * vec4(center, 1.0)).xyz;
	at -= normalize(at) * toward_camera_m;
	VERTEX = at + vec3(VERTEX.xy * letter_m * size, 0.0);
}

void fragment() {
	if (ascii_glyph(UV * ASCII_ATLAS_CELL_PX, ASCII_ATLAS_CELL_PX, glyph_index) < 0.35) {
		discard;
	}
	ALBEDO = color.rgb * brightness * strength * strength;
}
