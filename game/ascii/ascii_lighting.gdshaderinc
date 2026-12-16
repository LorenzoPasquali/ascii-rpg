// Luar + ambiente + até 4 luzes, escritos a cada quadro por `AsciiLighting`.

global uniform vec3 ascii_moon_dir;
global uniform vec4 ascii_moon_color : source_color;
global uniform vec4 ascii_ambient : source_color;
global uniform vec4 ascii_light_0;
global uniform vec4 ascii_light_1;
global uniform vec4 ascii_light_2;
global uniform vec4 ascii_light_3;
global uniform vec4 ascii_light_color_0;
global uniform vec4 ascii_light_color_1;
global uniform vec4 ascii_light_color_2;
global uniform vec4 ascii_light_color_3;
// Névoa das áreas escuras: centro no personagem e alcance da vista (0 = sem névoa).
global uniform vec4 ascii_view;

// `wrap` > 0 deixa a luz dar a volta (grama, névoa).
vec3 ascii_point_light(vec4 place, vec4 color, vec3 pos, vec3 normal, float wrap) {
	vec3 to_light = place.xyz - pos;
	float dist = length(to_light);
	float falloff = clamp(1.0 - dist / place.w, 0.0, 1.0);
	float facing = clamp((dot(normal, to_light / max(dist, 0.001)) + wrap) / (1.0 + wrap), 0.0, 1.0);
	return color.rgb * color.a * facing * falloff * falloff;
}

// Luz que chega num ponto do mundo.
vec3 ascii_light_at(vec3 pos, vec3 normal, float wrap) {
	float moon = clamp((dot(normal, ascii_moon_dir) + wrap) / (1.0 + wrap), 0.0, 1.0);
	vec3 light = ascii_ambient.rgb + ascii_moon_color.rgb * moon;
	light += ascii_point_light(ascii_light_0, ascii_light_color_0, pos, normal, wrap);
	light += ascii_point_light(ascii_light_1, ascii_light_color_1, pos, normal, wrap);
	light += ascii_point_light(ascii_light_2, ascii_light_color_2, pos, normal, wrap);
	light += ascii_point_light(ascii_light_3, ascii_light_color_3, pos, normal, wrap);
	if (ascii_view.w > 0.0) {
		float far = distance(pos.xz, ascii_view.xz);
		light *= 1.0 - smoothstep(ascii_view.w, ascii_view.w + 3.0, far);
	}
	return light;
}
