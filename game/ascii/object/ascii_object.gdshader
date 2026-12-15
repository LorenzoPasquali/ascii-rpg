shader_type spatial;
// O próprio objeto se desenha com glifos. A profundidade fica
// certa sozinha e cada objeto tem o seu tamanho de célula.
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://ascii/object/ascii_object.gdshaderinc"
