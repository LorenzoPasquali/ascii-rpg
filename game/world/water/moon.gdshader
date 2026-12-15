shader_type spatial;
// Lua com manchas, vista só no reflexo da água.
render_mode unshaded, fog_disabled, shadows_disabled;

global uniform vec4 ascii_moon_color : source_color;

varying vec3 local;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	vec2 e = vec2(0.0, 1.0);
	return mix(mix(mix(hash(i), hash(i + e.yxx), f.x), mix(hash(i + e.xyx), hash(i + e.yyx), f.x), f.y),
			mix(mix(hash(i + e.xxy), hash(i + e.yxy), f.x), mix(hash(i + e.xyy), hash(i + e.yyy), f.x), f.y), f.z);
}

void vertex() {
	local = NORMAL;
}

void fragment() {
	float spots = value_noise(local * 2.6) * 0.65 + value_noise(local * 6.0) * 0.35;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = ascii_moon_color.rgb * mix(0.12, 0.95, smoothstep(0.35, 0.62, spots)) * smoothstep(0.0, 0.5, facing);
}
