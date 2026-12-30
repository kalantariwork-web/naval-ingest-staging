extends NavTestCase
## مرحلهٔ ۱ ناوگان: مهاجرت ذخیره‌ها، ناوگان پنج‌گانه، ترتیب قدرت، آیکون‌ها و اتصال سلاح‌ها.

const TEST_PATH := "user://test_fleet_save.json"
const BACKUP_PATH := "user://test_fleet_save.backup.json"


func _cleanup() -> void:
	for p in [TEST_PATH, BACKUP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _legacy_v1_save() -> Dictionary:
	# ذخیرهٔ نسخهٔ ۱ با هر سه شناسهٔ قدیمی و پیشرفت‌های کامل
	return {
		"version": 1,
		"player": {"id": "player_test", "name_fa": "ناخدا", "harbor_id": "harbor_test", "xp": 340, "missions_completed": 7},
		"harbor": {
			"id": "harbor_test", "name_fa": "بندر", "level": 3, "xp": 210,
			"stock": {"coin": 1234, "wood": 56, "iron": 22, "sulfur": 11, "crystal": 4},
		},
		"ships": {
			"shp_old_war": {
				"id": "shp_old_war", "class": "warship", "name_fa": "کشتی جنگی",
				"components": {"hull": 2100.0, "sail": 700.0, "mast": 500.0, "rudder": 380.0, "deck": 640.0, "magazine": 420.0},
				"upgrade": 1.25, "load": {"food": 12, "water": 9},
			},
			"shp_old_mer": {
				"id": "shp_old_mer", "class": "merchant", "name_fa": "کشتی تجاری",
				"components": {"hull": 1500.0, "sail": 620.0, "mast": 410.0, "rudder": 300.0, "deck": 520.0, "magazine": 360.0},
				"upgrade": 1.5, "load": {"food": 18, "water": 14},
			},
			"shp_old_light": {
				"id": "shp_old_light", "class": "light", "name_fa": "کشتی سبک",
				"components": {"hull": 520.0, "sail": 310.0, "mast": 260.0, "rudder": 180.0, "deck": 330.0, "magazine": 210.0},
				"upgrade": 1.1, "load": {"food": 6, "water": 5},
			},
		},
		"ship_order": ["shp_old_light", "shp_old_war", "shp_old_mer"],
		"active_ship_id": "shp_old_war",
		"reward_transactions": [{"id": "txn_1", "mission_id": "msn_calm_coast", "coin": 50, "items": {"wood": 10}}],
	}


func test_migration_maps_legacy_ids_and_keeps_everything() -> void:
	var old_save := _legacy_v1_save()
	var m := GameState.migrate_save_dict(old_save)
	var d: Dictionary = m["dict"]
	check_eq(int(d["version"]), GameState.SAVE_VERSION, "نسخهٔ ذخیره بالا رفت")
	check_eq(GameState.SAVE_VERSION, 2, "نسخهٔ ذخیره ۲ است")
	check(bool(d.get("ships_migrated", false)), "علامت انجام مهاجرت ثبت شد")
	var ships: Dictionary = d["ships"]
	check_eq(str(ships["shp_old_war"]["class"]), "ship_steamboat", "warship → ship_steamboat")
	check_eq(str(ships["shp_old_mer"]["class"]), "ship_catapult", "merchant → ship_catapult")
	check_eq(str(ships["shp_old_light"]["class"]), "ship_ram", "light → ship_ram")
	check_eq(str(ships["shp_old_war"]["name_fa"]), "کشتی بخار", "نام فارسی ردهٔ جدید")
	check_eq(str(ships["shp_old_light"]["name_fa"]), "کشتی دژکوب", "نام فارسی دژکوب")
	# پیشرفت‌ها: ارتقا، بار، اجزا (زیر سقف ردهٔ جدید)
	check_near(float(ships["shp_old_war"]["upgrade"]), 1.25, 0.0001, "ارتقای کشتی جنگی حفظ شد")
	check_near(float(ships["shp_old_mer"]["upgrade"]), 1.5, 0.0001, "ارتقای کشتی تجاری حفظ شد")
	check_near(float(ships["shp_old_light"]["upgrade"]), 1.1, 0.0001, "ارتقای کشتی سبک حفظ شد")
	check_eq(int(ships["shp_old_war"]["load"]["food"]), 12, "آذوقه کشتی جنگی حفظ شد")
	check_eq(int(ships["shp_old_mer"]["load"]["water"]), 14, "آب کشتی تجاری حفظ شد")
	check_eq(int(ships["shp_old_light"]["load"]["food"]), 6, "آذوقه کشتی سبک حفظ شد")
	check_near(float(ships["shp_old_war"]["components"]["hull"]), 2100.0, 0.001, "جان بدنه کشتی جنگی حفظ شد")
	check_near(float(ships["shp_old_mer"]["components"]["hull"]), 1500.0, 0.001, "جان بدنه کشتی تجاری حفظ شد")
	check_near(float(ships["shp_old_light"]["components"]["sail"]), 310.0, 0.001, "بادبان کشتی سبک حفظ شد")
	check_near(float(ships["shp_old_light"]["components"]["magazine"]), 210.0, 0.001, "انبار مهمات کشتی سبک حفظ شد")
	# منابع، تجربه و تراکنش‌ها
	check_eq(int(d["harbor"]["stock"]["coin"]), 1234, "سکه حفظ شد")
	check_eq(int(d["harbor"]["stock"]["wood"]), 56, "چوب حفظ شد")
	check_eq(int(d["harbor"]["level"]), 3, "سطح بندر حفظ شد")
	check_eq(int(d["player"]["xp"]), 340, "تجربه بازیکن حفظ شد")
	check_eq(int(d["player"]["missions_completed"]), 7, "تعداد سفرها حفظ شد")
	check_eq(d["reward_transactions"].size(), 1, "تراکنش‌ها حفظ شدند")
	check_eq(str(d["reward_transactions"][0]["id"]), "txn_1", "شناسه تراکنش حفظ شد")
	check_eq(str(d["active_ship_id"]), "shp_old_war", "کشتی فعال حفظ شد")
	check_eq(d["ship_order"], ["shp_old_war", "shp_old_mer", "shp_old_light"], "ترتیب کشتی‌ها بر اساس قدرت")
	check_eq((m["report"] as Array).size(), 3, "گزارش سه تبدیل")
	# بارگذاری از دیکشنری مهاجرت‌یافته
	var gs := GameState.from_dict(d)
	check_eq(gs.ship_ids().size(), 3, "هر سه کشتی در بازی هستند")
	check_eq(int(gs.ships["shp_old_war"]["load"]["water"]), 9, "آب کشتی پس از from_dict حفظ شد")
	check_near(gs.max_component_hp(str(gs.ships["shp_old_war"]["class"]), "hull"), 4000.0, 0.001, "سقف جان ردهٔ جدید")
	check_eq(gs.ship_crew("shp_old_war"), 36, "خدمهٔ ردهٔ جدید")


func test_migration_is_idempotent() -> void:
	var first := GameState.migrate_save_dict(_legacy_v1_save())
	var second := GameState.migrate_save_dict(first["dict"])
	check(not bool(second["changed"]), "اجرای دوباره چیزی را عوض نمی‌کند")
	check_eq(second["dict"]["ships"], first["dict"]["ships"], "کشتی‌ها پس از اجرای دوم یکسان‌اند")
	check_eq(second["dict"]["ship_order"], first["dict"]["ship_order"], "ترتیب یکسان است")
	check_eq(int(second["dict"]["version"]), GameState.SAVE_VERSION, "نسخه ثابت می‌ماند")
	check_eq((second["report"] as Array).size(), (first["report"] as Array).size(), "گزارش تکراری اضافه نمی‌شود")
	# اجرای سوم روی ذخیرهٔ جدیدِ بازی هم بی‌اثر است
	var gs := GameState.new_game()
	var fresh := gs.to_dict()
	var third := GameState.migrate_save_dict(fresh)
	check(not bool(third["changed"]), "ذخیرهٔ جدید نیازی به مهاجرت ندارد")
	check_eq(third["dict"]["ships"], fresh["ships"], "کشتی‌های ذخیرهٔ جدید دست‌نخورده")


func test_unknown_ship_id_is_reported_and_kept_safe() -> void:
	var save := _legacy_v1_save()
	save["ships"]["shp_ghost"] = {
		"id": "shp_ghost", "class": "mystery_frigate", "name_fa": "کشتی ناشناخته",
		"components": {"hull": 100.0, "sail": 50.0}, "upgrade": 1.0,
	}
	var m := GameState.migrate_save_dict(save)
	var d: Dictionary = m["dict"]
	check(d["ships"].has("shp_ghost"), "کشتی ناشناخته ناپدید نشد")
	check_eq(str(d["ships"]["shp_ghost"]["class"]), "ship_steamboat", "ناشناخته به ردهٔ امن بخار رفت")
	check(str(d["ships"]["shp_ghost"]["class"]) != "ship_ram", "ناشناخته به دژکوب نیفتاد")
	check_near(float(d["ships"]["shp_ghost"]["components"]["hull"]), 100.0, 0.001, "اجزای کشتی ناشناخته حفظ شد")
	var found := false
	for r in m["report"]:
		if str(r).contains("unknown:shp_ghost:mystery_frigate"):
			found = true
	check(found, "شناسهٔ ناشناخته در گزارش ثبت شد")
	# create_player هم با شناسهٔ ناشناخته امن است
	var sim := ShipSim.create_player("mystery_frigate")
	check_eq(sim.ship_class, "ship_steamboat", "ساخت مستقیم با شناسهٔ ناشناخته → fallback")


func test_save_manager_migrates_legacy_file_with_backup() -> void:
	_cleanup()
	var old_save := _legacy_v1_save()
	var old_text := JSON.stringify(old_save)
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string(old_text)
	f.close()
	check_eq(SaveManager.backup_path(TEST_PATH), BACKUP_PATH, "مسیر پشتیبان")
	var gs := SaveManager.load_state(TEST_PATH)
	check(gs != null, "ذخیرهٔ قدیمی بارگذاری شد")
	if gs == null:
		return
	check(FileAccess.file_exists(BACKUP_PATH), "پشتیبان پیش از مهاجرت ساخته شد")
	var bf := FileAccess.open(BACKUP_PATH, FileAccess.READ)
	check_eq(bf.get_as_text(), old_text, "محتوای پشتیبان همان ذخیرهٔ قدیمی است")
	bf.close()
	check_eq(str(gs.ships["shp_old_war"]["class"]), "ship_steamboat", "کشتی بخار")
	check_eq(str(gs.ships["shp_old_mer"]["class"]), "ship_catapult", "کشتی منجنیق")
	check_eq(str(gs.ships["shp_old_light"]["class"]), "ship_ram", "کشتی دژکوب")
	check_eq(gs.harbor.get_amount("coin"), 1234, "سکه در بازی حفظ شد")
	check_eq(int(gs.ships["shp_old_war"]["load"]["food"]), 12, "آذوقه در بازی حفظ شد")
	# فایل روی دیسک با نسخهٔ جدید بازنویسی شد و علامت مهاجرت دارد
	var rf := FileAccess.open(TEST_PATH, FileAccess.READ)
	var written: Dictionary = JSON.parse_string(rf.get_as_text())
	rf.close()
	check_eq(int(written.get("version", 0)), GameState.SAVE_VERSION, "فایل با نسخهٔ جدید نوشته شد")
	check(bool(written.get("ships_migrated", false)), "علامت مهاجرت در فایل جدید")
	# بار دوم: بدون مهاجرت دوباره، همان نتیجه؛ پشتیبان دست‌نخورده
	var gs2 := SaveManager.load_state(TEST_PATH)
	check(gs2 != null, "بارگذاری دوم")
	if gs2 != null:
		check_eq(str(gs2.ships["shp_old_mer"]["class"]), "ship_catapult", "نتیجهٔ بار دوم یکسان")
		check_eq(gs2.harbor.get_amount("wood"), 56, "منابع در بار دوم حفظ شد")
	var bf2 := FileAccess.open(BACKUP_PATH, FileAccess.READ)
	check_eq(bf2.get_as_text(), old_text, "پشتیبان در بار دوم بازنویسی نشد")
	bf2.close()
	_cleanup()


func test_half_migrated_file_continues_without_damage() -> void:
	_cleanup()
	# شبیه‌سازی مهاجرت نیمه‌کاره: نسخه ۲ ولی یک کشتی هنوز شناسهٔ قدیمی دارد
	var half := _legacy_v1_save()
	half["version"] = 2
	half["ships_migrated"] = true
	half["ships"]["shp_old_light"]["class"] = "light"
	half["ships"]["shp_old_war"]["class"] = "warship"
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(half))
	f.close()
	var gs := SaveManager.load_state(TEST_PATH)
	check(gs != null, "فایل نیمه‌مهاجرت‌شده بارگذاری شد")
	if gs == null:
		return
	check_eq(str(gs.ships["shp_old_war"]["class"]), "ship_steamboat", "شناسهٔ باقی‌مانده تکمیل شد")
	check_eq(str(gs.ships["shp_old_light"]["class"]), "ship_ram", "دژکوب تکمیل شد")
	check_eq(gs.ship_ids().size(), 3, "هیچ کشتی‌ای گم نشد")
	# فایل نسخهٔ ۲ بدون علامت مهاجرت هم دوباره امن مهاجرت می‌شود
	_cleanup()
	var unflagged := _legacy_v1_save()
	unflagged["version"] = 2
	f = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(unflagged))
	f.close()
	var gs3 := SaveManager.load_state(TEST_PATH)
	check(gs3 != null, "فایل بدون علامت مهاجرت بارگذاری شد")
	if gs3 != null:
		check_eq(str(gs3.ships["shp_old_mer"]["class"]), "ship_catapult", "تبدیل انجام شد")
		check_eq(gs3.harbor.get_amount("coin"), 1234, "منابع حفظ شد")
	_cleanup()


func test_new_game_has_five_player_ships_in_power_order() -> void:
	var gs := GameState.new_game()
	check_eq(gs.ship_ids().size(), 5, "پنج کشتی بازیکن ساخته می‌شوند")
	var expected := ["ship_steamboat", "ship_ballista", "ship_catapult", "ship_rocketship", "ship_ram"]
	for i in expected.size():
		var sid: String = gs.ship_ids()[i]
		check_eq(str(gs.ships[sid]["class"]), expected[i], "کشتی شماره %d ترتیب قدرت" % (i + 1))
	for cls in expected:
		var sim := ShipSim.create_player(cls)
		check_eq(sim.ship_class, cls, "ساخت %s" % cls)
		check_eq(sim.name_fa, str(GameData.SHIPS[cls]["name_fa"]), "نام %s" % cls)
		check_near(float(sim.comp_hp["hull"]), float(GameData.SHIPS[cls]["hull_hp"]), 0.001, "جان %s" % cls)
	for sid in gs.ship_ids():
		check(str(gs.ships[sid]["class"]) != "merchant", "کشتی تجاری در فهرست بازیکن نیست")
		check(GameData.SHIPS.has(str(gs.ships[sid]["class"])), "شناسهٔ بازیکن معتبر است")
	# ذخیره و بارگذاری ناوگان جدید
	var d := gs.to_dict()
	var loaded := GameState.from_dict(d)
	check_eq(loaded.ship_ids(), gs.ship_ids(), "ترتیب کشتی‌ها پس از ذخیره/بارگذاری")
	var ships_migrated_2 := GameState.migrate_save_dict(d)
	check(not bool(ships_migrated_2["changed"]), "ذخیرهٔ جدید idempotent است")


func test_ship_icons_exist_load_and_are_256() -> void:
	for cls in GameData.SHIP_ORDER:
		var path := ShipIcons.icon_path(cls)
		check_eq(path, "res://assets/icons/ships/%s.png" % cls, "مسیر آیکون %s" % cls)
		check(FileAccess.file_exists(path), "فایل آیکون %s هست" % cls)
		var img := Image.new()
		check_eq(img.load(ProjectSettings.globalize_path(path)), OK, "تصویر %s خوانده شد" % cls)
		check_eq(img.get_width(), 256, "عرض ۲۵۶ %s" % cls)
		check_eq(img.get_height(), 256, "ارتفاع ۲۵۶ %s" % cls)
		check(ShipIcons.has_icon(cls), "آیکون %s برای Godot لود شد" % cls)
		var rect := ShipIcons.icon_rect(cls, 80.0)
		check_eq(rect.name, "Icon", "نام کنترل آیکون")
		check(rect.texture != null, "کنترل آیکون %s بافت دارد" % cls)
		check_near(rect.custom_minimum_size.x, 80.0, 0.001, "اندازه آیکون")
	# کشتی تجاری بی‌طرف هم آیکون دارد
	check(ShipIcons.has_icon("merchant_transport"), "آیکون کشتی تجاری بی‌طرف لود شد")


func test_weapons_wired_to_ships() -> void:
	var steam := ShipSim.create_player("ship_steamboat")
	check_eq(steam.weapons[0]["key"], "steam_cannon", "سلاح اصلی بخار")
	check_near(float(steam.weapons[0]["damage"]), 500.0, 0.001, "آسیب توپ بخار")
	var ballista := ShipSim.create_player("ship_ballista")
	check_eq(ballista.weapons[0]["key"], "naval_ballista", "سلاح اصلی بالستیک")
	check_near(float(ballista.weapons[0]["damage"]), 380.0, 0.001, "آسیب بالستیک")
	check((ballista.weapons[0]["component_weights"] as Dictionary).get("mast", 0) > 0, "وزن اجزای بالستیک به شبیه‌ساز رسید")
	var catapult := ShipSim.create_player("ship_catapult")
	check_eq(catapult.weapons[0]["key"], "catapult", "سلاح اصلی منجنیق")
	check_near(float(catapult.weapons[0]["damage"]), 280.0, 0.001, "آسیب منجنیق")
	check(float(catapult.weapons[0]["splash_radius"]) > 0.0, "شعاع محدوده‌ای منجنیق")
	check(float(catapult.weapons[0]["burn_chance"]) > 0.0, "آتش‌زایی منجنیق")
	var rocket := ShipSim.create_player("ship_rocketship")
	check_eq(rocket.weapons[0]["key"], "rocket_rack", "سلاح اصلی راکتی")
	check_eq(int(rocket.weapons[0]["salvo"]), 4, "رگبار چهارتایی راکت")
	check_near(float(rocket.weapons[0]["damage"]), 60.0, 0.001, "آسیب هر راکت")
	var ram := ShipSim.create_player("ship_ram")
	check(ram.weapons.is_empty(), "دژکوب سلاح شلیک ندارد")
	check_near(ram.ram_damage, 1200.0, 0.001, "آسیب دژکوب در شبیه‌ساز")
	check_near(ram.ram_side_mult, float(GameData.SHIPS["ship_ram"]["ram_side_mult"]), 0.0001, "ضریب پهلو در شبیه‌ساز")
	check(ram.ram_self_damage > 0.0, "آسیب خودی دژکوب")
	# رگبار راکتی واقعاً چهار شات در یک نوبت می‌سازد (با هدف در برد)
	var target := ShipSim.create_enemy("archer_boat")
	target.pos = Vector2(30.0, 0.0)
	target.speed_kn = 0.0
	rocket.pos = Vector2.ZERO
	rocket.heading = 0.0
	rocket.target = target
	rocket.cooldowns[0] = 0.0
	rocket.cooldowns[1] = 99.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var shots := rocket.tick_weapons(0.05, "calm", rng)
	check_eq(shots.size(), 4, "یک نوبت شلیک راکتی = چهار پرتابه")
	for s in shots:
		check_eq(str(s["weapon_key"]), "rocket_rack", "پرتابه از رگبار راکت")
		check_eq(int(s["salvo_size"]), 4, "اندازهٔ رگبار")
	# دژکوب: زاویهٔ جلو آسیب کامل، پهلو آسیب کمتر
	var head_on := VoyageSession.new()
	var front := head_on._ram_collision_damage(ram, Vector2.RIGHT)
	check_near(float(front["damage"]), 1200.0, 0.001, "برخورد مستقیم از جلو ۱۲۰۰")
	check(bool(front["front"]), "زاویهٔ جلو تشخیص داده شد")
	var side := head_on._ram_collision_damage(ram, Vector2.UP)
	check(float(side["damage"]) < 200.0, "برخورد از پهلو خیلی کمتر")
	check(not bool(side["front"]), "برخورد پهلو جلو نیست")
	var steam_ram := head_on._ram_collision_damage(steam, Vector2.RIGHT)
	check_near(float(steam_ram["damage"]), 0.0, 0.001, "کشتی غیردژکوب آسیب برخوردی ندارد")
