extends NavTestCase
## ذخیره و بازیابی محلی (user://) و پایداری شناسه‌ها.

const TEST_PATH := "user://test_naval_save.json"


func _cleanup() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_save_and_load_roundtrip() -> void:
	_cleanup()
	var gs := GameState.new_game()
	gs.harbor.add("wood", 50)
	var sid := gs.active_ship_id
	gs.ships[sid]["components"]["hull"] = 640.0
	gs.player["xp"] = 120
	gs.load_supplies(sid, "msn_calm_coast")
	gs.apply_voyage_result("msn_calm_coast", sid, {"outcome": "victory", "elapsed_minutes": 20.0, "storm": false, "long_rowing": false, "end_components": gs.ships[sid]["components"].duplicate()})
	var expected_ids := gs.ship_ids()
	var expected_total := {}
	for r in GameData.RESOURCES:
		expected_total[r] = gs.harbor.get_amount(str(r))
	check(SaveManager.save_state(gs, TEST_PATH), "ذخیره موفق")
	check(SaveManager.has_save(TEST_PATH), "فایل ذخیره ساخته شد")
	var loaded := SaveManager.load_state(TEST_PATH)
	check(loaded != null, "بازیابی موفق")
	if loaded == null:
		return
	check_eq(loaded.player["id"], gs.player["id"], "شناسه بازیکن")
	check_eq(loaded.harbor.id, gs.harbor.id, "شناسه بندر")
	check_eq(loaded.harbor.level, gs.harbor.level, "سطح بندر")
	check_eq(int(loaded.player["xp"]), 160, "تجربه (۱۲۰ + ۴۰ تجربه مأموریت)")
	check_eq(int(loaded.player["missions_completed"]), 1, "سفرهای موفق")
	check_eq(loaded.ship_ids(), expected_ids, "شناسه و ترتیب کشتی‌ها")
	for r in GameData.RESOURCES:
		check_eq(loaded.harbor.get_amount(str(r)), int(expected_total[r]), "موجودی انبار: %s" % str(r))
	for s in expected_ids:
		check_eq(str(loaded.ships[s]["class"]), str(gs.ships[s]["class"]), "نوع کشتی %s" % str(s))
		for c in GameData.COMPONENTS:
			check_near(float(loaded.ships[s]["components"][c]), float(gs.ships[s]["components"][c]), 0.001, "جان جزء %s کشتی %s" % [str(c), str(s)])
	check_eq(loaded.reward_transactions.size(), 1, "تراکنش غنیمت حفظ شد")
	check_eq(str(loaded.reward_transactions[0]["id"]), str(gs.reward_transactions[0]["id"]), "شناسه تراکنش")
	check_eq(loaded.active_ship_id, gs.active_ship_id, "کشتی انتخاب‌شده")
	check_eq(loaded.current_mission_id, "", "سفر نیمه‌کاره ذخیره نمی‌شود")
	check_eq(int(loaded.ships[sid]["load"]["food"]), 0, "بار سفر پس از پایان خالی است")
	_cleanup()


func test_load_missing_or_corrupt_returns_null() -> void:
	_cleanup()
	check(SaveManager.load_state(TEST_PATH) == null, "فایل ناموجود: null")
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("{ not valid json")
	f.close()
	check(SaveManager.load_state(TEST_PATH) == null, "فایل خراب: null")
	f = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 999, "player": {}}))
	f.close()
	check(SaveManager.load_state(TEST_PATH) == null, "نسخه ناسازگار: null")
	_cleanup()


func test_save_keeps_ids_stable_across_load() -> void:
	_cleanup()
	var gs := GameState.new_game()
	var player_before: String = str(gs.player["id"])
	var harbor_before: String = gs.harbor.id
	SaveManager.save_state(gs, TEST_PATH)
	var loaded := SaveManager.load_state(TEST_PATH)
	check(loaded != null, "بازیابی")
	if loaded == null:
		return
	check_eq(str(loaded.player["id"]), player_before, "شناسه بازیکن تغییر نکرد")
	check_eq(loaded.harbor.id, harbor_before, "شناسه بندر تغییر نکرد")
	check_eq(str(loaded.player["harbor_id"]), harbor_before, "بندر بازیکن حفظ شد")
	for s in gs.ships:
		check(loaded.ships.has(str(s)), "کشتی با همان شناسه بازیابی شد")
		check(str(s).begins_with("shp_"), "شناسه کشتی پیشوند shp_ دارد")
	SaveManager.save_state(loaded, TEST_PATH)
	var loaded2 := SaveManager.load_state(TEST_PATH)
	check(loaded2 != null and loaded2.ship_ids() == gs.ship_ids(), "ذخیره دوباره شناسه‌ها را عوض نمی‌کند")
	_cleanup()


func test_default_save_path_is_user_dir() -> void:
	check(SaveManager.DEFAULT_PATH.begins_with("user://"), "مسیر پیش‌فرض در user:// است")
	check(SaveManager.DEFAULT_PATH.ends_with(".json"), "فایل JSON است")
