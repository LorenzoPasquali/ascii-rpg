extends GutTest
# Guarda da configuração: se alguém trocar o renderizador, o jogo quebra na web.


func test_renderer_is_compatibility():
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "gl_compatibility")


func test_main_scene_exists():
	var path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	assert_ne(path, "")
	assert_true(ResourceLoader.exists(path))
