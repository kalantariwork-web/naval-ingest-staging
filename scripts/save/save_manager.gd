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


## مسیر فایل پشتیبان پیش از مهاجرت: user://naval_save.json → user://naval_save.backup.json
static func backup_path(path: String = DEFAULT_PATH) -> String:
	if path.ends_with(".json"):
		return path.trim_suffix(".json") + ".backup.json"
	return path + ".backup.json"


## اگر فایل ذخیره قدیمی باشد، اول پشتیبان گرفته می‌شود، بعد مهاجرت امن و قابل تکرار انجام
## و نسخهٔ جدید ذخیره می‌شود. اگر مهاجرت نیمه‌کاره بماند، بار بعد از همان فایل یا پشتیبان
## دوباره و بدون خرابی ادامه پیدا می‌کند.
## اگر فایل نبود یا خراب بود یا نسخهٔ آن از بازی جدیدتر بود، null برمی‌گردد.
static func load_state(path: String = DEFAULT_PATH, p_backup_path: String = "") -> GameState:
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
	var version := int(d.get("version", 0))
	if version < 1 or version > GameState.SAVE_VERSION:
		return null
	var needs_migration := version < GameState.SAVE_VERSION or not bool(d.get("ships_migrated", false)) or _has_legacy_ids(d)
	if not needs_migration:
		return GameState.from_dict(d)
	var bp := p_backup_path if p_backup_path != "" else backup_path(path)
	# پشتیبان فقط یک بار ساخته می‌شود تا نسخهٔ اصلی قدیمی از بین نرود.
	if not FileAccess.file_exists(bp):
		var bf := FileAccess.open(bp, FileAccess.WRITE)
		if bf != null:
			bf.store_string(text)
			bf.close()
	var m := GameState.migrate_save_dict(d)
	var state := GameState.from_dict(m["dict"])
	# ذخیرهٔ مهاجرت‌یافته جایگزین می‌شود؛ اگر نوشتن شکست خورد، فایل قدیمی دست‌نخورده می‌ماند
	# و بار بعد دوباره از همان فایل مهاجرت تکرار می‌شود.
	save_state(state, path)
	return state


static func _has_legacy_ids(d: Dictionary) -> bool:
	var ships_in = d.get("ships", {})
	if not (ships_in is Dictionary):
		return false
	for sid in ships_in:
		if ships_in[sid] is Dictionary and GameData.is_legacy_ship_class(str((ships_in[sid] as Dictionary).get("class", ""))):
			return true
	return false


static func autosave(state: GameState, path: String = DEFAULT_PATH) -> bool:
	return save_state(state, path)

static func save_game(state: GameState, path: String = DEFAULT_PATH) -> bool:
	return save_state(state, path)

static func load_game(path: String = DEFAULT_PATH, p_backup_path: String = "") -> GameState:
	return load_state(path, p_backup_path)

static func has_save(path: String = DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path)


static func delete_save(path: String = DEFAULT_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
