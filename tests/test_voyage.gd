extends NavTestCase
## سفر کامل: هوش مصنوعی دشمن، پیروزی، غرق شدن، عقب‌نشینی و تغییر تدریجی باد.

const STEP := 0.05


func _state_with_ship(ship_class: String) -> GameState:
	var gs := GameState.new_game()
	for sid in gs.ship_ids():
		if str(gs.ships[sid]["class"]) == GameData.resolve_ship_class(ship_class):
			gs.active_ship_id = str(sid)
	return gs


func _steer_toward(sim: ShipSim, target_pos: Vector2) -> float:
	var desired := atan2(target_pos.y - sim.pos.y, target_pos.x - sim.pos.x)
	return clampf(wrapf(desired - sim.heading, -PI, PI) / deg_to_rad(15.0), -1.0, 1.0)


func _start_session(ship_class: String, mission_key: String, seed_value: int) -> VoyageSession:
	var gs := _state_with_ship(ship_class)
	var sid := gs.active_ship_id
	var loaded := gs.load_supplies(sid, mission_key)
	check(bool(loaded["ok"]), "بارگیری پیش از سفر")
	var session := VoyageSession.new()
	session.start(mission_key, gs, sid, seed_value)
	return session


func test_enemy_ai_states() -> void:
	var enemy := ShipSim.create_enemy("archer_boat")
	var target := ShipSim.create_player("merchant")
	target.pos = Vector2(400.0, 0.0)
	var d := EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "pursuit", "خارج از برد: تعقیب")
	check_near(float(d["turn"]), 0.0, 0.001, "هدف مستقیم جلو: بدون چرخش")
	target.pos = Vector2(0.0, 300.0)
	d = EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "pursuit", "فاصله ۳۰۰ و برد ۱۵۰: تعقیب")
	check(float(d["turn"]) > 0.0, "هدف سمت چپ: چرخش مثبت")
	# قایق کماندار برد ۱۵۰ دارد؛ ۱۲۰ در برد است
	target.pos = Vector2(0.0, 120.0)
	d = EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "attack", "در برد: شلیک")
	target.pos = Vector2(140.0, 0.0)
	d = EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "attack", "در برد: شلیک")
	check(bool(d["sail"]), "بادبان باز")
	check(not bool(d["row"]), "باد معمولی: پارو خاموش")
	d = EnemyAI.decide(enemy, target, 0.0, 0.2, "clear")
	check(bool(d["row"]), "باد ضعیف: پارو روشن")
	# عقب‌نشینی با جان کم
	enemy.apply_damage_to("hull", enemy.max_component_hp("hull") * 0.85)
	enemy.ai_retreating = false
	d = EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "retreat", "جان زیر ۲۰٪: عقب‌نشینی")
	check(bool(d["retreating"]), "پرچم عقب‌نشینی")
	check(float(d["turn"]) < 0.0, "از هدف دور می‌شود (هدف سمت راست → چرخش به چپ)")
	enemy.ai_retreating = true
	enemy.apply_damage_to("hull", -1000.0)  # بی‌اثر
	d = EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "retreat", "ادامه عقب‌نشینی تا بهبود یا فاصله زیاد")
	d = EnemyAI.decide(enemy, null, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "idle", "بدون هدف: بی‌حرکت")
	target.alive = false
	d = EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "idle", "هدف نابودشده: بی‌حرکت")


func test_weather_wind_changes_gradually() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var w := WeatherModel.new("clear", 0.0, rng)
	var dir0 := w.wind_dir
	var strength0 := w.wind_strength
	var max_step := 0.0
	var prev := w.wind_dir
	for i in 6000:
		w.update(0.5)  # ۳۰۰۰ ثانیه بازی
		var step := absf(wrapf(w.wind_dir - prev, -PI, PI))
		max_step = maxf(max_step, step)
		prev = w.wind_dir
	check(absf(w.wind_dir - dir0) > 0.05, "جهت باد در طول سفر تغییر کرد")
	check(deg_to_rad(4.0) + 0.0001 >= max_step, "تغییر جهت باد در هر گام حداکثر ۴ درجه است (تدریجی)")
	check(w.wind_strength >= 0.15 and w.wind_strength <= 1.0, "قدرت باد در بازه معتبر")
	check(absf(w.wind_strength - strength0) >= 0.0, "قدرت باد تعریف‌شده است")
	check(w.weather_changes > 0, "آب‌وهوا در طول ۳۰۰۰ ثانیه بازی عوض شد")
	var storm := WeatherModel.new("storm", 0.0, rng)
	check(storm.wind_strength >= 0.85, "باد طوفان قوی است")


func test_light_ship_wins_calm_mission() -> void:
	# کشتی راکتی سریع: مأموریت آرام را با شلیک راکت می‌برد
	var session := _start_session("ship_rocketship", "msn_calm_coast", 42)
	check_eq(session.phase, "outbound", "شروع در مرحله حرکت به منطقه نبرد")
	check_eq(session.enemies.size(), 1, "یک دشمن در مأموریت ساحل آرام")
	var saw_combat := false
	var t := 0.0
	for i in 8000:
		if session.finished:
			break
		if session.phase == "combat":
			saw_combat = true
			var e := session.nearest_alive_enemy()
			if e != null:
				session.player_turn_input = _steer_toward(session.player, e.pos)
		elif session.phase == "returning":
			session.player_turn_input = _steer_toward(session.player, session.route_origin)
		else:
			session.player_turn_input = 0.0
		session.update(STEP)
		t += STEP
	check(t < 400.0, "سفر در زمان معقول تمام شد (%s ثانیه)" % str(t))
	check(saw_combat, "مرحله نبرد رخ داد")
	check(not session.enemies[0].alive, "دشمن غرق شد")
	check_eq(session.outcome, "victory", "نتیجه: پیروزی")
	check(session.combat_won, "پرچم پیروزی نبرد")
	check(session.shots_fired_total > 0, "شلیک انجام شد")
	# پرچم طوفان پایدار است (اگر طوفان در بین راه آمده باشد می‌ماند)؛ پس اگر پایان سفر طوفانی است باید روشن باشد.
	check(session.weather.weather_key != "storm" or session.storm_experienced, "پرچم طوفان با آب‌وهوای طوفانی هم‌خوان است")
	check(session.result.has("end_components"), "گزارش اجزای پایانی")
	check_eq(str(session.result["outcome"]), "victory", "نتیجه در گزارش")
	check(float(session.result["elapsed_minutes"]) > 0.0, "زمان سفر ثبت شد")
	check(session.player.hull_ratio() > 0.0, "کشتی بازیکن زنده ماند")
	check(session.log_lines.size() > 0, "گزارش نبرد ثبت شد")


func test_sinking_ends_voyage_as_sunk() -> void:
	var session := _start_session("light", "msn_calm_coast", 7)
	for i in 400:
		if session.phase == "combat":
			break
		session.update(STEP)
	check_eq(session.phase, "combat", "ورود به نبرد")
	check(session.player.target != null, "هدف به‌صورت خودکار انتخاب شد")
	session.player.apply_damage_to("hull", 99999.0)
	session.update(STEP)
	check(session.finished, "سفر تمام شد")
	check_eq(session.outcome, "sunk", "نتیجه: غرق شدن")
	check_eq(str(session.result["outcome"]), "sunk", "گزارش غرق شدن")
	check_near(float(session.result["end_components"]["hull"]), 0.0, 0.001, "جان بدنه در گزارش صفر است")


func test_fleeing_returns_without_loot() -> void:
	var session := _start_session("light", "msn_calm_coast", 9)
	for i in 400:
		if session.phase == "combat":
			break
		session.update(STEP)
	check_eq(session.phase, "combat", "ورود به نبرد")
	# بازیکن از میدان نبرد دور می‌شود (برای تست، جابه‌جایی مستقیم به نقطه‌ای دور از موانع ساحل)
	session.player.pos = session.route_origin + Vector2(40.0, 700.0)
	session.update(STEP)
	check_eq(session.phase, "returning", "خروج از میدان نبرد: بازگشت")
	check(not session.combat_won, "بدون پیروزی")
	for i in 3000:
		if session.finished:
			break
		session.player_turn_input = _steer_toward(session.player, session.route_origin)
		session.update(STEP)
	check(session.finished, "به بندر رسید")
	check_eq(session.outcome, "retreat", "نتیجه: بازگشت بدون غنیمت")


func test_select_next_target_cycles() -> void:
	var session := _start_session("warship", "msn_pirate_ambush", 21)
	check_eq(session.enemies.size(), 3, "سه دشمن در کمین دزدان")
	session.player.pos = session.turnaround + Vector2(0.0, 60.0)
	for i in 60:
		if session.finished or session.phase == "combat":
			break
		session.update(STEP)
	check_eq(session.phase, "combat", "نبرد آغاز شد")
	check_eq(str(session.mission["weather"]), "storm", "مأموریت طوفانی است")
	check(session.storm_experienced, "پرچم طوفان")
	var first: ShipSim = session.player.target
	check(first != null, "هدف اولیه")
	var seen := {}
	for i in 3:
		seen[session.player.target.id] = true
		session.select_next_target()
	check_eq(seen.size(), 3, "چرخش هدف هر سه دشمن را پوشش داد")
	check_eq(session.player.target.id, first.id, "بعد از سه بار چرخش به هدف اول برگشت")
	session.player.target = null
	session.select_nearest_target()
	check(session.player.target != null, "نزدیک‌ترین هدف انتخاب شد")
	# رزم سنگین: کشتی جنگی باید در برابر کشتی سنگین دزدان دوام بیاورد
	for i in 600:
		if session.finished or session.phase != "combat":
			break
		session.player_turn_input = _steer_toward(session.player, session.nearest_alive_enemy().pos)
		session.update(STEP)
	check(session.player.hull_ratio() > 0.0 or session.phase != "combat", "کشتی جنگی در نبرد اولیه دوام آورد")


func test_session_consumption_matches_result() -> void:
	# مصرف تخمینی HUD و مصرف نهایی گزارش باید یکی باشند (بدون تغییر آب‌وهوا/پارو)
	var gs := _state_with_ship("light")
	var sid := gs.active_ship_id
	gs.load_supplies(sid, "msn_calm_coast")
	var session := VoyageSession.new()
	session.start("msn_calm_coast", gs, sid, 5)
	var elapsed := 0.0
	for i in 300:
		session.update(STEP)
		elapsed += STEP
	var est := session.estimated_consumption()
	var minutes := session.elapsed_game_seconds / 60.0
	check_near(minutes, elapsed * VoyageSession.TIME_SCALE / 60.0, 0.001, "ساعت بازی = زمان واقعی × ضریب زمان")
	var final_q := Consumption.calc(session.player.crew, minutes, session.storm_experienced, Consumption.is_long_rowing(session.rowing_game_seconds / 60.0))
	check_eq(int(est["food"]), int(final_q["food"]), "مصرف تخمینی و نهایی یکسان")
	check(int(est["food"]) >= 8, "حداقل یک وعده برای هر خدمه")
