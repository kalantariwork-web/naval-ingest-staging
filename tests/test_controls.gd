extends NavTestCase
## کنترل‌ها و صفحهٔ جدید: دندهٔ عقب، بادبان پیوسته با جوی‌استیک، نمایش پر شدن توپ‌ها،
## مرز نقشه و چرخش آرام به داخل، خروج از سفر با قواعد رها شدن، چرخش فلش‌ها با دوربین،
## محدودهٔ تنگ دوربین و متن راهنما.


func _start_session(ship_class: String, mission_key: String, seed_value: int) -> VoyageSession:
	var gs := GameState.new_game()
	for sid in gs.ship_ids():
		if str(gs.ships[sid]["class"]) == GameData.resolve_ship_class(ship_class):
			gs.active_ship_id = str(sid)
			break
	var sid := gs.active_ship_id
	gs.load_supplies(sid, mission_key)
	var session := VoyageSession.new()
	session.start(mission_key, gs, sid, seed_value)
	return session


func test_reverse_gear_moves_slowly_backward() -> void:
	var sim := ShipSim.create_player("light")
	sim.throttle = 1.0
	var fwd := sim.target_speed_kn(0.0, 2.0, "clear")
	check(fwd > 0.0, "گاز جلو سرعت مثبت می‌دهد")
	sim.throttle = -1.0
	var rev := sim.target_speed_kn(0.0, 0.0, "clear")
	check(rev < 0.0, "جوی‌استیک پایین (throttle منفی) سرعت منفی یعنی عقب می‌دهد")
	check_near(rev, -sim.base_speed_kn * ShipSim.REVERSE_SPEED_FACTOR * sim.armor_speed_mult(), 0.001, "سرعت عقب ضریبی از سرعت پایه است")
	check(absf(rev) <= sim.base_speed_kn * 0.3, "سرعت عقب کم است (حداکثر ۳۰٪ سرعت پایه)")
	check(absf(rev) < fwd * 0.6, "سرعت عقب از سرعت جلو کمتر است")
	sim.throttle = -0.5
	var half_rev := sim.target_speed_kn(0.0, 0.0, "clear")
	check(half_rev < 0.0 and half_rev > rev, "نیمهٔ عقب بین توقف و عقب کامل است")
	sim.throttle = 0.0
	check_near(sim.target_speed_kn(0.0, 0.0, "clear"), 0.0, 0.0001, "throttle صفر هنوز توقف است")
	# حرکت واقعی: کشتی باید به عقب برود (سرعت منفی شود)
	sim.throttle = -1.0
	var x0 := sim.pos.x
	for i in 120:
		sim.update_movement(1.0 / 60.0, 0.0, 0.0, "clear", 0.0)
	check(sim.speed_kn < 0.0, "کشتی با دندهٔ عقب سرعت منفی پیدا می‌کند")
	check(sim.pos.x < x0, "کشتی واقعاً به عقب می‌رود (x کمتر از شروع)")


func test_sail_hoist_moves_sail_and_sets_speed() -> void:
	var sim := ShipSim.create_player("warship")
	sim.throttle = 1.0
	sim.set_sail_hoist(1.0)
	check_near(sim.sail_trim(), 1.0, 0.001, "بادبان پُر: ضریب ۱")
	check_eq(sim.sail_state, ShipSim.SAIL_FULL, "بادبان پُر حالت full")
	check(sim.sail_deployed, "بادبان پُر باز است")
	var v_full := sim.target_speed_kn(0.0, 0.0, "clear")
	sim.set_sail_hoist(0.5)
	check_near(sim.sail_trim(), 0.5, 0.001, "بادبان نیمه: مقدار پیوسته ۰٫۵")
	check_eq(sim.sail_state, ShipSim.SAIL_HALF, "مقدار ۰٫۵ حالت نیمه")
	var v_half := sim.target_speed_kn(0.0, 0.0, "clear")
	sim.set_sail_hoist(0.0)
	check_near(sim.sail_trim(), 0.0, 0.001, "بادبان جمع: صفر")
	check_eq(sim.sail_state, ShipSim.SAIL_FURLED, "مقدار ۰ حالت جمع")
	check(not sim.sail_deployed, "بادبان جمع بسته است")
	var v_furled := sim.target_speed_kn(0.0, 0.0, "clear")
	check(v_full > v_half and v_half > v_furled, "هرچه بادبان بالاتر، سرعت بیشتر")
	check_near(v_furled, 0.0, 0.001, "بادبان جمع بدون پارو سرعت صفر")
	sim.set_sail_hoist(0.2)
	check_near(sim.sail_trim(), 0.2, 0.001, "مقدار پیوستهٔ کم بین ۰ و ۱ نگه داشته می‌شود")
	check_eq(sim.sail_state, ShipSim.SAIL_FURLED, "زیر ۰٫۲۵ حالت جمع است")
	# هماهنگی با دکمهٔ چرخشی بادبان
	sim.set_sail_hoist(1.0)
	sim.cycle_sail()
	check_eq(sim.sail_state, ShipSim.SAIL_HALF, "چرخش دکمه: پُر → نیمه")
	check_near(sim.sail_hoist, 0.5, 0.001, "چرخش دکمه sail_hoist را هم‌گام می‌کند")
	sim.cycle_sail()
	check_eq(sim.sail_state, ShipSim.SAIL_FURLED, "چرخش دکمه: نیمه → جمع")
	check_near(sim.sail_hoist, 0.0, 0.001, "جمع: hoist صفر")
	sim.cycle_sail()
	check_eq(sim.sail_state, ShipSim.SAIL_FULL, "چرخش دکمه: جمع → پُر")
	sim.sail_deployed = false
	check_near(sim.sail_trim(), 0.0, 0.001, "sail_deployed=false بادبان را جمع می‌کند")


func test_weapon_reload_progress_reports_loading() -> void:
	var sim := ShipSim.create_player("warship")
	check(sim.weapons.size() >= 1, "کشتی جنگی دست‌کم یک سلاح دارد")
	var p0 := sim.weapon_reload_progress(0)
	check(not bool(p0["loading"]), "سلاح تازه‌آماده در حال پر کردن نیست")
	check_near(float(p0["ratio"]), 1.0, 0.001, "نوار آمادگی کامل است")
	var total := float(sim.weapons[0]["reload"]) * sim.weapon_performance_mult()
	check_near(float(p0["total"]), total, 0.001, "زمان کل بارگذاری")
	sim.cooldowns[0] = total * 0.5
	var p1 := sim.weapon_reload_progress(0)
	check(bool(p1["loading"]), "نیمهٔ بارگذاری: در حال پر کردن")
	check_near(float(p1["ratio"]), 0.5, 0.01, "نوار نیمه پر است")
	check_near(float(p1["left"]), total * 0.5, 0.01, "ثانیهٔ مانده درست است")
	sim.cooldowns[0] = total
	var p2 := sim.weapon_reload_progress(0)
	check(bool(p2["loading"]), "در آغاز بارگذاری در حال پر کردن است")
	check_near(float(p2["ratio"]), 0.0, 0.001, "نوار خالی است")
	var bad := sim.weapon_reload_progress(99)
	check(not bool(bad["loading"]), "شمارهٔ نامعتبر خطا نمی‌دهد")


func test_map_bounds_cover_obstacles_and_play_area() -> void:
	for mk in GameData.MISSION_ORDER:
		var m: Dictionary = GameData.MISSIONS[mk]
		var turn := Vector2(float(m["distance"]), 0.0)
		var b := WorldLayout.map_bounds(turn)
		check(b.size.x > 0.0 and b.size.y > 0.0, "مرز نقشه برای %s معتبر است" % mk)
		check(WorldLayout.in_map(turn, turn), "منطقهٔ نبرد %s داخل مرز است" % mk)
		check(WorldLayout.in_map(WorldLayout.ROUTE_ORIGIN, turn), "اسکله داخل مرز است")
		check(WorldLayout.in_map(turn + Vector2(VoyageSession.FLEE_RADIUS + 10.0, 0.0), turn), "نقطهٔ فرار %s داخل مرز است" % mk)
		check(WorldLayout.in_map(Vector2(40.0, 700.0), turn), "نقطهٔ تست فرار داخل مرز است")
		for o in WorldLayout.obstacles(turn):
			var op: Vector2 = o["pos"]
			var orad: float = float(o["radius"])
			check(b.grow(-orad).has_point(op), "مانع %s (%s) با شعاعش کامل داخل مرز نقشه است" % [str(o["kind"]), mk])


func test_edge_turns_ship_inward_and_blocks_exit() -> void:
	var session := _start_session("light", "msn_calm_coast", 7)
	var b := WorldLayout.map_bounds(session.turnaround)
	var min_x := b.position.x
	# کشتی نزدیک لبهٔ چپ، رو به بیرون (غرب)
	session.player.pos = Vector2(min_x + 12.0, 0.0)
	session.player.heading = PI
	session.player.speed_kn = 12.0
	session.player.throttle = 1.0
	session.player_turn_input = 0.0
	for i in 30:
		session.update(0.05)
		check(session.player.pos.x >= min_x, "کشتی از لبهٔ نقشه بیرون نرفت (گام %d)" % i)
	check(absf(wrapf(session.player.heading - PI, -PI, PI)) > 0.05, "نزدیک لبه کشتی خودکار به سمت داخل می‌چرخد")
	# بازیکن با تمام فرمان به بیرون می‌راند: باز هم از مرز بیرون نمی‌رود
	for i in 300:
		session.player_turn_input = 1.0
		session.update(0.05)
		if not WorldLayout.in_map(session.player.pos, session.turnaround):
			break
	check(WorldLayout.in_map(session.player.pos, session.turnaround), "حتی با فرمان به بیرون، کشتی داخل مرز نقشه می‌ماند")
	check(session.player.pos.x >= min_x, "مختصات x کشتی از مرز چپ کمتر نشد")
	# نزدیک لبه با فرمان صفر: کشتی باید به سمت داخل (شرق) بچرخد
	var s2 := _start_session("light", "msn_calm_coast", 8)
	s2.player.pos = Vector2(min_x + 6.0, 0.0)
	s2.player.heading = PI
	s2.player.speed_kn = 10.0
	s2.player.throttle = 1.0
	s2.player_turn_input = 0.0
	for i in 120:
		s2.update(0.05)
	check(cos(s2.player.heading) > -0.95, "کشتی آرام از حالت رو به بیرون به سمت داخل چرخید")
	check(s2.player.pos.x > min_x + 1.0, "کشتی از لبه فاصله گرفت و به داخل برگشت")


func test_abandon_voyage_applies_retreat_rules() -> void:
	var gs := GameState.new_game()
	var sid := gs.active_ship_id
	var mission_key := "msn_calm_coast"
	gs.load_supplies(sid, mission_key)
	var session := VoyageSession.new()
	session.start(mission_key, gs, sid, 11)
	for i in 40:
		session.update(0.05)
	var coin_before := gs.harbor.get_amount("coin")
	var xp_before := int(gs.player.get("xp", 0))
	check(not session.finished, "سفر هنوز تمام نشده است")
	session.abandon_voyage()
	check(session.finished, "خروج از سفر سفر را تمام می‌کند")
	check_eq(session.outcome, "retreat", "نتیجهٔ خروج «رها شدن» (retreat) است")
	check(not session.result.is_empty(), "نتیجهٔ سفر برای گزارش بندر ساخته شد")
	var report := gs.apply_voyage_result(mission_key, sid, session.result, session.result.get("end_components", {}))
	check_eq(str(report.get("outcome", "")), "retreat", "گزارش بندر retreat است")
	check_eq(int(report.get("coin_gained", 0)), 0, "خروج غنیمت سکه ندارد")
	check_eq(int(report.get("xp_gained", 0)), 0, "خروج تجربه ندارد")
	check(gs.harbor.get_amount("coin") == coin_before, "سکهٔ بندر تغییری نکرد")
	check_eq(int(gs.player.get("xp", 0)), xp_before, "تجربهٔ بازیکن تغییری نکرد")
	var cons: Dictionary = report.get("consumption", {})
	check(int(cons.get("food", 0)) > 0 and int(cons.get("water", 0)) > 0, "آذوقهٔ مصرف‌شده طبق قواعد رها شدن کم شد")
	var ret: Dictionary = report.get("supplies_returned", {})
	check(int(ret.get("food", 0)) > 0 and int(ret.get("water", 0)) > 0, "باقیماندهٔ آذوقه به انبار برگشت")
	# خروج دوباره بی‌اثر است
	var outcome_before := session.outcome
	session.abandon_voyage()
	check_eq(session.outcome, outcome_before, "خروج دوباره نتیجه را عوض نمی‌کند")


func test_arrow_rotation_to_follows_camera() -> void:
	var session := _start_session("light", "msn_calm_coast", 12)
	session.player.pos = Vector2.ZERO
	session.player.heading = 0.0
	# جلوی دوربین +X است: مقصد مستقیم جلو باید رو به بالا (۰) باشد
	check_near(session.arrow_rotation_to(Vector2(100.0, 0.0), 0.0), 0.0, 0.001, "فلش به سمت جلو رو به بالاست")
	# مقصد سمت راست (+Z وقتی جلو +X است) باید ۹۰ درجه بچرخد
	check_near(session.arrow_rotation_to(Vector2(0.0, 100.0), 0.0), PI * 0.5, 0.001, "فلش سمت راست ۹۰ درجه می‌چرخد")
	# با چرخش ۹۰ درجهٔ دوربین (جلو +Z)، شرق (+X) سمت چپ می‌شود
	check_near(session.arrow_rotation_to(Vector2(100.0, 0.0), PI * 0.5), -PI * 0.5, 0.001, "با چرخش دوربین جهت فلش درست می‌چرخد")
	# چرخش دوربین فقط فلش را می‌چرخاند، نه کشتی
	var h0 := session.player.heading
	session.arrow_rotation_to(Vector2(10.0, 30.0), 1.2)
	check_near(session.player.heading, h0, 0.0001, "محاسبهٔ فلش جهت کشتی را عوض نمی‌کند")
	# عقربهٔ مقصد از همین تابع استفاده می‌کند
	var nav := session.nav_destination()
	check_near(session.nav_arrow_rotation(0.7), session.arrow_rotation_to(nav["pos"], 0.7), 0.0001, "عقربهٔ مقصد با arrow_rotation_to یکی است")


func test_camera_elevation_range_is_tight() -> void:
	check(CameraOrbit.ELEVATION_MIN >= 0.25, "حد پایین دوربین بالاتر از حالت خیلی خوابیده است")
	check(CameraOrbit.ELEVATION_MAX <= 0.95, "حد بالای دوربین کمتر از حالت خیلی از بالا است")
	check(CameraOrbit.ELEVATION_MAX - CameraOrbit.ELEVATION_MIN <= 0.6, "محدودهٔ بالا/پایین دوربین تنگ است")
	var o := CameraOrbit.new()
	o.orbit(0.0, 100000.0, 0.45)
	check_near(o.elevation(0.45), CameraOrbit.ELEVATION_MAX, 0.0001, "کشیدن به بالا به سقف تنگ می‌رسد")
	o.orbit(0.0, -100000.0, 0.45)
	check_near(o.elevation(0.45), CameraOrbit.ELEVATION_MIN, 0.0001, "کشیدن به پایین به کف تنگ می‌رسد")


func test_help_text_mentions_new_controls() -> void:
	var text := "\n".join(HelpText.guide_lines(true, "هدف", "برد", "باخت"))
	check(text.contains("نیمهٔ چپ"), "راهنما نیمهٔ چپ را توضیح می‌دهد")
	check(text.contains("نیمهٔ راست"), "راهنما نیمهٔ راست را توضیح می‌دهد")
	check(text.contains("نشانگر"), "راهنما نشانگر را توضیح می‌دهد")
	check(text.contains("هدف بعدی"), "راهنما هدف بعدی را توضیح می‌دهد")
	check(text.contains("کوه"), "راهنما موانع/کوه را توضیح می‌دهد")
	check(not text.contains("شناور"), "متن قدیمی شناور حذف شده است")
	check(text.contains("دندهٔ عقب"), "راهنما دندهٔ عقب استیکر پایین را توضیح می‌دهد")
	check(text.contains("بالا") and text.contains("بادبان"), "راهنما بالا بردن بادبان با استیکر را توضیح می‌دهد")
	check(text.contains("خروج از سفر"), "راهنما دکمهٔ خروج از سفر را توضیح می‌دهد")
	check(text.contains("پر کردن دوبارهٔ توپ‌ها"), "راهنما نمایش پر شدن توپ‌ها را توضیح می‌دهد")
	check(text.contains("سبز") and text.contains("قرمز"), "راهنما دو فلش سبز و قرمز بالای کشتی را توضیح می‌دهد")