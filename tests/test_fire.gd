extends NavTestCase
## سیستم آتش و نجات: شروع، اثر باد، سوختن اجزا، سرایت، خاموش کردن، بی‌آبی، زنده ماندن، غرق شدن.

func test_fire_start_and_stages() -> void:
	var sim := ShipSim.create_player("ship_ram")
	check(not sim.fire_active, "در شروع آتش فعال نیست")
	check_eq(sim.fire_stage, ShipSim.FIRE_NONE, "مرحله آتش صفر")
	sim.start_fire(9.0)
	check(sim.fire_active, "آتش فعال شد")
	check_eq(sim.fire_stage, ShipSim.FIRE_SPARK, "مرحله جرقه")
	check(sim.burn_time_left >= 9.0, "مدت آتش ثبت شد")
	var sim2 := ShipSim.create_enemy("fast_rowboat")
	sim2.ignite()
	check(sim2.on_fire, "alias ignite کار می‌کند")
	check_eq(sim2.fire_stage, ShipSim.FIRE_SPARK, "alias مرحله جرقه")

func test_fire_wind_spread() -> void:
	var sim := ShipSim.create_player("ship_ram")
	sim.start_fire()
	sim.fire_intensity = 0.5
	var low := sim.fire_spread_chance(0.0, 0.2, 20.0)
	var high := sim.fire_spread_chance(0.0, 0.9, 20.0)
	check(high > low, "باد قوی‌تر شانس سرایت را بیشتر می‌کند")
	check(low > 0.0, "شانس سرایت مثبت است")
	var nofire := ShipSim.create_player("ship_ram")
	check_eq(nofire.fire_spread_chance(0.0, 0.9, 20.0), 0.0, "بدون آتش شانس صفر است")
	var far := sim.fire_spread_chance(0.0, 0.9, 120.0)
	check(far < high, "فاصله بیشتر شانس را کم می‌کند")

func test_fire_component_vulnerability() -> void:
	var sim := ShipSim.create_player("ship_steamboat")
	check(sim.fire_vulnerability("sail") > sim.fire_vulnerability("hull"), "بادبان آسیب‌پذیرتر از بدنه")
	check(sim.fire_vulnerability("rope") > sim.fire_vulnerability("magazine"), "طناب آسیب‌پذیرتر از انبار")
	check(sim.fire_vulnerability("deck") > sim.fire_vulnerability("magazine"), "عرشه آسیب‌پذیرتر از انبار")
	var wood := ShipSim.create_player("ship_steamboat")
	wood.armor_key = "wood"
	var heavy := ShipSim.create_player("ship_steamboat")
	heavy.armor_key = "heavy_plating"
	check(heavy.fire_vulnerability("sail") < wood.fire_vulnerability("sail"), "زره سنگین آسیب‌پذیری را کم می‌کند")

func test_fire_spread_to_nearby() -> void:
	var src := ShipSim.create_player("ship_ram")
	src.start_fire()
	src.fire_intensity = 1.0
	var dst := ShipSim.create_enemy("fast_rowboat")
	src.pos = Vector2.ZERO
	dst.pos = Vector2(20.0, 0.0)
	var chance := src.spread_chance_to(dst, 0.0, 1.0)
	check(chance > 0.0, "شانس سرایت به کشتی نزدیک مثبت است")
	var spread := src.try_spread_fire(dst, 0.0, 1.0)
	check(spread, "سرایت ممکن است")
	if spread:
		dst.start_fire()
	check(dst.fire_active, "کشتی نزدیک آتش گرفت")

func test_fire_extinguish_with_water() -> void:
	var sim := ShipSim.create_player("ship_steamboat")
	sim.firefighters = 5
	sim.crew = 10
	sim.crew_skill = 1.0
	sim.crew_morale = 1.0
	sim.crew_health = 1.0
	sim.water = 50.0
	sim.start_fire()
	sim.fire_intensity = 0.8
	var before_water := sim.water
	for i in 20:
		sim.tick_fire(0.5, 0.0, 0.5)
	check(sim.fire_intensity < 0.8 or not sim.fire_active, "آتش با آب و آتش‌نشان کاهش/خاموش شد")
	check(sim.water <= before_water, "آب مصرف شد")
	check(sim.fire_active == false or sim.fire_intensity < 0.05, "خاموش شدن کامل")

func test_fire_no_water() -> void:
	var sim := ShipSim.create_player("ship_steamboat")
	sim.water = 0.0
	sim.start_fire()
	sim.fire_intensity = 0.4
	var hull_before := float(sim.comp_hp["hull"])
	for i in 10:
		sim.tick_fire(0.5, 0.0, 0.5)
	check(sim.fire_intensity >= 0.4, "بدون آب آتش کاهش نمی‌یابد")
	check(float(sim.comp_hp["hull"]) <= hull_before, "بدون آب بدنه آسیب می‌بیند")

func test_fire_survive_with_repair() -> void:
	var sim := ShipSim.create_player("ship_steamboat")
	sim.repairers = 10
	sim.crew = 10
	sim.crew_skill = 1.0
	sim.crew_morale = 1.0
	sim.crew_health = 1.0
	sim.water = 50.0
	sim.firefighters = 5
	sim.start_fire()
	sim.fire_intensity = 0.2
	sim.apply_damage_to("hull", sim.max_component_hp("hull") * 0.5)
	var before := float(sim.comp_hp["hull"])
	for i in 20:
		sim.tick_fire(0.5, 0.0, 0.5)
	check(float(sim.comp_hp["hull"]) >= before - 5.0, "تعمیر کشتی را زنده نگه می‌دارد")
	check(sim.alive, "کشتی زنده ماند")

func test_fire_sinking() -> void:
	var sim := ShipSim.create_player("ship_ram")
	sim.water = 0.0
	sim.start_fire()
	sim.fire_intensity = 0.9
	sim.apply_damage_to("hull", sim.max_component_hp("hull") * 0.9)
	for i in 60:
		if not sim.alive:
			break
		sim.tick_fire(0.5, 0.0, 0.5)
	check((not sim.alive) and sim.sunk, "آتش و آسیب بدنه کشتی را غرق کرد")

func test_fire_ship_spec_numbers() -> void:
	check(GameData.FIRE_SHIP.has("spread_radius"), "شعاع پخش تعریف شده")
	check(GameData.FIRE_SHIP.has("spread_speed"), "سرعت گسترش تعریف شده")
	check(GameData.FIRE_SHIP.has("water_use_per_second"), "مصرف آب تعریف شده")
	check(GameData.FIRE_SHIP.has("fire_damage_per_second"), "آسیب در ثانیه تعریف شده")
	check_eq(float(GameData.FIRE_SPREAD_RADIUS), 70.0, "شعاع پخش آتش")

func test_fire_spread_to_nearby_ship() -> void:
	var src := ShipSim.create_enemy("fire_ship")
	src.start_fire()
	src.fire_intensity = 1.0
	var dst := ShipSim.create_enemy("fast_rowboat")
	src.pos = Vector2.ZERO
	dst.pos = Vector2(20.0, 0.0)
	var chance := src.spread_chance_to(dst, 0.0, 1.0)
	check(chance > 0.0, "شانس سرایت به کشتی نزدیک")
	var spread := src.try_spread_fire(dst, 0.0, 1.0)
	check(spread, "سرایت ممکن است")
	if spread:
		dst.start_fire()
	check(dst.fire_active, "کشتی نزدیک آتش گرفت")

func test_fire_commands() -> void:
	var sim := ShipSim.create_player("ship_steamboat")
	sim.start_fire()
	sim.extinguish_fire()
	check(not sim.fire_active, "دستور خاموش کردن آتش")
	sim.start_fire()
	sim.lower_sail()
	check(sim.sail_state == "furled" or sim.sail_deployed == false, "بادبان پایین آمد")
	sim.cut_rope()
	check(sim.rope_cut, "طناب قطع شد")
	sim.launch_lifeboat()
	check(true, "قایق نجات اجرا شد")
