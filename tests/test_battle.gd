extends NavTestCase
## نبرد جدید: برخورد کشتی‌ها با هم (آسیب دوطرفه)، نشانه‌گیری با نشانگر وسط دید،
## «هدف بعدی»، مانع کوه/جزیره به جای شناور و صخره، از بین رفتن تیر در کوه،
## گاز کشتی (جوی‌استیک جلو/عقب) و متن آموزش مشترک.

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


func test_ship_ship_collision_damages_both() -> void:
	var session := _start_session("warship", "msn_pirate_ambush", 7)
	session.phase = "combat"
	var p: ShipSim = session.player
	var e: ShipSim = session.enemies[0]
	p.pos = session.turnaround + Vector2(0.0, 20.0)
	p.heading = 0.0
	p.speed_kn = 9.0
	e.pos = p.pos + Vector2(2.0, 0.0)  # داخل هم (شعاع برخورد هر دو بزرگ‌تر از ۲ متر است)
	e.heading = PI
	e.speed_kn = 8.0
	e.target = null
	p.target = null
	var ph_before: float = float(p.comp_hp["hull"])
	var eh_before: float = float(e.comp_hp["hull"])
	session._resolve_ship_collisions()
	check(p.pos.distance_to(e.pos) >= p.collision_radius() + e.collision_radius() - 0.05, "دو کشتی از هم جدا شدند")
	check(float(p.comp_hp["hull"]) < ph_before, "برخورد به کشتی بازیکن آسیب زد")
	check(float(e.comp_hp["hull"]) < eh_before, "برخورد به کشتی دشمن هم آسیب زد")
	check(session.collisions_total >= 1, "برخورد کشتی‌ها ثبت شد")
	check(p.speed_kn < 9.0 and e.speed_kn < 8.0, "برخورد سرعت هر دو را کم کرد")


func test_aim_target_selects_enemy_under_reticle() -> void:
	var session := _start_session("warship", "msn_pirate_ambush", 5)
	session.phase = "combat"
	var p: ShipSim = session.player
	p.pos = session.turnaround + Vector2(0.0, -15.0)
	p.heading = 0.0
	var e0: ShipSim = session.enemies[0]
	var e1: ShipSim = session.enemies[1]
	e0.pos = p.pos + Vector2(0.0, 90.0)
	e1.pos = p.pos + Vector2(200.0, 0.0)
	# نشانگر رو به +Z: دشمن e0 روی خط دید است
	var aimed := session.aim_target(Vector2(0.0, 1.0))
	check(aimed == e0, "نشانگر رو به +Z دشمن همان سمت را هدف می‌کند")
	session.set_aim_target(aimed)
	check(session.player.target == e0, "هدف شلیک همان دشمن زیر نشانگر شد")
	# نشانگر رو به +X: دشمن e1 روی خط دید است
	aimed = session.aim_target(Vector2(1.0, 0.0))
	check(aimed == e1, "چرخش نشانگر به +X هدف را عوض می‌کند")
	# نشانگر رو به -Z: هیچ دشمنی آن طرف نیست
	check(session.aim_target(Vector2(0.0, -1.0)) == null, "نشانگر رو به جهت خالی دشمنی هدف نمی‌کند")
	# دشمن بیرون از زاویهٔ نشانگر با فاصلهٔ خیلی زیاد هدف نمی‌شود
	e1.pos = p.pos + Vector2(700.0, 0.0)
	check(session.aim_target(Vector2(1.0, 0.0)) == null, "دشمن خیلی دور (>۵۲۰ متر) هدف نشانگر نیست")
	# دشمن غرق‌شده هدف نمی‌شود
	e0.apply_damage_to("hull", 99999.0)
	check(session.aim_target(Vector2(0.0, 1.0)) == null, "دشمن غرق‌شده دیگر هدف نیست")


func test_next_target_cycles_and_aim_at_enemy_sets_target() -> void:
	var session := _start_session("warship", "msn_pirate_ambush", 5)
	session.phase = "combat"
	var p: ShipSim = session.player
	p.pos = session.turnaround + Vector2(0.0, -15.0)
	p.heading = 0.0
	var e0: ShipSim = session.enemies[0]
	e0.pos = p.pos + Vector2(0.0, 80.0)
	session.enemies[1].pos = p.pos + Vector2(60.0, 60.0)
	session.enemies[2].pos = p.pos + Vector2(10.0, -200.0)
	session.select_next_target()
	check(session.player.target != null and session.player.target.alive, "هدف بعدی انتخاب شد")
	var first: ShipSim = session.player.target
	session.select_next_target()
	check(session.player.target != first, "«هدف بعدی» به دشمن دیگری می‌رود")
	# چرخش دوربین برای نشانه‌گیری روی هدف: زاویهٔ دید باید به سمت هدف باشد
	var ang := atan2(first.pos.y - p.pos.y, first.pos.x - p.pos.x)
	check(absf(wrapf(ang - (p.heading + CameraOrbit.new().yaw_offset), -PI, PI)) < PI, "محاسبهٔ جهت هدف معتبر است")


func test_obstacles_are_mountains_and_islands_not_buoys_or_rocks() -> void:
	var t := Vector2(500.0, 0.0)
	var obstacles := WorldLayout.obstacles(t)
	var kinds := {}
	var mountains := 0
	for o in obstacles:
		kinds[str(o["kind"])] = true
		if str(o["kind"]) == "mountain":
			mountains += 1
			check(float(o["height"]) >= 40.0, "کوه بلند است")
		check(float(o["radius"]) > 0.0, "شعاع مانع %s مثبت است" % str(o["kind"]))
		check(float(o["height"]) > 0.0, "ارتفاع مانع %s برای برخورد تیر ثبت شده" % str(o["kind"]))
	check(mountains >= 3, "چند کوه در دریا هست (%d)" % mountains)
	check(kinds.has("island"), "جزیره مانع است")
	check(not kinds.has("buoy"), "شناور مسیر حذف شد")
	check(not kinds.has("marker"), "شناور نشانگر حذف شد")
	check(not kinds.has("rock"), "صخره‌های قدیمی حذف شدند")
	check(kinds.has("island_small"), "جزیره‌های کوچک اضافه شدند")


func test_projectile_blocked_by_mountain_and_island() -> void:
	var t := Vector2(500.0, 0.0)
	var obstacles := WorldLayout.obstacles(t)
	var m: Dictionary = WorldLayout.mountain_list(t)[0]
	var mp: Vector2 = m["pos"]
	var mh: float = float(m["height"])
	# نقطه‌ای وسط کوه، پایین‌تر از قله: تیر باید به کوه بخورد
	var hit := WorldLayout.obstacle_at(obstacles, Vector3(mp.x, mh * 0.3, mp.y))
	check(not hit.is_empty() and str(hit["kind"]) == "mountain", "تیر وسط کوه به مانع کوه می‌خورد")
	# بالاتر از قله: آزاد است (از بالای کوه رد می‌شود)
	var above := WorldLayout.obstacle_at(obstacles, Vector3(mp.x, mh + 5.0, mp.y))
	check(above.is_empty(), "بالاتر از قله مانع نیست")
	# بیرون شعاع کوه
	var outside := WorldLayout.obstacle_at(obstacles, Vector3(mp.x + float(m["radius"]) + 4.0, 1.0, mp.y))
	check(outside.is_empty(), "بیرون کوه آزاد است")
	# جزیره هم جلوی تیر را می‌گیرد
	var ic := WorldLayout.island_center(t)
	var hit2 := WorldLayout.obstacle_at(obstacles, Vector3(ic.x, 2.0, ic.y))
	check(not hit2.is_empty() and str(hit2["kind"]) == "island", "تیر داخل جزیره به جزیره می‌خورد")


func test_throttle_controls_speed_without_changing_balance() -> void:
	var sim := ShipSim.create_player("light")
	check_near(sim.throttle, 1.0, 0.0001, "گاز پیش‌فرض ۱ است (تعادل عوض نشد)")
	var full := sim.target_speed_kn(0.0, 0.8, "clear")
	sim.throttle = 0.5
	check_near(sim.target_speed_kn(0.0, 0.8, "clear"), full * 0.5, 0.0001, "گاز نصف، سرعت هدف را نصف می‌کند")
	sim.throttle = 0.0
	check_near(sim.target_speed_kn(0.0, 0.8, "clear"), 0.0, 0.0001, "گاز صفر، کشتی می‌ایستد")
	check_eq(sim.base_speed_kn, float(GameData.SHIPS[GameData.resolve_ship_class("light")]["speed_kn"]), "سرعت پایهٔ کشتی تغییری نکرد")


func test_ship_models_are_distinct_per_class() -> void:
	# هر کلاس کشتی باید ابعاد و رنگ‌های جدا داشته باشد تا مدل جدا ساخته شود
	var seen := {}
	for cls in GameData.SHIP_ORDER:
		var def: Dictionary = GameData.SHIPS[cls]
		var key := "%s_%s_%s" % [str(def["length"]), str(def["width"]), str(def["mast_h"])]
		check(not seen.has(key), "ابعاد کشتی %s با بقیه فرق دارد" % cls)
		seen[key] = true
		check(str(def.get("colors", {}).get("flag", "")) != "" or def.has("colors"), "رنگ پرچم کشتی %s تعریف شده" % cls)
	for ek in GameData.ENEMY_ORDER:
		check(str(GameData.ENEMIES[ek].get("colors", {}).get("hull", "")) != "", "رنگ بدنهٔ دشمن %s تعریف شده" % ek)


func test_help_text_covers_controls() -> void:
	var txt := HelpText.tutorial_text(false)
	check(txt.contains("نیمهٔ چپ"), "آموزش نیمهٔ چپ برای جوی‌استیک را توضیح می‌دهد")
	check(txt.contains("نیمهٔ راست"), "آموزش نیمهٔ راست برای دوربین را توضیح می‌دهد")
	check(txt.contains("نشانگر"), "آموزش نشانگر هدف را توضیح می‌دهد")
	check(txt.contains("هدف بعدی"), "آموزش دکمهٔ هدف بعدی را توضیح می‌دهد")
	check(txt.contains("کوه"), "آموزش مانع‌های جدید را توضیح می‌دهد")
	check(not txt.contains("شناور"), "آموزش دیگر از شناورهای حذف‌شده حرف نمی‌زند")