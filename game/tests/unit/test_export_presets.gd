extends GutTest
# Guarda da exportação: threads desligadas (senão o servidor precisa de
# cabeçalhos especiais) e nada de testes dentro do jogo publicado.

const PATH := "res://export_presets.cfg"

var cfg: ConfigFile
var section := ""


func before_all():
	cfg = ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for s in cfg.get_sections():
		if not s.ends_with(".options") and cfg.get_value(s, "name", "") == "Web":
			section = s


func test_web_preset_exists():
	assert_ne(section, "", "não há predefinição chamada 'Web' em " + PATH)


func test_web_preset_is_single_threaded_and_goes_to_build():
	if section == "":
		fail_test("sem predefinição 'Web'")
		return
	assert_eq(cfg.get_value(section, "platform"), "Web")
	assert_eq(cfg.get_value(section, "export_path"), "../build/web/index.html")
	assert_eq(cfg.get_value(section + ".options", "variant/thread_support", null), false)


func test_web_preset_leaves_tests_out():
	if section == "":
		fail_test("sem predefinição 'Web'")
		return
	var exclude: String = cfg.get_value(section, "exclude_filter")
	assert_string_contains(exclude, "tests/*")
	assert_string_contains(exclude, "addons/gut/*")
	assert_string_contains(exclude, "dev/*")
