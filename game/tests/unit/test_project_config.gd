extends GutTest
# Guarda da configuração: se alguém trocar o renderizador, o jogo quebra na web.


func test_renderer_is_compatibility():
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "gl_compatibility")
