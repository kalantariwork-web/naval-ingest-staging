extends NavTestCase

const TEST_PATH := "user://test_old_migration.json"
const BACKUP_PATH := "user://test_old_migration.backup.json"

func _cleanup() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BACKUP_PATH))

func test_old_save_migrates_once() -> void:
	_cleanup()
	var gs := GameState.new_game()
	var d: Dictionary = gs.to_dict()
	d["version"] = 1
	d["ships_migrated"] = false
	for sid in d["ships"]:
		var s: Dictionary = d["ships"][sid]
		s["class"] = "warship"
		s["name_fa"] = ""
		s["equipment"] = {"foo": 1}
		s["crew_experience"] = 5.0
		d["ships"][sid] = s
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	check(FileAccess.file_exists(BACKUP_PATH) == false, "پشتیبان قبل از بارگذاری نیست")
	var loaded := SaveManager.load_state(TEST_PATH, BACKUP_PATH)
	check(loaded != null, "ذخیرهٔ قدیمی بارگذاری شد")
	if loaded == null:
		_cleanup()
		return
	var sid0 := loaded.active_ship_id
	check(str(loaded.ships[sid0]["class"]) == "ship_steamboat", "کشتی قدیمی به شناسهٔ جدید منتقل شد")
	check_near(float(loaded.ships[sid0]["equipment"].get("foo", 0)), 1.0, 0.001, "تجهیزات حفظ شد")
	check_near(float(loaded.ships[sid0]["crew_experience"]), 5.0, 0.001, "پیشرفت حفظ شد")
	check(FileAccess.file_exists(BACKUP_PATH), "پشتیبان گرفته شد")
	_cleanup()

func test_old_save_migration_is_idempotent() -> void:
	_cleanup()
	var gs := GameState.new_game()
	var d: Dictionary = gs.to_dict()
	d["version"] = 1
	d["ships_migrated"] = false
	for sid in d["ships"]:
		var s: Dictionary = d["ships"][sid]
		s["class"] = "warship"
		d["ships"][sid] = s
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	var first := SaveManager.load_state(TEST_PATH, BACKUP_PATH)
	check(first != null, "بار اول")
	var second := SaveManager.load_state(TEST_PATH, BACKUP_PATH)
	check(second != null, "بار دوم بدون خرابی")
	if second != null:
		var sid0 := second.active_ship_id
		check(str(second.ships[sid0]["class"]) == "ship_steamboat", "شناسه پس از بار دوم همچنان جدید است")
	_cleanup()