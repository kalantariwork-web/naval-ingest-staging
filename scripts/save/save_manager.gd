class_name SaveManager
extends RefCounted
## ذخیره و بازیابی محلی با فایل JSON در user://

const DEFAULT_PATH := "user://naval_save.json"


static func save_state(state: GameState, path: String = DEFAULT_PATH) -> bool:
	if state == null:
		return false
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state.to_dict(), "\t"))
	f.close()
	return true


## اگر فایل نبود یا خراب بود، null برمی‌گردد.
static func load_state(path: String = DEFAULT_PATH) -> GameState:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var text := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	var parsed = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = parsed
	if int(d.get("version", 0)) != GameState.SAVE_VERSION:
		return null
	return GameState.from_dict(d)


static func has_save(path: String = DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path)


static func delete_save(path: String = DEFAULT_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
