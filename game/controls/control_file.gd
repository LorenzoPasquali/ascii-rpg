class_name ControlFile
extends RefCounted
## Lê e grava o mapeamento do controle em `user://controls.json` (IndexedDB na web).

const VERSION := 1

var found := false

var _path: String
var _locked := false
var _failed := false


func _init(path := "user://controls.json") -> void:
	_path = path


func read() -> ControlProfile:
	found = false
	_locked = false
	if not FileAccess.file_exists(_path):
		return ControlProfile.dark_souls_default()
	var json := JSON.new()
	var parsed := json.parse(FileAccess.get_file_as_string(_path)) == OK
	var data: Variant = json.data if parsed else null
	if not data is Dictionary:
		DirAccess.rename_absolute(_path, _path + ".bad")
		return ControlProfile.dark_souls_default()
	if data.get("version") != float(VERSION):
		_locked = true
		return ControlProfile.dark_souls_default()
	found = true
	return ControlProfile.from_dict(data)


func write(profile: ControlProfile) -> bool:
	if _locked or profile == null:
		return false
	var data := profile.to_dict()
	data["version"] = VERSION
	var file := FileAccess.open(_path + ".tmp", FileAccess.WRITE)
	if file == null:
		_failed = true
		return false
	var stored := file.store_string(JSON.stringify(data))
	file.close()
	_failed = not stored or DirAccess.rename_absolute(_path + ".tmp", _path) != OK
	return not _failed


func erase() -> void:
	_locked = false
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func is_safe() -> bool:
	return not _locked and not _failed and OS.is_userfs_persistent()
