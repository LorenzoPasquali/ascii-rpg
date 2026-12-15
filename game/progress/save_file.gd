class_name SaveFile
extends RefCounted
## Lê e grava o progresso. Na web, `user://` é o banco de dados do próprio
## navegador (IndexedDB), e a Godot copia o arquivo para lá sozinha.

const VERSION := 1

## Se a última leitura achou um progresso aproveitável.
var found := false

var _path: String
## Arquivo de uma versão mais nova do jogo: melhor não gravar do que estragar.
var _locked := false
var _failed := false


func _init(path: String) -> void:
	_path = path


## Nunca devolve `null`: sem arquivo, ou com ele estragado, é jogo novo.
func read() -> Progress:
	found = false
	_locked = false
	if not FileAccess.file_exists(_path):
		return Progress.new()
	var json := JSON.new()
	var parsed := json.parse(FileAccess.get_file_as_string(_path)) == OK
	var data: Variant = json.data if parsed else null
	if not data is Dictionary:
		# Guarda o estragado de lado, para dar para investigar.
		DirAccess.rename_absolute(_path, _path + ".bad")
		return Progress.new()
	if data.get("version") != float(VERSION):
		_locked = true
		return Progress.new()
	found = true
	return Progress.from_dict(data)


## Escreve ao lado e troca no fim: uma queda no meio não estraga o anterior.
func write(progress: Progress) -> bool:
	if _locked:
		return false
	var data := progress.to_dict()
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


## Falso quando o progresso vai se perder ao fechar o jogo.
func is_safe() -> bool:
	return not _locked and not _failed and OS.is_userfs_persistent()
