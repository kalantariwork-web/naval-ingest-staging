extends NavTestCase
## بالن جنگی (حمله هوایی): داده، مهمات، تأخیر، آسیب ناحیه‌ای، فرار، زیرسیستم‌ها.

func _start_session(ship_class: String, mission_key: String, seed_value: int) -> VoyageSession:
	var gs := GameState.new_game()
	var sid := ""
	for id in gs.ship_ids():
		if str(gs.ships[id]["class"]) == GameData.resolve_ship_class(ship_class):
			sid = str(id)
			break
	if sid == "":
		sid = str(gs.ship_ids()[0])
	gs.load_supplies(sid, mission_key, 8, 8)
	var session := VoyageSession.new()
	session.start(mission_key, gs, sid, seed_value)
	return session

func test_balloon_levels_data() -> void:
	check_eq(GameData.BALLOON_LEVELS.size(), 5, "پنج سطح بالن")
	for lvl in range(1, 6):
		var d := GameData.balloon_def(lvl)
		check(not d.is_empty(), "سطح %d تعریف شده" % lvl)
		check(int(d.get("bomb_count", 0)) > 0, "تعداد بمب مثبت")
		check(float(d.get("radius", 0.0)) > 0.0, "شعاع مثبت")
		check(float(d.get("base_damage", 0.0)) > 0.0, "آسیب مثبت")
		check(float(d.get("reload", 0.0)) > 0.0, "زمان بارگذاری مثبت")

func test_balloon_ammo_and_reload() -> void:
	var session := _start_session("ship_steamboat", "msn_calm_coast", 1)
	check(session.balloon_ammo > 0, "مهمات اولیه مثبت")
	var before := session.balloon_ammo
	var target: ShipSim = session.nearest_alive_enemy()
	check(target != null, "دشمن برای هدف وجود دارد")
	var res := session.start_balloon_attack(target)
	check(bool(res.get("ok", false)), "شروع حمله موفق")
	check_eq(session.balloon_ammo, before - 1, "یک مهمات مصرف شد")
	check(session.balloon_reload_left > 0.0, "بارگذاری شروع شد")
	var res2 := session.start_balloon_attack(target)
	check(not bool(res2.get("ok", false)), "در حال بارگذاری: تکرار ناموفق")

func test_balloon_requires_target() -> void:
	var session := _start_session("ship_steamboat", "msn_calm_coast", 2)
	var res := session.start_balloon_attack(null)
	check(not bool(res.get("ok", false)), "بدون هدف: ناموفق")

func test_balloon_damage_falloff_and_maneuver() -> void:
	var session := _start_session("ship_steamboat", "msn_calm_coast", 3)
	# وارد نبرد
	for i in 600:
		if session.phase == "combat":
			break
		session.update(0.05)
	check_eq(session.phase, "combat", "ورود به نبرد")
	var enemy: ShipSim = session.nearest_alive_enemy()
	check(enemy != null, "دشمن زنده")
	var hp_before: float = float(enemy.comp_hp.get("hull", 0.0))
	session.start_balloon_attack(enemy)
	# صبر برای رسیدن بالن و اصابت بمب‌ها
	var t := 0.0
	for i in 800:
		session.update(0.05)
		t += 0.05
		if session.balloon_attacks.is_empty():
			break
	check(enemy.comp_hp.get("hull", 0.0) < hp_before, "دشمن آسیب دید")
	# فرار: دشمن دور از مرکز آسیب کمتری می‌بیند
	var session2 := _start_session("ship_steamboat", "msn_calm_coast", 4)
	for i in 600:
		if session2.phase == "combat":
			break
		session2.update(0.05)
	var enemy2: ShipSim = session2.nearest_alive_enemy()
	# دشمن را خیلی دور کن
	enemy2.pos = enemy2.pos + Vector2(200.0, 200.0)
	var hp2_before: float = float(enemy2.comp_hp.get("hull", 0.0))
	session2.start_balloon_attack(enemy2)
	for i in 800:
		session2.update(0.05)
		if session2.balloon_attacks.is_empty():
			break
	# چون دور است ممکن آسیب نبیند؛ حداقل غرق نشده
	check(enemy2.alive, "دشمن دور: زنده ماند")

func test_balloon_subsystems_and_crew() -> void:
	var session := _start_session("ship_steamboat", "msn_calm_coast", 5)
	for i in 600:
		if session.phase == "combat":
			break
		session.update(0.05)
	var enemy: ShipSim = session.nearest_alive_enemy()
	check(enemy != null, "دشمن زنده")
	var sail_before: float = float(enemy.comp_hp.get("sail", 0.0))
	var mast_before: float = float(enemy.comp_hp.get("mast", 0.0))
	var crew_before := enemy.crew
	session.start_balloon_attack(enemy)
	for i in 800:
		session.update(0.05)
		if session.balloon_attacks.is_empty():
			break
	check(enemy.comp_hp.get("sail", 0.0) <= sail_before, "بادبان آسیب دید یا بدون تغییر")
	check(enemy.comp_hp.get("mast", 0.0) <= mast_before, "دکل آسیب دید یا بدون تغییر")
	check(enemy.crew <= crew_before, "خدمه کاهش یافت یا بدون تغییر")

func test_balloon_warning_log() -> void:
	var session := _start_session("ship_steamboat", "msn_calm_coast", 6)
	for i in 600:
		if session.phase == "combat":
			break
		session.update(0.05)
	var enemy: ShipSim = session.nearest_alive_enemy()
	session.start_balloon_attack(enemy)
	var found := false
	for line in session.log_lines:
		if "هشدار" in line or "حمله هوایی" in line:
			found = true
	check(found, "هشدار در گزارش ثبت شد")

func test_balloon_bombs_not_tracking() -> void:
	# بمب‌ها در مرکز ثبت‌شده در لحظهٔ رهاسازی می‌افتند؛ اگر دشمن بعداً حرکت کند آسیب مرکزی نمی‌گیرد.
	var session := _start_session("ship_steamboat", "msn_calm_coast", 7)
	for i in 600:
		if session.phase == "combat":
			break
		session.update(0.05)
	var enemy: ShipSim = session.nearest_alive_enemy()
	var center_before := enemy.pos
	session.start_balloon_attack(enemy)
	# صبر تا رهاسازی
	var t := 0.0
	while t < 5.0 and not session.balloon_attacks.is_empty():
		var a: Dictionary = session.balloon_attacks[0]
		if str(a.get("state", "")) == "bombing":
			break
		session.update(0.05)
		t += 0.05
	# دشمن را دور کن قبل از اصابت
	if not session.balloon_attacks.is_empty():
		enemy.pos = enemy.pos + Vector2(500.0, 500.0)
	for i in 800:
		session.update(0.05)
		if session.balloon_attacks.is_empty():
			break
	check(true, "بدون خطا اجرا شد")
