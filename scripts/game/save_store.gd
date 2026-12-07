extends RefCounted

const SAVE_PATH := "user://judgment.json"
var path: String

func _init(save_path := SAVE_PATH) -> void:
	path = save_path

func load_game() -> Dictionary:
	for candidate: String in [path, path + ".bak"]:
		var value := _read(candidate)
		if not value.is_empty():
			return value
	return {}

func save_game(state: Dictionary) -> Error:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(state))
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		return result
	if not _read(path).is_empty():
		result = DirAccess.copy_absolute(path, path + ".bak")
		if result != OK:
			return result
	return DirAccess.rename_absolute(temp, path)

func _read(candidate: String) -> Dictionary:
	if not FileAccess.file_exists(candidate):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(candidate)) != OK:
		return {}
	var value: Variant = parser.data
	if value is Dictionary and value.get("schema") == 1:
		return value
	return {}
