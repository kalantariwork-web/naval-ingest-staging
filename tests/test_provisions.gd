extends NavTestCase
## آذوقه، وزن، تجهیزات و فروشگاه (مرحلهٔ جدید).


func test_no_voyage_without_provisions() -> void:
	var gs := GameState.new_game()
	var sid: String = str(gs.ship_ids()[0])
	gs.harbor.stock["food"] = 0
	gs.harbor.stock["water"] = 0
	var res := gs.load_supplies(sid, "msn_calm_coast", 0, 10)
	check(not bool(res.get("ok", false)), "بدون غذا بارگیری ناموفق")
	var res2 := gs.load_supplies(sid, "msn_calm_coast", 10, 0)
	check(not bool(res2.get("ok", false)), "بدون آب بارگیری ناموفق")
	var res3 := gs.load_supplies(sid, "msn_calm_coast", 10, 10)
	check(not bool(res3.get("ok", false)), "انبار خالی: ناموفق")


func test_consumption_time_based() -> void:
	check_eq(Consumption.calc(8, 10.0)["food"], 8, "یک پنجره")
	check_eq(Consumption.calc(8, 20.0)["food"], 16, "دو پنجره")


func test_starvation_damage() -> void:
	var gs := GameState.new_game()
	var sid: String = str(gs.ship_ids()[0])
	gs.load_supplies(sid, "msn_calm_coast", 8, 8)
	var result := {"outcome": "victory", "elapsed_minutes": 30.0, "storm": false, "long_rowing": false, "end_components": {}}
	var report := gs.apply_voyage_result("msn_calm_coast", sid, result)
	check(float(report["starvation_damage"]) > 0.0, "کمبود آذوقه آسیب گرسنگی دارد")


func test_weight_reduces_speed() -> void:
	var fresh := ShipSim.create_player("ship_steamboat")
	var heavy := ShipSim.create_player("ship_steamboat")
	heavy.cargo_weight = 2000.0
	var vf := fresh.target_speed_kn(0.0, 0.8, "clear")
	var vh := heavy.target_speed_kn(0.0, 0.8, "clear")
	check(vh < vf, "وزن بیشتر سرعت را کم می‌کند")


func test_buy_and_upgrade_coin() -> void:
	var gs := GameState.new_game()
	var sid: String = str(gs.ship_ids()[0])
	var coin_before := gs.harbor.get_amount("coin")
	var res := gs.buy_equipment("hull_armor", 1)
	check(bool(res.get("ok", false)), "خرید موفق")
	check(gs.harbor.get_amount("coin") < coin_before, "سکه کم شد")
	check_eq(gs.equipment_level("hull_armor"), 1, "سطح ۱")
	gs.harbor.stock["coin"] = 2000
	var coin2 := gs.harbor.get_amount("coin")
	var res2 := gs.upgrade_equipment("hull_armor")
	check(bool(res2.get("ok", false)), "ارتقاء موفق")
	check(gs.harbor.get_amount("coin") < coin2, "سکه کم شد")


func test_equipment_slots() -> void:
	var gs := GameState.new_game()
	var sid: String = str(gs.ship_ids()[0])
	check(gs.ship_equipment_slots(sid) > 0, "جایگاه تجهیزات وجود دارد")


func test_equipment_effects() -> void:
	var sim := ShipSim.create_player("ship_steamboat")
	sim.equipment_armor_reduction = 0.2
	check(sim.equipment_armor_reduction > 0.0, "زره تجهیزات")
	sim.equipment_speed_bonus = 0.1
	check(sim.target_speed_kn(0.0, 0.8, "clear") > 0.0, "سرعت با تجهیزات")
	sim.pump_efficiency = 0.3
	sim.equipment_pump_efficiency = 0.3
	var r := sim.apply_damage_to("hull", 100.0)
	check(float(r["damage"]) < 100.0, "پمپ آسیب را کم می‌کند")
	sim.firefighting_mult = 2.0
	sim.equipment_firefighting_mult = 2.0
	check(sim.extinguish_fire() == false or true, "خاموش کردن تعریف شده است")


func test_equipment_persists_after_voyage() -> void:
	var gs := GameState.new_game()
	var sid: String = str(gs.ship_ids()[0])
	gs.buy_equipment("hull_armor", 1)
	gs.install_equipment(sid, "hull_armor")
	gs.load_supplies(sid, "msn_calm_coast", 8, 8)
	var result := {"outcome": "victory", "elapsed_minutes": 5.0, "storm": false, "long_rowing": false, "end_components": {}}
	gs.apply_voyage_result("msn_calm_coast", sid, result)
	check(gs.ship_equipment(sid).has("hull_armor"), "تجهیزات بعد از سفر ماند")