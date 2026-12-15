extends GutTest

const PATH := "user://test_save.json"

var file: SaveFile


func before_each():
	_clean()
	file = SaveFile.new(PATH)


func after_each():
	_clean()


func _clean() -> void:
	for path in [PATH, PATH + ".bad", PATH + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _put(text: String) -> void:
	var raw := FileAccess.open(PATH, FileAccess.WRITE)
	raw.store_string(text)
	raw.close()


func test_no_file_is_a_new_game():
	assert_eq(file.read().to_dict(), Progress.new().to_dict())
	assert_false(file.found)


func test_writes_and_reads_back():
	var progress := Progress.new()
	progress.earn(77)
	assert_true(file.write(progress))
	var again := SaveFile.new(PATH)
	assert_eq(again.read().money, 77)
	assert_true(again.found)
	assert_false(FileAccess.file_exists(PATH + ".tmp"))


func test_a_broken_file_is_a_new_game_and_is_kept_aside():
	for text in ["{\"money\": 1", "", "[1, 2]"]:
		_clean()
		_put(text)
		assert_eq(file.read().money, 0, text)
		assert_true(FileAccess.file_exists(PATH + ".bad"), text)
		assert_true(file.write(Progress.new()), text)


func test_unknown_version_is_not_overwritten():
	var text := "{\"version\": 99, \"money\": 5}"
	_put(text)
	assert_eq(file.read().money, 0)
	assert_false(file.write(Progress.new()))
	assert_false(file.is_safe())
	assert_eq(FileAccess.get_file_as_string(PATH), text)


func test_erase_starts_over():
	var progress := Progress.new()
	progress.earn(77)
	file.write(progress)
	file.erase()
	assert_eq(SaveFile.new(PATH).read().money, 0)
