shader_type spatial;
// Igual a `ascii_object.gdshader`, para peças que podem tampar o jogador.
render_mode unshaded, fog_disabled, shadows_disabled;

#define PEEK
#include "res://ascii/object/ascii_object.gdshaderinc"
