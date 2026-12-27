extends NavTestCase
## مشخصات کشتی‌ها، سلاح‌ها و دشمنان طبق سند طراحی؛ و اثر مستقل آسیب اجزا.


func test_player_ship_specs() -> void:
	var light: Dictionary = GameData.SHIPS["light"]
	check_near(float(light["hull_hp"]), 1000.0, 0.001, "جان کشتی سبک")
	check_near(float(light["speed_kn"]), 12.0, 0.001, "سرعت کشتی سبک")
	check_eq(int(light["crew"]), 8, "خدمه کشتی سبک")
	check_eq(int(light["weapon_slots"]), 2, "جایگاه سلاح کشتی سبک")
	check_eq(int(light["cargo"]), 100, "ظرفیت بار کشتی سبک")
	var merchant: Dictionary = GameData.SHIPS["merchant"]
	check_near(float(merchant["hull_hp"]), 2000.0, 0.001, "جان کشتی تجاری")
	check_near(float(merchant["speed_kn"]), 9.0, 0.001, "سرعت کشتی تجاری")
	check_eq(int(merchant["crew"]), 20, "خدمه کشتی تجاری")
	check_eq(int(merchant["weapon_slots"]), 2, "جایگاه سلاح کشتی تجاری")
	check_eq(int(merchant["cargo"]), 300, "ظرفیت بار کشتی تجاری")
	var warship: Dictionary = GameData.SHIPS["warship"]
	check_near(float(warship["hull_hp"]), 3500.0, 0.001, "جان کشتی جنگی")
	check_near(float(warship["speed_kn"]), 7.0, 0.001, "سرعت کشتی جنگی")
	check_eq(int(warship["crew"]), 30, "خدمه کشتی جنگی")
	check_eq(int(warship["weapon_slots"]), 4, "جایگاه سلاح کشتی جنگی")
	check_eq(int(warship["cargo"]), 180, "ظرفیت بار کشتی جنگی")
	check(float(light["agility"]) > float(merchant["agility"]) and float(merchant["agility"]) > float(warship["agility"]), "چابکی: سبک > تجاری > جنگی")
	check_eq((light["weapons"] as Array).size(), 2, "دو سلاح روی کشتی سبک")
	check_eq((warship["weapons"] as Array).size(), 4, "چهار سلاح روی کشتی جنگی")


func test_components_exist() -> void:
	for cls in GameData.SHIP_ORDER:
		var def: Dictionary = GameData.SHIPS[cls]
		var comps: Dictionary = def["components"]
		for c in ["sail", "mast", "rudder", "deck", "magazine"]:
			check(comps.has(c), "%s دارای جزء %s" % [cls, c])
			check(float(comps[c]) > 0.0, "جان مثبت جزء %s در %s" % [c, cls])


func test_weapon_specs() -> void:
	var expected := {
		"bow": [15.0, 2.0, 120.0],
		"heavy_bow": [25.0, 3.0, 180.0],
		"harpoon": [70.0, 6.0, 150.0],
		"heavy_harpoon": [120.0, 9.0, 200.0],
		"catapult": [150.0, 12.0, 250.0],
		"fire_pot": [60.0, 14.0, 100.0],
	}
	for k in expected:
		check(GameData.WEAPONS.has(k), "سلاح %s وجود دارد" % k)
		var w: Dictionary = GameData.WEAPONS[k]
		check_near(float(w["damage"]), expected[k][0], 0.001, "آسیب %s" % k)
		check_near(float(w["reload"]), expected[k][1], 0.001, "بارگذاری %s" % k)
		check_near(float(w["range"]), expected[k][2], 0.001, "برد %s" % k)
	check_eq(GameData.WEAPONS.size(), 6, "شش سلاح")
	var fp: Dictionary = GameData.WEAPONS["fire_pot"]
	check_near(float(fp["burn_chance"]), 0.30, 0.0001, "شانس آتش کوزه آتش‌زا")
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
