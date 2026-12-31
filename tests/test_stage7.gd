extends NavTestCase
## مرحلهٔ ۷: هفت نوع دشمن، جابه‌جایی حالت‌های AI، فرار سبک، تسلیم/غارت تجاری، یک‌بار بودن پاداش، ذخیره.

func test_seven_enemy_types() -> void:
	check_eq(GameData.ENEMY_ORDER.size(), 7, "هفت نوع دشمن")
	for ek in GameData.ENEMY_ORDER:
		var e := ShipSim.create_enemy(ek)
		check(e != null, "ساخت دشمن %s" % ek)
		check(not e.is_player, "دشمن %s بازیکن نیست" % ek)
		check_eq(e.team, 1, "تیم دشمن %s" % ek)
		check(e.alive, "دشمن %s زنده است" % ek)
		check(e.hull_ratio() > 0.0, "جان دشمن %s" % ek)
		check(GameData.resolve_enemy_class(ek) == ek, "شناسهٔ canonical %s" % ek)

func test_enemy_ai_state_transitions() -> void:
	var enemy := ShipSim.create_enemy("archer_boat")
	var target := ShipSim.create_player("ship_ram")
	# بدون هدف
	var d := EnemyAI.decide(enemy, null, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "idle", "بدون هدف: بی‌حرکت")
	# دور: تعقیب
	target.pos = Vector2(400.0, 0.0)
	d = EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "pursuit", "دور: تعقیب")
	# در برد: حمله
	target.pos = Vector2(120.0, 0.0)
	d = EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "attack", "در برد: حمله")
	# جان کم: عقب‌نشینی
	enemy.apply_damage_to("hull", enemy.max_component_hp("hull") * 0.85)
	enemy.ai_retreating = false
	enemy.retreat_cooldown = 0.0
	target.pos = Vector2(120.0, 0.0)
	d = EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "retreat", "جان کم: عقب‌نشینی")
	check(bool(d["retreating"]), "پرچم عقب‌نشینی")
	# هدف نابودشده
	target.alive = false
	d = EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "idle", "هدف نابودشده: بی‌حرکت")

func test_light_ship_flees() -> void:
	var enemy := ShipSim.create_enemy("fast_rowboat")
	var target := ShipSim.create_player("ship_ram")
	target.pos = Vector2(100.0, 0.0)
	enemy.apply_damage_to("hull", enemy.max_component_hp("hull") * 0.85)
	enemy.ai_retreating = false
	enemy.retreat_cooldown = 0.0
	var d := EnemyAI.decide(enemy, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "escape", "سبک: فرار")
	check(bool(d["retreating"]), "سبک: پرچم فرار")

func test_heavy_direct_attack_and_ballistic_distance() -> void:
	var heavy := ShipSim.create_enemy("heavy_pirate")
	var target := ShipSim.create_player("ship_ram")
	target.pos = Vector2(100.0, 0.0)
	var d := EnemyAI.decide(heavy, target, 0.0, 0.8, "clear")
	check(str(d["state"]) in ["attack", "pursuit"], "سنگین: حمله/تعقیب")
	var cat := ShipSim.create_enemy("heavy_catapult")
	target.pos = Vector2(100.0, 0.0)
	d = EnemyAI.decide(cat, target, 0.0, 0.8, "clear")
	check(str(d["state"]) in ["attack", "approach"], "بالستیک: حمله/نزدیک شدن")

func test_fire_ship_boarder_commander() -> void:
	var fire := ShipSim.create_enemy("fire_ship")
	var target := ShipSim.create_player("ship_ram")
	target.pos = Vector2(60.0, 0.0)
	var d := EnemyAI.decide(fire, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "approach", "آتش‌زا: نزدیک شدن")
	var boarder := ShipSim.create_enemy("boarder_ship")
	boarder.pos = Vector2(0.0, 0.0)
	target.pos = Vector2(20.0, 0.0)
	d = EnemyAI.decide(boarder, target, 0.0, 0.8, "clear")
	check_eq(str(d["state"]), "boarding", "تصرف‌کننده: تصرف")
	var commander := ShipSim.create_enemy("commander_ship")
	target.pos = Vector2(100.0, 0.0)
	d = EnemyAI.decide(commander, target, 0.0, 0.8, "clear")
	check(str(d["state"]) in ["attack", "pursuit"], "فرمانده: حمله/تعقیب")

func test_trader_independent_and_cargo() -> void:
	var t := ShipSim.create_trader("merchant_transport")
	check(not t.is_player, "تجاری بازیکن نیست")
	check_eq(t.team, 2, "تیم تجاری مستقل")
	check(not t.trader_looted, "در شروع غارت نشده")
	var cargo := t.trader_cargo
	check(cargo.size() > 0, "محموله دارد")
	for r in cargo:
		check(GameData.RESOURCES.has(str(r)), "منبع معتبر %s" % str(r))
	check(not GameData.RESOURCES.has("iron"), "آهن/سنگ نیست")

func test_trader_surrender_and_loot_once() -> void:
	var gs := GameState.new_game()
	var sid: String = str(gs.ship_ids()[0])
	var before_coin := gs.harbor.get_amount("coin")
	var r1 := gs.loot_trader("merchant_transport")
	check(bool(r1.get("looted", false)), "غارت اول موفق")
	check(not bool(r1.get("already_looted", true)), "اول: already_looted false")
	check(gs.harbor.get_amount("coin") >= before_coin, "محموله به بندر افزوده شد")
	check(gs.is_trader_looted("merchant_transport"), "ثبت غارت")
	var r2 := gs.loot_trader("merchant_transport")
	check(bool(r2.get("already_looted", false)), "دوم: already_looted true")
	check(not bool(r2.get("looted", true)), "دوم: غارت نشد")
	# aliasها
	check(bool(gs.plunder_trader("merchant_transport").get("already_looted", false)), "alias plunder")
	check(bool(gs.capture_trader("merchant_transport").get("already_looted", false)), "alias capture")

func test_trader_cargo_persists_in_save() -> void:
	var gs := GameState.new_game()
	gs.loot_trader("merchant_transport")
	var d := gs.to_dict()
	var gs2 := GameState.from_dict(d)
	check(gs2.is_trader_looted("merchant_transport"), "looted_traders در ذخیره ماند")
	check(gs2.looted_traders.has("merchant_transport"), "لیست ذخیره")

func test_old_save_safe() -> void:
	var gs := GameState.new_game()
	var d := gs.to_dict()
	d.erase("looted_traders")
	var gs2 := GameState.from_dict(d)
	check(gs2.looted_traders.size() == 0, "ذخیرهٔ قدیمی بدون looted_traders سالم")
	var d2 := gs2.to_dict()
	check(int(d2.get("version", 0)) == GameState.SAVE_VERSION, "نسخهٔ ذخیره")

func test_trader_surrender_field() -> void:
	var t := ShipSim.create_trader("merchant_transport")
	t.surrendered = true
	check(t.surrendered, "پرچم تسلیم تجاری")
	t.surrendered = false
	check(not t.surrendered, "لغو تسلیم")


func test_trader_appears_in_voyage() -> void:
	var gs := GameState.new_game()
	var sid: String = str(gs.ship_ids()[0])
	gs.load_supplies(sid, "msn_trade_route")
	var session := VoyageSession.new()
	session.start("msn_trade_route", gs, sid, 7)
	check(session.traders.size() >= 1, "تجاری در سفر واقعی ظاهر شد")
	for t in session.traders:
		check(t.is_trader, "کشتی تجاری")
		check(t.trader_cargo.size() > 0, "محموله تجاری")
		check(t.alive, "تجاری زنده است")
		check(t.team == 2, "تیم مستقل")


func test_enemy_power_scales_with_mission() -> void:
	var low := ShipSim.create_enemy("fast_rowboat", "", 1, "ship_ram")
	var high := ShipSim.create_enemy("fast_rowboat", "", 3, "ship_ram")
	check(float(high.comp_max.get("hull", 0.0)) > float(low.comp_max.get("hull", 0.0)), "جان دشمن با سطح بیشتر شد")
	check(float(high.weapons[0]["damage"]) > float(low.weapons[0]["damage"]), "آسیب دشمن با سطح بیشتر شد")


func test_trader_cargo_random() -> void:
	var a := GameData.trader_cargo("merchant_transport", "msn_calm_coast", 1)
	var b := GameData.trader_cargo("merchant_transport", "msn_trade_route", 2)
	check(a.size() > 0, "محمولهٔ تصادفی")
	check(b.size() > 0, "محمولهٔ تصادفی")
	for r in a:
		check(GameData.RESOURCES.has(str(r)), "منبع معتبر")
	check(str(a) != str(b), "محموله بر اساس مأموریت/سطح متفاوت است")


func test_group_attack_scenario() -> void:
	var gs := GameState.new_game()
	var sid: String = str(gs.ship_ids()[0])
	gs.load_supplies(sid, "msn_group_assault")
	var session := VoyageSession.new()
	session.start("msn_group_assault", gs, sid, 9)
	check_eq(session.enemies.size(), 3, "سه دشمن در حملهٔ گروهی")
	var has_commander := false
	for e in session.enemies:
		if str(e.def_key) == "commander_ship":
			has_commander = true
	check(has_commander, "فرمانده در حملهٔ گروهی حضور دارد")


func test_reputation() -> void:
	var gs := GameState.new_game()
	check_eq(gs.reputation(), 100, "شهرت اولیه")
	gs.loot_trader("merchant_transport")
	check(gs.reputation() < 100, "غارت تجاری شهرت را کم کرد")
	var d := gs.to_dict()
	var gs2 := GameState.from_dict(d)
	check_eq(gs2.reputation(), gs.reputation(), "شهرت در ذخیره ماند")
	gs.attack_trader()
	check(gs.reputation() <= gs2.reputation() - 15, "حمله به تجاری شهرت را کم کرد")
