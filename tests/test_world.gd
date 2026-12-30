extends NavTestCase
## حالت بادبان (پُر/نیمه/جمع)، برخورد با اجسام روی آب و خشکی، رویداد شلیک و آسیب دوطرفه،
## هدف روشن مأموریت، ریز پاداش‌ها و محدود بودن گزارش نبرد.


func _state_with_ship(ship_class: String) -> GameState:
	var gs := GameState.new_game()
	for sid in gs.ship_ids():
		if str(gs.ships[sid]["class"]) == GameData.resolve_ship_class(ship_class):
			gs.active_ship_id = str(sid)
	return gs


func _start_session(ship_class: String, mission_key: String, seed_value: int) -> VoyageSession:
	var gs := _state_with_ship(ship_class)
	var sid := gs.active_ship_id
	gs.load_supplies(sid, mission_key)
	var session := VoyageSession.new()
	session.start(mission_key, gs, sid, seed_value)
	return session


func test_sail_states_cycle_and_propulsion() -> void:
	var sim := ShipSim.create_player("light")
	check_eq(sim.sail_state, "full", "بادبان در شروع پُر است")
	check(sim.sail_deployed, "سازگاری: پُر یعنی بادبان باز")
	check_near(sim.sail_trim(), 1.0, 0.0001, "ضریب بادبان پُر")
	var full := sim.propulsion(0.0, 0.8)
	check(full > 0.0, "بادبان پُر جلو می‌راند")
	check_eq(sim.cycle_sail(), "half", "چرخش: پُر → نیمه")
	check(sim.sail_deployed, "نیمه هم بادبان باز حساب می‌شود")
	check_near(sim.sail_trim(), 0.5, 0.0001, "ضریب بادبان نیمه")
	check_near(sim.propulsion(0.0, 0.8), full * 0.5, 0.0001, "بادبان نیمه نصف پُر سرعت می‌دهد")
	check_eq(sim.sail_state_name_fa(), "نیمه", "نام فارسی نیمه")
	check_eq(sim.cycle_sail(), "furled", "چرخش: نیمه → جمع")
	check(not sim.sail_deployed, "جمع یعنی بادبان بسته")
	check_near(sim.propulsion(0.0, 0.8), 0.0, 0.0001, "بادبان جمع سرعتی نمی‌دهد")
	sim.rowing = true
	check_near(sim.propulsion(0.0, 0.8), WindModel.oar_propulsion(), 0.0001, "با بادبان جمع، پارو حرکت می‌دهد")
	sim.rowing = false
	check_eq(sim.cycle_sail(), "full", "چرخش: جمع → پُر")
	sim.sail_deployed = false
	check_eq(sim.sail_state, "furled", "سازگاری sail_deployed=false")
	sim.sail_deployed = true
	check_eq(sim.sail_state, "full", "سازگاری sail_deployed=true")
	check_eq(sim.sail_state_name_fa(), "پُر", "نام فارسی پُر")
	# سرعت هدف با بادبان جمع و پاروی خاموش صفر است
	var stopped := ShipSim.create_player("light")
	stopped.sail_state = ShipSim.SAIL_FURLED
	check_near(stopped.target_speed_kn(0.0, 0.8, "clear"), 0.0, 0.0001, "کشتی با بادبان جمع می‌ایستد")


func test_world_layout_island_and_hill() -> void:
	var t := Vector2(500.0, 0.0)
	var ic := WorldLayout.island_center(t)
	var hc := WorldLayout.hill_center(t)
	check_near(WorldLayout.hill_base_y(), WorldLayout.ISLAND_TOP_Y, 0.0001, "پایه تپه دقیقاً روی سطح بالایی جزیره است")
	check((hc - ic).length() + WorldLayout.HILL_RADIUS <= WorldLayout.ISLAND_TOP_RADIUS + 0.001, "تپه کامل داخل سطح بالایی جزیره جا می‌شود (روی آب شناور نیست)")
	check_near((hc - ic).distance_to(Vector2.ZERO), WorldLayout.HILL_OFFSET.length(), 0.0001, "مرکز تپه با آفست مشخص")
	var obstacles := WorldLayout.obstacles(t)
	var has_island := false
	var has_dock := false
	for o in obstacles:
		var op: Vector2 = o["pos"]
		var orad: float = float(o["radius"])
		check(orad > 0.0, "شعاع مانع %s مثبت است" % str(o["kind"]))
		check(str(o["name_fa"]) != "", "نام مانع %s" % str(o["kind"]))
		if str(o["kind"]) == "island":
			has_island = true
			check_near(op.distance_to(t + WorldLayout.ISLAND_OFFSET), 0.0, 0.0001, "مرکز برخورد جزیره همان مرکز نمایش جزیره است")
		if str(o["kind"]) == "dock":
			has_dock = true
		# هیچ مانعی روی نقطه شروع کشتی نیست
		check(op.distance_to(WorldLayout.ROUTE_ORIGIN) > orad + 3.0, "مانع %s روی نقطه شروع کشتی نیست" % str(o["kind"]))
	check(has_island, "جزیره مانع برخورد دارد")
	check(has_dock, "اسکله مانع برخورد دارد")
	for mk in GameData.MISSION_ORDER:
		var turn := Vector2(float(GameData.MISSIONS[mk]["distance"]), 0.0)
		var obs2 := WorldLayout.obstacles(turn)
		for o in obs2:
			if str(o["kind"]) == "island":
				check_near((o["pos"] as Vector2).distance_to(turn + WorldLayout.ISLAND_OFFSET), 0.0, 0.0001, "جزیره مأموریت %s" % mk)


func test_ship_stops_and_takes_damage_on_island() -> void:
	var session := _start_session("light", "msn_calm_coast", 5)
	var sim := session.player
	var island_obs := {}
	for o in session.obstacles:
		if str(o["kind"]) == "island":
			island_obs = o
	check(not island_obs.is_empty(), "مانع جزیره در سفر ساخته شد")
	var ic: Vector2 = island_obs["pos"]
	var r: float = float(island_obs["radius"]) + sim.collision_radius()
	sim.pos = ic - Vector2(r - 1.0, 0.0)  # یک متر داخل مانع
	sim.heading = 0.0
	sim.speed_kn = 10.0
	var hull_before: float = float(sim.comp_hp["hull"])
	session.update(0.05)
	check(sim.pos.distance_to(ic) >= r - 0.01, "کشتی از داخل جزیره بیرون رانده شد و از آن رد نشد")
	check(float(sim.comp_hp["hull"]) < hull_before, "برخورد با جزیره به بدنه آسیب زد")
	check(sim.speed_kn < 10.0, "برخورد سرعت را کم کرد")
	check_eq(session.collisions_total, 1, "برخورد ثبت شد")
	var hull_after: float = float(sim.comp_hp["hull"])
	check(hull_before - hull_after >= ShipSim.COLLISION_DAMAGE_MIN - 0.001, "آسیب برخورد حداقل مقدار را دارد")
	session.update(0.05)
	check_near(float(sim.comp_hp["hull"]), hull_after, 0.001, "آسیب برخورد در فریم‌های بعد پشت سر هم تکرار نمی‌شود")
	check(session.pos_free(sim.pos), "کشتی در موقعیت آزاد است")


func test_ship_stops_on_dock_and_land() -> void:
	var session := _start_session("light", "msn_calm_coast", 5)
	var sim := session.player
	var dock_obs := {}
	for o in session.obstacles:
		if str(o["kind"]) == "dock":
			dock_obs = o
			break
	check(not dock_obs.is_empty(), "مانع اسکله وجود دارد")
	var dp: Vector2 = dock_obs["pos"]
	sim.pos = dp + Vector2(float(dock_obs["radius"]) * 0.4, 0.0)
	sim.heading = PI  # رو به اسکله (سمت -X)
	sim.speed_kn = 8.0
	var hull_before: float = float(sim.comp_hp["hull"])
	session.update(0.05)
	var min_d: float = float(dock_obs["radius"]) + sim.collision_radius()
	check(sim.pos.distance_to(dp) >= min_d - 0.01, "کشتی وارد اسکله نشد")
	check(float(sim.comp_hp["hull"]) < hull_before or session.collisions_total >= 1, "برخورد با اسکله اثر داشت")
	# مانع خشکی پشت اسکله
	var land_obs := {}
	for o in session.obstacles:
		if str(o["kind"]) == "land":
			land_obs = o
	check(not land_obs.is_empty(), "مانع خشکی وجود دارد")
	var lp: Vector2 = land_obs["pos"]
	sim.pos = lp + Vector2(float(land_obs["radius"]) - 0.5, 0.0)
	sim.collision_cooldown = 0.0
	sim.speed_kn = 8.0
	session.update(0.05)
	check(sim.pos.distance_to(lp) >= float(land_obs["radius"]) + sim.collision_radius() - 0.01, "کشتی از خشکی رد نشد")


func test_player_shots_hit_and_damage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# کشتی راکتی (رگبار ۴ راکت ۶۰ تایی) در برابر کشتی سنگین دزدان (جان ۲۰۰۰)
	var shooter := ShipSim.create_player("ship_rocketship")
	var target := ShipSim.create_enemy("heavy_pirate")
	shooter.pos = Vector2.ZERO
	shooter.heading = 0.0
	target.pos = Vector2(30.0, 0.0)
	target.speed_kn = 0.0
	shooter.target = target
	var comps_before := 0.0
	for c in ShipSim.COMPONENTS:
		comps_before += float(target.comp_hp[c])
	var fired := 0
	var hits := 0
	for i in 140:
		var shots := shooter.tick_weapons(0.2, "clear", rng)
		for s in shots:
			fired += 1
			if bool(s["hit"]):
				hits += 1
	check(fired >= 20, "شلیک‌های کافی انجام شد (%d)" % fired)
	check(hits > 0, "دست‌کم یک تیر در برد نزدیک به هدف خورد")
	check(float(hits) / float(fired) > 0.55, "نرخ اصابت نزدیک به دقت ۸۰٪ است (شد %s)" % str(float(hits) / float(fired)))
	var comps_after := 0.0
	for c in ShipSim.COMPONENTS:
		comps_after += float(target.comp_hp[c])
	check(comps_before - comps_after > 0.0, "اصابت‌ها واقعاً از جان دشمن کم کردند")
	check(target.alive, "دشمن هنوز زنده است (تست فقط چند ثانیه است)")


func test_session_emits_shot_events_both_sides() -> void:
	var session := _start_session("ship_rocketship", "msn_calm_coast", 42)
	session.phase = "combat"
	var e: ShipSim = session.enemies[0]
	e.pos = session.turnaround + Vector2(0.0, 30.0)
	session.player.pos = session.turnaround + Vector2(0.0, -20.0)
	session.player.heading = 0.0
	session.player.target = e
	var events := []
	session.shot_fired.connect(func(info: Dictionary) -> void: events.append(info))
	var total_before := 0.0
	for c in ShipSim.COMPONENTS:
		total_before += float(session.player.comp_hp[c]) + float(e.comp_hp[c])
	var enemy_fired := false
	var player_fired := false
	for i in 120:
		# نزدیک نگه داشتن دو کشتی تا در برد بمانند
		session.player.pos = session.turnaround + Vector2(0.0, -20.0)
		e.pos = session.turnaround + Vector2(0.0, 30.0)
		session.update(0.1)
		for info in events:
			if bool(info["is_player"]):
				player_fired = true
			else:
				enemy_fired = true
			check(info.has("from") and info.has("to"), "رویداد شلیک مبدأ و مقصد دارد")
			check((info["from"] as Vector2).distance_to(session.turnaround) < 400.0, "مبدأ شلیک معتبر است")
			check(info.has("weapon_key") and info.has("hit"), "اطلاعات سلاح و اصابت در رویداد هست")
	check(player_fired, "رویداد شلیک بازیکن صادر شد")
	check(enemy_fired, "دشمن هم هدف‌گیری و شلیک کرد")
	var total_after := 0.0
	for c in ShipSim.COMPONENTS:
		total_after += float(session.player.comp_hp[c]) + float(e.comp_hp[c])
	check(total_after < total_before, "شلیک‌های دو طرف واقعاً آسیب زدند")
	check(session.player_shots + session.enemy_shots == session.shots_fired_total, "شمارش شلیک‌ها سازگار است")


func test_enemy_retreat_is_temporary() -> void:
	var session := _start_session("light", "msn_calm_coast", 3)
	session.phase = "combat"
	var e: ShipSim = session.enemies[0]
	session.player.pos = session.turnaround + Vector2(0.0, -30.0)
	session.player.heading = PI * 0.5  # عمود بر مسیر تا دور نشود
	e.pos = session.turnaround + Vector2(300.0, 200.0)
	e.ai_retreating = true
	e.apply_damage_to("hull", e.max_component_hp("hull") * 0.9)
	var steps := int((VoyageSession.RETREAT_MAX_SECONDS + 0.5) / 0.1)
	for i in steps:
		session.player.pos = session.turnaround + Vector2(0.0, -30.0)
		session.update(0.1)
	check(not e.ai_retreating, "عقب‌نشینی دشمن بعد از مدت محدود تمام شد")
	check(e.retreat_cooldown > 0.0, "دشمن مدتی در حالت عقب‌نشینی نمی‌رود")
	check(e.ai_state != "retreat", "دشمن دوباره به نبرد برگشت (مأموریت قفل نمی‌شود)")
	check(e.alive, "دشمن زنده است")


func test_combat_flee_ends_even_with_enemy_near() -> void:
	var session := _start_session("light", "msn_calm_coast", 7)
	session.phase = "combat"
	session.player.target = session.enemies[0]
	session.player.pos = session.turnaround + Vector2(VoyageSession.FLEE_RADIUS + 10.0, 0.0)
	session.enemies[0].pos = session.player.pos + Vector2(50.0, 0.0)
	session.update(0.05)
	check_eq(session.phase, "returning", "دور شدن از میدان نبرد باعث بازگشت می‌شود حتی اگر دشمن نزدیک باشد")
	check(not session.combat_won, "بدون پیروزی")


func test_log_is_limited_to_three_lines_and_deduped() -> void:
	var session := _start_session("light", "msn_calm_coast", 1)
	check_eq(VoyageSession.MAX_LOG_LINES, 3, "گزارش فقط ۳ خط آخر را نگه می‌دارد")
	for i in 20:
		session._add_log("پیام تکراری")
	check_eq(session.log_lines.size(), 2, "پیام تکراری پشت سر هم یک خط می‌شود")
	check(session.log_lines[1].contains("×20"), "شمار تکرار کنار پیام نوشته می‌شود")
	for i in 10:
		session._add_log("پیام %d" % i)
	check_eq(session.log_lines.size(), VoyageSession.MAX_LOG_LINES, "فقط سه خط آخر می‌ماند")
	check_eq(session.log_lines[2], "پیام 9", "آخرین پیام نگه داشته شد")
	check_eq(session.log_lines[0], "پیام 7", "قدیمی‌ترها حذف شدند")


func test_missions_define_clear_goals() -> void:
	for mk in GameData.MISSION_ORDER:
		var m: Dictionary = GameData.MISSIONS[mk]
		check(str(m.get("goal_fa", "")) != "", "مأموریت %s هدف مشخص دارد" % mk)
		check(str(m.get("win_fa", "")).begins_with("پیروزی"), "شرط پیروزی مأموریت %s نوشته شده" % mk)
		check(str(m.get("lose_fa", "")).begins_with("باخت"), "شرط باخت مأموریت %s نوشته شده" % mk)
	var session := _start_session("light", "msn_calm_coast", 42)
	check_eq(session.mission_goal_text(), str(GameData.MISSIONS["msn_calm_coast"]["goal_fa"]), "متن هدف سفر از داده مأموریت")
	check_eq(session.enemies_remaining(), 1, "شمار دشمنان باقی‌مانده")
	check_eq(session.enemies_total(), 1, "شمار کل دشمنان")
	var session2 := _start_session("warship", "msn_pirate_ambush", 42)
	check_eq(session2.enemies_remaining(), 3, "سه دشمن در کمین دزدان")


func test_report_has_reward_breakdown() -> void:
	var gs := _state_with_ship("light")
	var sid := gs.active_ship_id
	gs.load_supplies(sid, "msn_calm_coast")
	var report := gs.apply_voyage_result("msn_calm_coast", sid, {
		"outcome": "victory", "elapsed_minutes": 20.0, "storm": false, "long_rowing": false, "end_components": {},
	})
	check_eq(int(report["xp_gained"]), 40, "تجربه به‌دست‌آمده در گزارش")
	check_eq(int(report["coin_gained"]), 160, "سکه به‌دست‌آمده در گزارش")
	check_eq(int(report["loot_stored"]["coin"]), 160, "سکه در غنیمت ذخیره‌شده")
	check(int(report["repair_cost"]) >= 0, "برآورد هزینه تعمیر در گزارش")
	# بازگشت بدون پیروزی: تجربه و سکه صفر
	gs.load_supplies(sid, "msn_calm_coast")
	var retreat := gs.apply_voyage_result("msn_calm_coast", sid, {
		"outcome": "retreat", "elapsed_minutes": 15.0, "storm": false, "long_rowing": false, "end_components": {},
	})
	check_eq(int(retreat["xp_gained"]), 0, "بدون پیروزی تجربه ندارد")
	check_eq(int(retreat["coin_gained"]), 0, "بدون پیروزی سکه ندارد")
	# غرق شدن: تجربه صفر، تعمیر لازم، بخشی از غنیمت از دست می‌رود
	gs.load_supplies(sid, "msn_calm_coast")
	var sunk := gs.apply_voyage_result("msn_calm_coast", sid, {
		"outcome": "sunk", "elapsed_minutes": 20.0, "storm": false, "long_rowing": false, "end_components": {"hull": 0.0},
	})
	check_eq(int(sunk["xp_gained"]), 0, "غرق شدن تجربه ندارد")
	check(int(sunk["repair_cost"]) > 0, "پس از غرق شدن کشتی به تعمیر نیاز دارد")
	check(int(sunk["loot_stored"]["coin"]) == 80, "نصف غنیمت در غرق شدن می‌ماند")
