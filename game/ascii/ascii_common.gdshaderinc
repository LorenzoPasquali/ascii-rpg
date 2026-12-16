// Funções comuns a tudo que desenha glifos (objetos e água).

global uniform sampler2D ascii_glyph_atlas : filter_linear_mipmap, repeat_disable;
global uniform float ascii_glyph_count;
// Cor do vazio entre os traços: a mesma do fundo do mundo.
global uniform vec4 ascii_background : source_color;

const vec2 ASCII_ATLAS_CELL_PX = vec2(32.0, 48.0);

// Centro, em pixels da tela, da célula que contém o pixel `frag`.
vec2 ascii_cell_center(vec2 frag, vec2 cell) {
	return (floor(frag / cell) + 0.5) * cell;
}

// Quanto um pixel está dentro do traço do glifo `index` (0 a 1), dado o quanto
// ele dista do centro da letra, em pixels da tela (para baixo = positivo).
float ascii_glyph_at(vec2 from_center, vec2 size_px, float index) {
	float lod = max(log2(ASCII_ATLAS_CELL_PX.y / size_px.y), 0.0);
	vec2 uv = from_center / size_px + 0.5;
	// Não deixa a filtragem pegar o glifo vizinho no atlas.
	vec2 margin = 0.5 * exp2(lod) / ASCII_ATLAS_CELL_PX;
	uv = clamp(uv, margin, 1.0 - margin);
	uv.x = (clamp(index, 0.0, ascii_glyph_count - 1.0) + uv.x) / ascii_glyph_count;
	return textureLod(ascii_glyph_atlas, uv, lod).a;
}

// O mesmo, numa grade presa à tela: `frag` é o pixel.
float ascii_glyph(vec2 frag, vec2 cell, float index) {
	return ascii_glyph_at((fract(frag / cell) - 0.5) * cell, cell, index);
}

// Brilho percebido (0 a 1) de uma cor linear.
float ascii_brightness(vec3 linear_color) {
	return pow(clamp(dot(linear_color, vec3(0.2126, 0.7152, 0.0722)), 0.0, 1.0), 1.0 / 2.2);
}

// Brilho -> posição na rampa. O expoente empurra o escuro para os glifos ralos.
float ascii_ramp_index(float brightness) {
	return floor(clamp(pow(brightness, 1.1) * 1.75, 0.0, 0.999) * ascii_glyph_count);
}

// Como no papel de um escriba: letras de mesmo peso se misturam, e nenhuma
// faixa de brilho vira a mesma letra repetida. O sorteio fica preso à
// célula da tela, então não pisca com a câmera parada.
float ascii_varied_index(float brightness, vec2 cell_id) {
	// O quase escuro fica quase vazio: quem desenha ali é a grama.
	float index = ascii_ramp_index(brightness * smoothstep(0.04, 0.26, brightness));
	float dice = fract(sin(dot(cell_id, vec2(12.9898, 78.233))) * 43758.5453);
	// O brilho escolhe um grupo de letras de peso parecido e a célula escolhe
	// a letra dentro dele. Assim, uma mudança pequena de luz não troca a
	// letra, nem corta uma no meio.
	float group = ascii_glyph_count * 0.11;
	float edge = fract(dice * 57.31) - 0.5;
	float chosen = floor(index / group + edge * 0.6 + 0.5);
	float wide = chosen < 0.5 ? 0.0 : group;
	return clamp(floor(chosen * group + (dice - 0.5) * wide + 0.5), 0.0, ascii_glyph_count - 1.0);
}

// Cor do traço: o glifo cobre só parte da célula, então a tinta é mais
// clara que a superfície para o conjunto manter o brilho.
vec3 ascii_ink(vec3 linear_color) {
	return linear_color * 3.0;
}
