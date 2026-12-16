shader_type spatial;
// Flores de letra: um `*` ou `o` de frente para a câmera, na ponta da grama.
render_mode unshaded, skip_vertex_transform, cull_disabled, fog_disabled, shadows_disabled;

#include "res://ascii/ascii_common.gdshaderinc"
#include "res://ascii/ascii_lighting.gdshaderinc"
#include "res://world/grass/grass_wind.gdshaderinc"
#include "res://ascii/peek.gdshaderinc"

uniform vec4 flower_color : source_color = vec4(0.78, 0.88, 0.94, 1.0);
uniform float brightness = 0.95;
uniform vec2 letter_m = vec2(0.12, 0.18);
uniform float height_m = 0.36;

varying flat vec3 tint;
varying flat float glyph_index;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// INSTANCE_CUSTOM: x = letra na rampa; y e z = lugar dela no cacho,
	// em letras, visto da tela.
	glyph_index = INSTANCE_CUSTOM.x;
	vec3 push = player_push(root, hash(root.xz));
	vec2 lean = wind_lean(root.xz, hash(root.xz)) + push.xy;
	vec3 tip = root + vec3(lean.x, height_m * (1.0 - 0.4 * push.z), lean.y);
	float there = hides_player(CAMERA_POSITION_WORLD, root, hash(root.xz)) ? 0.0 : 1.0;
	VERTEX = (VIEW_MATRIX * vec4(tip, 1.0)).xyz + vec3((VERTEX.xy + INSTANCE_CUSTOM.yz) * letter_m * there, 0.0);
	tint = flower_color.rgb * brightness * mix(0.45, 1.1, hash(root.zx)) * ascii_light_at(tip, vec3(0.0, 1.0, 0.0), 0.6);
}

void fragment() {
	if (ascii_glyph(UV * ASCII_ATLAS_CELL_PX, ASCII_ATLAS_CELL_PX, glyph_index) < 0.35) {
		discard;
	}
	ALBEDO = tint;
}
