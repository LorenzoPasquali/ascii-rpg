shader_type spatial;
// Técnica (b): o próprio objeto se desenha com glifos. A profundidade fica
// certa sozinha e cada objeto tem o seu tamanho de célula.
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://ascii/ascii_common.gdshaderinc"
#include "res://ascii/ascii_lighting.gdshaderinc"

// Camada 3 (`reflection_only`): só a câmera do reflexo da água a enxerga.
const uint LAYER_REFLECTION = 4u;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale = vec2(1.0);
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 1.0;
uniform vec2 cell_px = vec2(8.0, 12.0);
uniform vec3 background : source_color = vec3(0.02, 0.027, 0.043);

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	UV *= uv_scale;
}

void fragment() {
	bool in_reflection = (CAMERA_VISIBLE_LAYERS & LAYER_REFLECTION) != 0u;

	// Tudo é medido no centro da célula, para o glifo sair inteiro: anda do
	// pixel até o centro pela derivada. O limite evita exageros nas quinas.
	vec2 to_center = in_reflection ? vec2(0.0) : ascii_cell_center(FRAGCOORD.xy, cell_px) - FRAGCOORD.xy;
	// dFdy cresce para cima na tela do OpenGL; FRAGCOORD cresce para baixo.
	vec3 dx = dFdx(world_pos);
	vec3 dy = dFdy(world_pos);
	float down = sign(dFdy(FRAGCOORD.y));
	vec3 pos = world_pos + dx * to_center.x + dy * to_center.y * down;
	vec3 normal = normalize(world_normal + dFdx(world_normal) * to_center.x + dFdy(world_normal) * to_center.y * down);
	vec2 uv = UV + dFdx(UV) * to_center.x + dFdy(UV) * to_center.y * down;
	vec2 uv_px = max(fwidth(UV) * max(cell_px.x, cell_px.y), vec2(0.00001));
	vec3 base = albedo.rgb * textureGrad(albedo_texture, uv, vec2(uv_px.x, 0.0), vec2(0.0, uv_px.y)).rgb;

	vec3 color = base * ascii_light_at(pos, normal, 0.0) + emission.rgb * emission_energy;
	if (in_reflection) {
		// O reflexo só guarda a cor; quem põe os glifos é a água.
		ALBEDO = color;
	} else {
		float glyph = ascii_glyph(FRAGCOORD.xy, cell_px, ascii_ramp_index(ascii_brightness(color)));
		ALBEDO = mix(background, ascii_ink(color), glyph);
	}
}
