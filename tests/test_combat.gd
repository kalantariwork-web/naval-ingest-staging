extends NavTestCase
## فرمول آسیب، زره، انتخاب جزء، انبار مهمات و آتش‌سوزی.


func test_damage_formula() -> void:
	check_near(Combat.compute_damage(150.0, 1.0, 1.0, 1.0), 150.0, 0.0001, "بدون ضریب")
	check_near(Combat.compute_damage(150.0, 1.2, 1.0, 0.8), 144.0, 0.0001, "ارتقا ۱٫۲ و زره ۲۰٪")
	check_near(Combat.compute_damage(120.0, 1.0, 1.0, 0.65), 78.0, 0.0001, "زره سنگین ۳۵٪")
	check_near(Combat.compute_damage(120.0, 1.0, 0.0, 0.65), 0.0, 0.0001, "خطا: آسیب صفر")
	check_near(Combat.compute_damage(60.0, 1.5, 1.0, 0.8), 72.0, 0.0001, "ارتقا ۱٫۵")


func test_armor_factors() -> void:
	check_near(Combat.armor_factor("wood"), 1.0, 0.0001, "چوب عادی")
	check_near(Combat.armor_factor("reinforced_wood"), 0.80, 0.0001, "چوب تقویت‌شده")
	check_near(Combat.armor_factor("heavy_plating"), 0.65, 0.0001, "پوشش سنگین")


func test_component_pick_distribution() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var counts := {}
	for c in GameData.COMPONENTS:
		counts[c] = 0
	var n := 4000
	for i in n:
		var c := Combat.pick_component(rng)
		counts[c] = int(counts[c]) + 1
	for c in GameData.COMPONENTS:
		check(int(counts[c]) > 0, "جزء %s حداقل یک بار انتخاب شد" % c)
	var hull_share := float(counts["hull"]) / float(n)
	check(hull_share > 0.42 and hull_share < 0.58, "سهم بدنه نزدیک ۵۰٪ (شد %s)" % str(hull_share))
	var mag_share := float(counts["magazine"]) / float(n)
	check(mag_share > 0.02 and mag_share < 0.09, "سهم انبار مهمات نزدیک ۵٪ (شد %s)" % str(mag_share))


func test_apply_hit_uses_armor_and_forced_component() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var target := ShipSim.create_enemy("heavy_pirate")
	target.armor_key = "reinforced_wood"
	var hull_before: float = float(target.comp_hp["hull"])
	var res := target.apply_hit(100.0, rng, 1.0, "hull")
	check_near(float(res["damage"]), 80.0, 0.001, "آسیب با زره ۲۰٪ = ۸۰")
	check_near(float(target.comp_hp["hull"]), hull_before - 80.0, 0.001, "بدنه به اندازه آسیب کم شد")
	check_near(float(target.comp_hp["sail"]), target.max_component_hp("sail"), 0.001, "بادبان دست‌نخورده")


func test_magazine_explosion() -> void:
	var sim := ShipSim.create_player("warship")
	var hull_before: float = float(sim.comp_hp["hull"])
	sim.apply_damage_to("magazine", 99999.0)
	check(sim.magazine_exploded, "انبار مهمات منفجر شد")
	var expected_extra: float = sim.max_component_hp("hull") * ShipSim.MAGAZINE_EXPLOSION_RATIO
	check_near(float(sim.comp_hp["hull"]), hull_before - expected_extra, 0.001, "انفجار به بدنه آسیب زد")
	check(sim.alive, "انفجار به‌تنهایی کشتی جنگی را غرق نمی‌کند")
	# انفجار دوباره رخ نمی‌دهد
	var res := sim.apply_damage_to("magazine", 10.0)
	check(not bool(res["explosion"]), "انفجار فقط یک بار")


func test_firepot_burn_ticks() -> void:
	var sim := ShipSim.create_enemy("archer_boat")
	var hull_before: float = float(sim.comp_hp["hull"])
	sim.start_burn()
	var ticks := 0
	for i in 80:
		var events := sim.tick_burn(0.1)
		ticks += events.size()
	check_eq(ticks, 4, "۴ نوبت آسیب در ۸ ثانیه (هر ۲ ثانیه)")
	check_near(hull_before - float(sim.comp_hp["hull"]), 60.0, 0.001, "مجموع آسیب آتش = ۴ × ۱۵ = ۶۰")
	check_near(sim.burn_time_left, 0.0, 0.001, "آتش خاموش شد")
	check(sim.alive, "قایق کماندار با آتش به‌تنهایی غرق نشد")


func test_burn_and_deck_reduce_weapon_performance() -> void:
	var sim := ShipSim.create_player("warship")
	check_near(sim.weapon_performance_mult(), 1.0, 0.001, "عملکرد عادی")
	sim.start_burn()
	check_near(sim.weapon_performance_mult(), ShipSim.BURN_RELOAD_MULT, 0.001, "آتش: ۱۵٪ کندتر")
	sim.burn_time_left = 0.0
	sim.apply_damage_to("deck", sim.max_component_hp("deck") * 0.85)
	check_near(sim.weapon_performance_mult(), ShipSim.DECK_RELOAD_MULT, 0.001, "عرشه آسیب‌دیده: ۲۵٪ کندتر")


func test_rope_damage_reduces_propulsion() -> void:
	var sim := ShipSim.create_player("warship")
	var before: float = WindModel.rope_factor(sim.component_ratio("rope"))
	check_near(before, 1.0, 0.001, "طناب سالم")
	sim.apply_damage_to("rope", sim.max_component_hp("rope") * 0.5)
	var after: float = WindModel.rope_factor(sim.component_ratio("rope"))
	check(after < before, "طناب آسیب‌دیده کارایی بادبان را کم می‌کند")
	check(after >= WindModel.ROPE_DAMAGE_FLOOR, "کف کارایی طناب")


func test_weapon_damage_disables_firing() -> void:
	var shooter := ShipSim.create_player("ship_rocketship")
	var target := ShipSim.create_enemy("heavy_pirate")
	shooter.pos = Vector2.ZERO
	target.pos = Vector2(50.0, 0.0)
	shooter.target = target
	shooter.apply_damage_to("weapon", shooter.max_component_hp("weapon") * 0.99)
	var shots := shooter.tick_weapons(0.1, "clear", RandomNumberGenerator.new())
	check_eq(shots.size(), 0, "سلاح نابودشده شلیک نمی‌کند")
	check(shooter.weapon_performance_mult() > 1.0, "آسیب سلاح بارگذاری را کندتر می‌کند")


func test_magazine_explosion_side_damage() -> void:
	var sim := ShipSim.create_player("warship")
	var deck_before: float = float(sim.comp_hp["deck"])
	var sail_before: float = float(sim.comp_hp["sail"])
	var rope_before: float = float(sim.comp_hp["rope"])
	var weapon_before: float = float(sim.comp_hp["weapon"])
	sim.apply_damage_to("magazine", 99999.0)
	check_near(float(sim.comp_hp["deck"]), deck_before - sim.max_component_hp("deck") * 0.10, 0.001, "انفجار به عرشه")
	check_near(float(sim.comp_hp["sail"]), sail_before - sim.max_component_hp("sail") * 0.10, 0.001, "انفجار به بادبان")
	check_near(float(sim.comp_hp["rope"]), rope_before - sim.max_component_hp("rope") * 0.10, 0.001, "انفجار به طناب")
	check_near(float(sim.comp_hp["weapon"]), weapon_before - sim.max_component_hp("weapon") * 0.10, 0.001, "انفجار به سلاح")


func test_auto_fire_respects_range_and_reload() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# کشتی راکتی: رگبار ۴ راکت (برد ۲۳۰) + کمان سنگین (برد ۱۸۰)
	var shooter := ShipSim.create_player("ship_rocketship")
	var target := ShipSim.create_enemy("heavy_pirate")
	shooter.pos = Vector2.ZERO
	target.pos = Vector2(50.0, 0.0)
	shooter.target = target
	var shots := shooter.tick_weapons(0.1, "clear", rng)
	check_eq(shots.size(), 5, "رگبار چهارتایی راکت + کمان سنگین در برد شلیک کردند")
	check_near(shooter.cooldowns[0], 3.0, 0.001, "بارگذاری رگبار راکت ۳ ثانیه")
	check_near(shooter.cooldowns[1], 3.0, 0.001, "بارگذاری کمان سنگین ۳ ثانیه")
	var shots2 := shooter.tick_weapons(0.1, "clear", rng)
	check_eq(shots2.size(), 0, "در حال بارگذاری: شلیک نمی‌شود")
	target.pos = Vector2(1000.0, 0.0)
	var fresh := ShipSim.create_player("ship_rocketship")
	fresh.target = target
	var far_shots := fresh.tick_weapons(0.1, "clear", rng)
	check_eq(far_shots.size(), 0, "خارج از برد شلیک نمی‌شود")
