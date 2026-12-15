extends GutTest

const PATH := "user://test_controls.json"


func before_each():
	ControlFile.new(PATH).erase()
	if FileAccess.file_exists(PATH + ".bad"):
		DirAccess.remove_absolute(PATH + ".bad")


func after_each():
	ControlFile.new(PATH).erase()
	if FileAccess.file_exists(PATH + ".bad"):
		DirAccess.remove_absolute(PATH + ".bad")


func test_missing_file_returns_dark_souls_default():
	var file := ControlFile.new(PATH)
	var profile := file.read()
	assert_false(file.found)
	assert_eq(profile.label_for(&"attack_right"), "RB")
	assert_eq(profile.label_for(&"lock_target"), "R3")


func test_writes_and_reads_custom_bindings():
	var file := ControlFile.new(PATH)
	var profile := ControlProfile.dark_souls_default()
	profile.set_binding(&"jump", GamepadBinding.button(JOY_BUTTON_Y))
	profile.step_sensitivity(2)
	profile.toggle_invert_y()
	assert_true(file.write(profile))

	var loaded := file.read()
	assert_true(file.found)
	assert_eq(loaded.label_for(&"jump"), "Y")
	assert_eq(loaded.label_for(&"interact"), "A")
	assert_almost_eq(loaded.camera_sensitivity, 1.4, 0.001)
	assert_true(loaded.invert_camera_y)


func test_corrupt_file_falls_back_to_default_and_is_set_aside():
	var raw := FileAccess.open(PATH, FileAccess.WRITE)
	raw.store_string("not valid json {{{")
	raw.close()
	var file := ControlFile.new(PATH)
	var profile := file.read()
	assert_false(file.found)
	assert_eq(profile.label_for(&"attack_right"), "RB")
	assert_true(FileAccess.file_exists(PATH + ".bad"))
