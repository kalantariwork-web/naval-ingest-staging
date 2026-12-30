extends NavTestCase
## مشخصات کشتی‌ها، سلاح‌ها و دشمنان طبق سند طراحی؛ و اثر مستقل آسیب اجزا.


func test_player_ship_specs() -> void:
	# پنج ردهٔ بازیکن با ترتیب قدرت ثابت: بخار > بالستیک > منجنیق > راکتی > دژکوب
	check_eq(GameData.SHIP_ORDER, ["ship_steamboat", "ship_ballista", "ship_catapult", "ship_rocketship", "ship_ram"], "ترتیب قدرت ناوگان")
	check_eq(GameData.SHIPS.size(), 5, "پنج کشتی بازیکن")
	check(not GameData.SHIPS.has("merchant"), "کشتی تجاری از فهرست بازیکن حذف شد")
	var prev_hull := 99999.0
	var prev_dmg := 99999.0
	for i in GameData.SHIP_ORDER.size():
		var cls: String = GameData.SHIP_ORDER[i]
		var def: Dictionary = GameData.SHIPS[cls]
		check_eq(int(def["rank"]), i + 1, "ردهٔ قدرت %s" % cls)
		check(float(def["hull_hp"]) < prev_hull, "جان %s کمتر از ردهٔ بالاتر" % cls)
		check(float(def["main_damage"]) < prev_dmg, "آسیب شلیک %s کمتر از ردهٔ بالاتر" % cls)
		prev_hull = float(def["hull_hp"])
		prev_dmg = float(def["main_damage"])
		check(bool(def.has("golden_shield")) and (bool(def["golden_shield"]) == (cls == "ship_steamboat")), "سپر طلایی فقط برای کشتی بخار (%s)" % cls)
	var steam: Dictionary = GameData.SHIPS["ship_steamboat"]
	check_near(float(steam["hull_hp"]), 4000.0, 0.001, "جان کشتی بخار")
	check_near(float(steam["main_damage"]), 500.0, 0.001, "آسیب شلیک اصلی بخار")
	var ballista: Dictionary = GameData.SHIPS["ship_ballista"]
	check_near(float(ballista["hull_hp"]), 2800.0, 0.001, "جان کشتی بالستیک")
	check_near(float(ballista["main_damage"]), 380.0, 0.001, "آسیب بالستیک")
	var catapult: Dictionary = GameData.SHIPS["ship_catapult"]
	check_near(float(catapult["hull_hp"]), 2000.0, 0.001, "جان کشتی منجنیق")
	check_near(float(catapult["main_damage"]), 280.0, 0.001, "آسیب منجنیق")
	var rocket: Dictionary = GameData.SHIPS["ship_rocketship"]
	check_near(float(rocket["hull_hp"]), 1200.0, 0.001, "جان کشتی راکتی")
	check_near(float(rocket["main_damage"]), 60.0, 0.001, "آسیب هر راکت")
	check_eq(int(rocket["salvo_count"]), 4, "چهار راکت در رگبار")
	check_near(float(rocket["main_damage"]) * float(rocket["salvo_count"]), 240.0, 0.001, "جمع آسیب رگبار راکتی")
	check_eq(GameData.ship_attack_text("ship_rocketship"), "4 × 60 = 240", "متن آسیب راکتی")
	var ram: Dictionary = GameData.SHIPS["ship_ram"]
	check_near(float(ram["hull_hp"]), 800.0, 0.001, "جان کشتی دژکوب")
	check_near(float(ram["ram_damage"]), 1200.0, 0.001, "آسیب برخورد مستقیم دژکوب")
	check(float(ram["ram_side_mult"]) < 0.5, "برخورد از پهلو خیلی کمتر از مستقیم")
	check((ram["weapons"] as Array).is_empty(), "دژکوب سلاح شلیک ندارد")
	# کشتی تجاری بی‌طرف: شناسهٔ مستقل، جدا از بازیکن و دشمن
	check(GameData.TRADER_SHIPS.has("merchant_transport"), "کشتی تجاری بی‌طرف شناسهٔ مستقل دارد")
	check(not GameData.SHIPS.has("merchant_transport"), "تجاری در فهرست بازیکن نیست")
	check(not GameData.ENEMIES.has("merchant_transport"), "تجاری در فهرست دشمنان نیست")
	check(not GameData.ENEMIES.has("merchant"), "شناسهٔ قدیمی merchant دشمن نیست")
	check_eq(str(GameData.TRADER_SHIPS["merchant_transport"]["role"]), "trader", "نقش تجاری بی‌طرف")
	# نگاشت امن شناسه‌های قدیمی
	check_eq(GameData.resolve_ship_class("warship"), "ship_steamboat", "warship → ship_steamboat")
	check_eq(GameData.resolve_ship_class("merchant"), "ship_catapult", "merchant → ship_catapult")
	check_eq(GameData.resolve_ship_class("light"), "ship_ram", "light → ship_ram")
	check_eq(GameData.resolve_ship_class("ship_ram"), "ship_ram", "شناسهٔ جدید بدون تغییر")
	check_eq(GameData.resolve_ship_class("ghost_ship"), "ship_steamboat", "شناسهٔ ناشناخته → fallback امن (نه دژکوب)")

func test_components_exist() -> void:
	for cls in GameData.SHIP_ORDER:
		var def: Dictionary = GameData.SHIPS[cls]
		var comps: Dictionary = def["components"]
		for c in ["sail", "mast", "rudder", "deck", "magazine"]:
			check(comps.has(c), "%s دارای جزء %s" % [cls, c])
			check(float(comps[c]) > 0.0, "جان مثبت جزء %s در %s" % [c, cls])


func test_weapon_specs() -> void:
	var expected := {
		"steam_cannon": [500.0, 6.5, 320.0, 1],
		"naval_ballista": [380.0, 5.5, 360.0, 1],
		"catapult": [280.0, 9.0, 280.0, 1],
		"rocket_rack": [60.0, 3.0, 230.0, 4],
		"heavy_harpoon": [150.0, 8.0, 220.0, 1],
		"fire_pot": [90.0, 10.0, 140.0, 1],
		"heavy_bow": [40.0, 3.0, 180.0, 1],
	}
	for k in expected:
		check(GameData.WEAPONS.has(k), "سلاح %s وجود دارد" % k)
		var w: Dictionary = GameData.WEAPONS[k]
		check_near(float(w["damage"]), expected[k][0], 0.001, "آسیب %s" % k)
		check_near(float(w["reload"]), expected[k][1], 0.001, "بارگذاری %s" % k)
		check_near(float(w["range"]), expected[k][2], 0.001, "برد %s" % k)
		check_eq(int(w.get("salvo", 1)), expected[k][3], "تعداد پرتابه %s" % k)
	check_eq(GameData.WEAPONS.size(), 7, "هفت سلاح")
	check_eq(GameData.WEAPON_ORDER.size(), 7, "ترتیب هفت سلاح")
	# نقش‌ها: بالستیک دوربردترین، منجنیق محدوده‌ای و آتش‌زا و کندتر، راکتی سریع با رگبار
	var ballista: Dictionary = GameData.WEAPONS["naval_ballista"]
	check(float(ballista["range"]) > float(GameData.WEAPONS["steam_cannon"]["range"]), "بالستیک برد بیشتری از توپ بخار دارد")
	check(ballista.has("component_weights") and int(ballista["component_weights"].get("hull", 0)) > 0 and int(ballista["component_weights"].get("mast", 0)) > 0, "بالستیک به بدنه و دکل نفوذ دارد")
	var cat: Dictionary = GameData.WEAPONS["catapult"]
	check(float(cat["splash_radius"]) > 0.0 and float(cat["splash_mult"]) > 0.0, "منجنیق آسیب محدوده‌ای دارد")
	check(float(cat["burn_chance"]) > 0.0, "منجنیق آتش‌زا است")
	check(float(cat["reload"]) > float(GameData.WEAPONS["steam_cannon"]["reload"]), "منجنیق کندتر از توپ بخار بارگیری می‌کند")
	var rocket: Dictionary = GameData.WEAPONS["rocket_rack"]
	check(float(rocket["reload"]) < float(GameData.WEAPONS["steam_cannon"]["reload"]), "رگبار راکت سریع بارگیری می‌شود")
	check(float(rocket["damage"]) * float(rocket["salvo"]) > float(rocket["damage"]), "رگبار راکت جمع آسیب بیشتری دارد")
	# هر سلاح ناوگان در WEAPONS تعریف شده و آسیب آن با آسیب اصلی رده هم‌خوان است
	for cls in GameData.SHIP_ORDER:
		var def: Dictionary = GameData.SHIPS[cls]
		if (def["weapons"] as Array).is_empty():
			continue
		var main: Dictionary = GameData.WEAPONS[str(def["weapons"][0])]
		check_near(float(main["damage"]), float(def["main_damage"]), 0.001, "سلاح اصلی %s با آسیب رده هم‌خوان است" % cls)
		check_eq(int(main.get("salvo", 1)), int(def.get("salvo_count", 1)), "تعداد پرتابهٔ سلاح اصلی %s" % cls)
	var fp: Dictionary = GameData.WEAPONS["fire_pot"]
	check_near(float(fp["burn_chance"]), 0.35, 0.0001, "شانس آتش کوزه آتش‌زا")
	check_near(float(fp["burn_damage"]), 15.0, 0.0001, "آسیب هر نوبت آتش")
	check_near(float(fp["burn_interval"]), 2.0, 0.0001, "فاصله نوبت‌های آتش")
	check_near(float(fp["burn_duration"]), 8.0, 0.0001, "مدت آتش‌سوزی")

func test_enemy_specs() -> void:
	var rowboat: Dictionary = GameData.ENEMIES["fast_rowboat"]
	check_near(float(rowboat["hull_hp"]), 300.0, 0.001, "جان قایق پارویی سریع")
	check_near(float(rowboat["speed_kn"]), 14.0, 0.001, "سرعت قایق پارویی سریع")
	check_near(float(rowboat["accuracy"]), 0.55, 0.0001, "دقت قایق پارویی سریع")
	check_near(float(rowboat["damage"]), 15.0, 0.001, "آسیب قایق پارویی سریع")
	check_near(float(rowboat["reload"]), 3.0, 0.001, "بارگذاری قایق پارویی سریع")
	var archer: Dictionary = GameData.ENEMIES["archer_boat"]
	check_near(float(archer["hull_hp"]), 500.0, 0.001, "جان قایق کماندار")
	check_near(float(archer["speed_kn"]), 10.0, 0.001, "سرعت قایق کماندار")
	check_near(float(archer["accuracy"]), 0.65, 0.0001, "دقت قایق کماندار")
	check_near(float(archer["damage"]), 25.0, 0.001, "آسیب قایق کماندار")
	check_near(float(archer["reload"]), 4.0, 0.001, "بارگذاری قایق کماندار")
	var heavy: Dictionary = GameData.ENEMIES["heavy_pirate"]
	check_near(float(heavy["hull_hp"]), 2000.0, 0.001, "جان کشتی سنگین دزدان")
	check_near(float(heavy["speed_kn"]), 6.0, 0.001, "سرعت کشتی سنگین دزدان")
	check_near(float(heavy["accuracy"]), 0.70, 0.0001, "دقت کشتی سنگین دزدان")
	check_near(float(heavy["damage"]), 120.0, 0.001, "آسیب کشتی سنگین دزدان")
	check_near(float(heavy["reload"]), 10.0, 0.001, "بارگذاری کشتی سنگین دزدان")


func test_component_damage_is_independent() -> void:
	var sim := ShipSim.create_player("light")
	var hull_before: float = float(sim.comp_hp["hull"])
	var sail_before: float = float(sim.comp_hp["sail"])
	sim.apply_damage_to("sail", 200.0)
	check_near(float(sim.comp_hp["sail"]), sail_before - 200.0, 0.001, "فقط بادبان کم شد")
	check_near(float(sim.comp_hp["hull"]), hull_before, 0.001, "بدنه دست‌نخورده ماند")
	check_near(float(sim.comp_hp["mast"]), sim.max_component_hp("mast"), 0.001, "دکل دست‌نخورده ماند")
	check(sim.alive, "کشتی زنده است")


func test_sail_damage_reduces_speed() -> void:
	var wind_dir := 0.0
	var wind_strength := 0.8
	var fresh := ShipSim.create_player("light")
	fresh.pos = Vector2.ZERO
	var speed_fresh := fresh.target_speed_kn(wind_dir, wind_strength, "clear")
	var damaged := ShipSim.create_player("light")
	damaged.apply_damage_to("sail", damaged.max_component_hp("sail") * 0.5)
	var speed_damaged := damaged.target_speed_kn(wind_dir, wind_strength, "clear")
	check(speed_damaged < speed_fresh, "آسیب بادبان سرعت را کم می‌کند")
	check_near(speed_damaged / speed_fresh, 0.65, 0.001, "نیمه بادبان = ۶۵٪ ضریب بادبان")
	check_near(damaged.hull_ratio(), 1.0, 0.001, "بدنه سالم است")


func test_mast_damage_reduces_wind_propulsion() -> void:
	var fresh := ShipSim.create_player("merchant")
	var speed_fresh := fresh.target_speed_kn(0.0, 0.8, "clear")
	var damaged := ShipSim.create_player("merchant")
	damaged.apply_damage_to("mast", damaged.max_component_hp("mast") * 0.5)
	var speed_damaged := damaged.target_speed_kn(0.0, 0.8, "clear")
	check(speed_damaged < speed_fresh, "آسیب دکل حرکت با باد را کم می‌کند")
	check_near(speed_damaged / speed_fresh, 0.675, 0.001, "نیمه دکل = ۶۷٫۵٪ ضریب دکل")
	# در باد ضعیف، پارو جای بادبان را می‌گیرد
	damaged.sail_deployed = false
	damaged.rowing = true
	var row_speed := damaged.target_speed_kn(0.0, 0.1, "clear")
	check(row_speed > 0.0, "پارو در باد ضعیف حرکت می‌دهد")
	check_near(row_speed, damaged.base_speed_kn * WindModel.OAR_FACTOR, 0.001, "سرعت پارو = سرعت پایه × ضریب پارو")


func test_rudder_damage_reduces_turning() -> void:
	var fresh := ShipSim.create_player("warship")
	var damaged := ShipSim.create_player("warship")
	damaged.apply_damage_to("rudder", damaged.max_component_hp("rudder") * 0.75)
	check(damaged.turn_rate_deg_per_sec() < fresh.turn_rate_deg_per_sec(), "خرابی سکان چرخش را کم می‌کند")
	check_near(damaged.turn_rate_deg_per_sec() / fresh.turn_rate_deg_per_sec(), 0.25 + 0.75 * 0.25, 0.001, "سکان ۲۵٪ = ضریب ۰٫۴۳۷۵")
	check(fresh.turn_rate_deg_per_sec() < ShipSim.create_player("merchant").turn_rate_deg_per_sec(), "کشتی جنگی از تجاری کندتر می‌چرخد")


func test_turning_changes_heading() -> void:
	var sim := ShipSim.create_player("light")
	sim.pos = Vector2.ZERO
	sim.heading = 0.0
	sim.speed_kn = 10.0
	for i in 10:
		sim.update_movement(0.1, 0.0, 0.8, "clear", 1.0)
	check(sim.heading > 0.5, "ورودی +۱ جهت را به راست می‌چرخاند")
	check(sim.pos.x > 0.0 and sim.pos.y > 0.0, "کشتی در جهت جدید حرکت کرد")


func test_hull_zero_sinks_ship() -> void:
	var sim := ShipSim.create_enemy("archer_boat")
	var res := sim.apply_damage_to("hull", 99999.0)
	check(bool(res["sunk"]), "گزارش غرق شدن")
	check(not sim.alive and sim.sunk, "کشتی غرق شد")
	check_eq(sim.target_speed_kn(0.0, 1.0, "clear"), 0.0, "کشتی غرق‌شده حرکت نمی‌کند")
	var no_damage := sim.apply_damage_to("hull", 50.0)
	check_near(float(no_damage["damage"]), 0.0, 0.001, "پس از غرق شدن آسیب نمی‌پذیرد")


func test_enemy_component_hp_scale_with_hull() -> void:
	var e := ShipSim.create_enemy("heavy_pirate")
	check_near(e.max_component_hp("hull"), 2000.0, 0.001, "جان بدنه دشمن")
	check(e.max_component_hp("sail") > 0.0 and e.max_component_hp("sail") < e.max_component_hp("hull"), "اجزای دشمن جان مستقل و کمتر از بدنه دارند")
	for c in ShipSim.COMPONENTS:
		check_near(e.component_ratio(str(c)), 1.0, 0.001, "جزء %s در شروع سالم است" % str(c))


func test_hull_damage_reduces_speed() -> void:
	var fresh := ShipSim.create_player("ship_steamboat")
	var damaged := ShipSim.create_player("ship_steamboat")
	damaged.apply_damage_to("hull", damaged.comp_hp["hull"] * 0.5)
	var v_fresh := fresh.target_speed_kn(0.0, 0.8, "clear")
	var v_damaged := damaged.target_speed_kn(0.0, 0.8, "clear")
	check(v_damaged < v_fresh, "آسیب بدنه سرعت را کم می‌کند")
	check(v_damaged > 0.0, "کشتی آسیب‌دیده هنوز حرکت می‌کند")


func test_oar_moves_against_headwind() -> void:
	var sim := ShipSim.create_player("ship_ram")
	sim.rowing = true
	sim.sail_state = "furled"
	sim.sail_hoist = 0.0
	# باد مخالف (wind_dir = PI) نباید کشتی پارویی را متوقف کند
	var speed := sim.target_speed_kn(PI, 0.8, "clear")
	check(speed > 0.0, "کشتی پارویی در باد مخالف هنوز حرکت می‌کند")
	check_near(speed, sim.base_speed_kn * WindModel.oar_propulsion(sim.crew) * sim.armor_speed_mult(), 0.001, "سرعت پارو مستقل از باد")
	# باد موافق هم همان سرعت را می‌دهد (مستقل از باد)
	var tail := sim.target_speed_kn(0.0, 0.8, "clear")
	check_near(tail, speed, 0.001, "باد موافق سرعت پارو را عوض نمی‌کند")


func test_ship_view_weapon_nodes() -> void:
	# هر کشتی بازیکن سلاح خود را در مدل سه‌بعدی دارد (گرهٔ WeaponSystem)
	for cls in GameData.SHIP_ORDER:
		var sim := ShipSim.create_player(cls)
		var packed: PackedScene = load("res://scenes/ships/Ship.tscn")
		check(packed != null, "صحنهٔ Ship بارگذاری شد")
		var view = packed.instantiate()
		view.setup(sim)
		var ws = view.find_child("WeaponSystem", true, false)
		check(ws != null, "WeaponSystem برای %s" % cls)
		if ws != null:
			check(ws.get_child_count() > 0, "WeaponSystem %s دارای مش است" % cls)
		view.queue_free()

func test_weapon_reload_timing_matches_data() -> void:
	# زمان بارگذاری انیمیشن = زمان بارگذاری داده
	for cls in GameData.SHIP_ORDER:
		var def: Dictionary = GameData.SHIPS[cls]
		var weapons: Array = def.get("weapons", [])
		if weapons.is_empty():
			continue
		var wkey: String = str(weapons[0])
		var wd: Dictionary = GameData.WEAPONS[wkey]
		var sim := ShipSim.create_player(cls)
		# پیشرفت بارگذاری باید total = reload * weapon_performance_mult
		var pr: Dictionary = sim.weapon_reload_progress(0)
		check_near(float(pr.get("total", 0.0)), float(wd["reload"]) * sim.weapon_performance_mult(), 0.001, "زمان بارگذاری %s" % cls)

func test_ship_weapon_placement() -> void:
	var expected := {
		"ship_steamboat": "SteamCannon",
		"ship_ballista": "BallistaBase",
		"ship_catapult": "CatapultArm",
		"ship_rocketship": "RocketLauncher",
		"ship_ram": "RamTip",
	}
	for cls in GameData.SHIP_ORDER:
		var sim := ShipSim.create_player(cls)
		var packed: PackedScene = load("res://scenes/ships/Ship.tscn")
		check(packed != null, "صحنهٔ Ship بارگذاری شد")
		var view = packed.instantiate()
		view.setup(sim)
		var ws = view.find_child("WeaponSystem", true, false)
		check(ws != null, "WeaponSystem برای %s" % cls)
		if ws != null:
			var node_name: String = str(expected[cls])
			var node = ws.find_child(node_name, true, false)
			check(node != null, "%s دارای %s در جای ثابت" % [cls, node_name])
		view.queue_free()

func test_weapon_reload_animation_sync() -> void:
	# انیمیشن بارگذاری باید با زمان داده یکی باشد (پیشرفت 0→1 در total)
	for cls in GameData.SHIP_ORDER:
		var def: Dictionary = GameData.SHIPS[cls]
		var weapons: Array = def.get("weapons", [])
		if weapons.is_empty():
			continue
		var wkey: String = str(weapons[0])
		var wd: Dictionary = GameData.WEAPONS[wkey]
		var sim := ShipSim.create_player(cls)
		var pr0: Dictionary = sim.weapon_reload_progress(0)
		check_near(float(pr0.get("total", 0.0)), float(wd["reload"]) * sim.weapon_performance_mult(), 0.001, "زمان بارگذاری %s" % cls)
		# پیشرفت بین 0 و 1
		check(float(pr0.get("ratio", 0.0)) >= 0.0 and float(pr0.get("ratio", 0.0)) <= 1.0, "پیشرفت معتبر %s" % cls)

func test_armor_reduces_damage() -> void:
	var red := Combat.armor_factor("heavy_plating")
	check(red < 1.0, "زره آسیب را کاهش می‌دهد")
	check(red == 0.65, "ضریب کاهش پوشش سنگین ۳۵٪ است")
