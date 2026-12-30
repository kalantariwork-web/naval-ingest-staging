extends NavTestCase
## انبار بندر، بارگیری، غنیمت، غرق شدن، تعمیر و شناسه‌ها.


func _state_with_ship(ship_class: String) -> GameState:
	var gs := GameState.new_game()
	for sid in gs.ship_ids():
		if str(gs.ships[sid]["class"]) == GameData.resolve_ship_class(ship_class):
			gs.active_ship_id = str(sid)
	return gs


func test_harbor_capacity_and_overflow() -> void:
	var h := Harbor.new("hrb_test", "بندر تست", 1)
	check_near(h.daily_cap("wood"), 100.0, 0.001, "سقف روزانه چوب سطح ۱")
	check_eq(h.warehouse_capacity("wood"), 1000, "ظرفیت انبار چوب سطح ۱ = max(1000, 300)")
	check_eq(h.warehouse_capacity("coin"), 1000, "ظرفیت انبار سکه سطح ۱ = max(1000, 600)")
	var stored := h.add("wood", 1200)
	check_eq(stored, 1000, "فقط ۱۰۰۰ واحد ذخیره شد")
	check_eq(h.get_amount("wood"), 1000, "مازاد از بین رفت")
	var h30 := Harbor.new("hrb_test30", "بندر تست", 30)
	check_near(h30.daily_cap("wood"), 500000.0, 0.5, "سقف روزانه چوب سطح ۳۰")
	check_near(h30.daily_cap("coin"), 1000000.0, 0.5, "سقف روزانه سکه سطح ۳۰")
	check_eq(h30.warehouse_capacity("cloth"), 300000, "ظرفیت انبار پارچه سطح ۳۰")


func test_sink_loss_is_half() -> void:
	var r := Rewards.apply_sink_loss({"food": 100, "water": 30, "coin": 160})
	check_eq(int(r["kept"]["food"]), 50, "۵۰٪ غذا ماند")
	check_eq(int(r["lost"]["food"]), 50, "۵۰٪ غذا از بین رفت")
	check_eq(int(r["kept"]["water"]), 15, "۵۰٪ آب ماند")
	check_eq(int(r["kept"]["coin"]), 80, "۵۰٪ سکه ماند")
	var odd := Rewards.apply_sink_loss({"wood": 5})
	check_eq(int(odd["kept"]["wood"]) + int(odd["lost"]["wood"]), 5, "مجموع ثابت می‌ماند")
	check_eq(int(odd["kept"]["wood"]), 3, "مقدار فرد رو به بالا")


func test_repair_cost() -> void:
	check_eq(Rewards.repair_cost(0.0), 0, "بدون آسیب")
	check_eq(Rewards.repair_cost(100.0), 25, "۱۰۰ HP = ۲۵ سکه")
	check_eq(Rewards.repair_cost(101.0), 26, "۱۰۱ HP = ۲۶ سکه (رو به بالا)")


func test_load_supplies() -> void:
	var gs := _state_with_ship("light")
	var sid := gs.active_ship_id
	var food_before := gs.harbor.get_amount("food")
	var water_before := gs.harbor.get_amount("water")
	var need := gs.planned_supplies(sid, "msn_calm_coast")
	check_eq(int(need["food"]), 8 * 3, "خدمه ۸ نفره، ۳۰ دقیقه برنامه = ۳ پنجره")
	check_eq(int(need["water"]), 24, "آب هم‌اندازه غذا")
	var res := gs.load_supplies(sid, "msn_calm_coast")
	check(bool(res["ok"]), "بارگیری موفق")
	check_eq(gs.harbor.get_amount("food"), food_before - 24, "غذا از انبار کم شد")
	check_eq(gs.harbor.get_amount("water"), water_before - 24, "آب از انبار کم شد")
	check_eq(int(gs.ships[sid]["load"]["food"]), 24, "غذا روی کشتی بارگیری شد")
	# مأموریت طوفانی: ۲۵٪ بیشتر
	var storm_need := gs.planned_supplies(sid, "msn_pirate_ambush")
	check_eq(int(storm_need["food"]), int(ceil(8.0 * 3.0 * 1.25)), "آذوقه مأموریت طوفانی ۲۵٪ بیشتر")
	# کمبود انبار
	gs.harbor.stock["food"] = 0
	var sid2 := ""
	for s in gs.ship_ids():
		if str(gs.ships[s]["class"]) == "ship_catapult":
			sid2 = str(s)
	var fail := gs.load_supplies(sid2, "msn_calm_coast")
	check(not bool(fail["ok"]), "بدون غذا بارگیری ناموفق است")
	check_eq(int(gs.ships[sid2]["load"]["food"]), 0, "چیزی بارگیری نشد")


func _victory_result(elapsed_minutes := 25.0, storm := false, long_row := false) -> Dictionary:
	return {"outcome": "victory", "elapsed_minutes": elapsed_minutes, "storm": storm, "long_rowing": long_row, "end_components": {}}


func test_victory_result_rewards_and_consumption() -> void:
	var gs := _state_with_ship("light")
	var sid := gs.active_ship_id
	var load_res := gs.load_supplies(sid, "msn_calm_coast")
	check(bool(load_res["ok"]), "بارگیری")
	var coin_before := gs.harbor.get_amount("coin")
	var wood_before := gs.harbor.get_amount("wood")
	var food_before := gs.harbor.get_amount("food")
	var report := gs.apply_voyage_result("msn_calm_coast", sid, _victory_result(25.0))
	check_eq(str(report["outcome"]), "victory", "نتیجه پیروزی")
	# مصرف: ۸ خدمه × ceil(2.5)=3 = 24 (کل بار ۲۴) → باقیمانده صفر
	check_eq(int(report["consumption"]["food"]), 24, "مصرف غذا ۲۴")
	check_eq(int(report["supplies_returned"]["food"]), 0, "آذوقه‌ای برنگشت")
	# غنیمت: سکه ۱۶۰، چوب ۳۰، غذا ۲۰
	check_eq(int(report["loot_stored"]["coin"]), 160, "سکه غنیمت")
	check_eq(gs.harbor.get_amount("coin"), coin_before + 160, "سکه به انبار اضافه شد")
	check_eq(gs.harbor.get_amount("wood"), wood_before + 30, "چوب به انبار اضافه شد")
	check_eq(gs.harbor.get_amount("food"), food_before + 20, "غنیمت غذا به انبار اضافه شد")
	check_eq(gs.reward_transactions.size(), 1, "تراکنش غنیمت ثبت شد")
	var txn: Dictionary = gs.reward_transactions[0]
	check(str(txn["id"]).begins_with("txn_"), "شناسه تراکنش با txn_ شروع می‌شود")
	check_eq(str(txn["mission_id"]), "msn_calm_coast", "شناسه مأموریت در تراکنش")
	check_eq(str(txn["ship_id"]), sid, "شناسه کشتی در تراکنش")
	check_eq(int(gs.player["xp"]), 40, "تجربه پیروزی")
	check_eq(int(gs.player["missions_completed"]), 1, "شمار سفرهای موفق")
	check_eq(str(report["transaction_id"]), str(txn["id"]), "شناسه تراکنش در گزارش")
	check_eq(gs.current_mission_id, "", "مأموریت فعال پاک شد")
	check_eq(int(gs.ships[sid]["load"]["food"]), 0, "بار کشتی خالی شد")


func test_leftover_supplies_return_minus_consumption() -> void:
	var gs := _state_with_ship("light")
	var sid := gs.active_ship_id
	gs.load_supplies(sid, "msn_calm_coast")
	var food_before := gs.harbor.get_amount("food")
	# ۱۲ دقیقه → ceil(1.2)=2 → 16 مصرف؛ ۲۴-۱۶=۸ برمی‌گردد
	var report := gs.apply_voyage_result("msn_calm_coast", sid, _victory_result(12.0))
	check_eq(int(report["consumption"]["food"]), 16, "مصرف ۱۲ دقیقه")
	check_eq(int(report["supplies_returned"]["food"]), 8, "۸ واحد غذا برگشت")
	check_eq(gs.harbor.get_amount("food"), food_before + 8 + 20, "۸ غذای برگشتی + ۲۰ غنیمت غذا")


func test_shortage_causes_starvation_damage() -> void:
	var gs := _state_with_ship("light")
	var sid := gs.active_ship_id
	gs.load_supplies(sid, "msn_calm_coast")
	var report := gs.apply_voyage_result("msn_calm_coast", sid, _victory_result(45.0, true))
	# بار ۲۴ هر کدام؛ مصرف: ۸ × ceil(4.5)=5 = 40، طوفان ۲۵٪ → ۵۰
	check_eq(int(report["consumption"]["food"]), 50, "مصرف طوفانی ۴۵ دقیقه")
	check_eq(int(report["shortage"]["food"]), 26, "کمبود غذا ۲۶")
	check_eq(int(report["shortage"]["water"]), 26, "کمبود آب ۲۶")
	check_near(float(report["starvation_damage"]), 26.0 * 5.0 * 2.0, 0.01, "آسیب گرسنگی به بدنه")
	check_near(float(gs.ships[sid]["components"]["hull"]), 800.0 - 260.0, 0.01, "بدنه در گزارش نهایی کم شد")


func test_sunk_result_recovers_ship_and_loses_half_cargo() -> void:
	var gs := _state_with_ship("merchant")
	var sid := gs.active_ship_id
	gs.load_supplies(sid, "msn_calm_coast")
	var end_components: Dictionary = gs.ships[sid]["components"].duplicate()
	end_components["hull"] = 0.0
	end_components["sail"] = 100.0
	var result := {"outcome": "sunk", "elapsed_minutes": 12.0, "storm": false, "long_rowing": false, "end_components": end_components}
	var coin_before := gs.harbor.get_amount("coin")
	var report := gs.apply_voyage_result("msn_calm_coast", sid, result, end_components)
	check_eq(str(report["outcome"]), "sunk", "نتیجه غرق شدن")
	var ship: Dictionary = gs.ships[sid]
	check_near(float(ship["components"]["hull"]), ceil(2000.0 * 0.15), 0.01, "بدنه در بندر با ۱۵٪ جان بازیابی شد")
	check_near(float(ship["components"]["sail"]), 100.0, 0.01, "سایر اجزا همان‌طور که بودند ماندند")
	check_near(float(ship["components"]["mast"]), 600.0, 0.01, "دکل آسیب‌ندیده حفظ شد (تجهیزات دائمی)")
	check_eq(int(ship["upgrade"] == 1.0), 1, "ارتقا حفظ شد")
	# مصرف: ۲۰ خدمه × ceil(1.2)=2 = 40؛ بار ۶۰ (۳ پنجره) → باقیمانده ۲۰ → نصف (۱۰) برمی‌گردد، نصف (۱۰) از بین می‌رود
	check_eq(int(gs.ships[sid]["load"]["food"]), 0, "بار کشتی پس از غرق شدن خالی شد")
	check_eq(int(report["consumption"]["food"]), 40, "مصرف ۲۰ خدمه در ۱۲ دقیقه")
	check_eq(int(report["supplies_lost"]["food"]), 10, "نصف غذای باقیمانده از بین رفت")
	check_eq(int(report["supplies_returned"]["food"]), 10, "نصف دیگر برگشت")
	# غنیمت: نصف
	check_eq(int(report["loot_stored"]["coin"]), 80, "نصف سکه غنیمت")
	check_eq(gs.harbor.get_amount("coin"), coin_before + 80, "سکه به انبار رسید")
	check_eq(int(report["loot_lost"]["coin"]), 80, "نصف دیگر سکه از بین رفت")
	check(str(report["transaction_id"]).begins_with("txn_"), "تراکنش غنیمت برای غرق شدن هم ثبت شد")


func test_warehouse_cap_and_loot_overflow() -> void:
	var gs := _state_with_ship("light")
	var sid := gs.active_ship_id
	gs.load_supplies(sid, "msn_pirate_ambush")
	var coin_before := gs.harbor.get_amount("coin")
	var result := {"outcome": "victory", "elapsed_minutes": 20.0, "storm": true, "long_rowing": false, "end_components": {}}
	var report := gs.apply_voyage_result("msn_pirate_ambush", sid, result)
	# کالاهای غنیمت این مأموریت ۷۵ واحد است و در ظرفیت بار کشتی سبک (۱۰۰) جا می‌شود
	var stored_goods := 0
	for r in report["loot_stored"]:
		if str(r) != "coin":
			stored_goods += int(report["loot_stored"][str(r)])
	check_eq(stored_goods, 75, "همه ۷۵ واحد کالا ذخیره شد")
	check_eq(int(report["loot_stored"]["coin"]), 400, "سکه در ظرفیت بار حساب نمی‌شود و تا سقف انبار ذخیره شد")
	check_eq(int(report["loot_lost"]["coin"]), 380, "مازاد سکه بر ظرفیت انبار (۱۰۰۰) از بین رفت")
	check_eq(int(report["overflow"]["coin"]), 380, "سرریز انبار گزارش شد")
	check_eq(gs.harbor.get_amount("coin"), coin_before + 780 - 380, "سکه ذخیره‌شده تا سقف انبار")
	check_eq(gs.harbor.get_amount("coin"), gs.harbor.warehouse_capacity("coin"), "انبار سکه پر شد")


func test_retreat_has_no_loot() -> void:
	var gs := _state_with_ship("light")
	var sid := gs.active_ship_id
	gs.load_supplies(sid, "msn_calm_coast")
	var coin_before := gs.harbor.get_amount("coin")
	var result := {"outcome": "retreat", "elapsed_minutes": 15.0, "storm": false, "long_rowing": false, "end_components": {}}
	var report := gs.apply_voyage_result("msn_calm_coast", sid, result)
	check(report["loot_stored"].is_empty(), "بدون غنیمت")
	check_eq(gs.harbor.get_amount("coin"), coin_before, "سکه‌ای اضافه نشد")
	check_eq(int(report["consumption"]["food"]), 16, "مصرف سفر بازگشت")
	check_eq(int(gs.player["xp"]), 0, "تجربه‌ای برای بازگشت بدون غنیمت")


func test_repair_ship_full_and_partial() -> void:
	var gs := _state_with_ship("light")
	var sid := gs.active_ship_id
	# کشتی دژکوب: بدنه ۸۰۰، بادبان ۴۵۰
	gs.ships[sid]["components"]["hull"] = 700.0
	gs.ships[sid]["components"]["sail"] = 350.0
	gs.harbor.stock["coin"] = 1000
	var res := gs.repair_ship(sid)
	check(bool(res["fully_repaired"]), "تعمیر کامل")
	# آسیب: ۱۰۰ بدنه + ۱۰۰ بادبان = ۲۰۰ HP → ۵۰ سکه
	check_eq(int(res["cost"]), 50, "هزینه تعمیر کامل")
	check_near(float(res["repaired"]), 200.0, 0.001, "۲۰۰ HP تعمیر شد")
	check_near(float(gs.ships[sid]["components"]["hull"]), 800.0, 0.001, "بدنه کامل شد")
	check_eq(gs.harbor.get_amount("coin"), 950, "سکه کم شد")
	var again := gs.repair_ship(sid)
	check_eq(int(again["cost"]), 0, "کشتی سالم: هزینه صفر")
	# تعمیر ناقص با سکه کم: اول بدنه
	gs.ships[sid]["components"]["hull"] = 600.0
	gs.harbor.stock["coin"] = 10
	var partial := gs.repair_ship(sid)
	check(not bool(partial["fully_repaired"]), "تعمیر کامل نشد")
	check_eq(int(partial["cost"]), 10, "همه ۱۰ سکه خرج شد")
	check_eq(gs.harbor.get_amount("coin"), 0, "سکه صفر شد")
	check_near(float(gs.ships[sid]["components"]["hull"]), 640.0, 0.001, "۴۰ HP بدنه تعمیر شد")
	var none := gs.repair_ship(sid)
	check_eq(int(none["cost"]), 0, "بدون سکه تعمیری انجام نشد")
	check_near(float(gs.ships[sid]["components"]["hull"]), 640.0, 0.001, "وضعیت تغییر نکرد")


func test_ids_are_unique_and_prefixed() -> void:
	var seen := {}
	for i in 300:
		var id := Ids.new_id("ship")
		check(id.begins_with("shp_"), "پیشوند شناسه کشتی")
		check(not seen.has(id), "شناسه تکراری نباشد")
		seen[id] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 100:
		var id2 := Ids.new_id("transaction", rng)
		check(id2.begins_with("txn_"), "پیشوند شناسه تراکنش")
		check(not seen.has(id2), "شناسه تکراری نباشد")
		seen[id2] = true
	check(Ids.player_id().begins_with("plr_"), "پیشوند بازیکن")
	check(Ids.harbor_id().begins_with("hrb_"), "پیشوند بندر")
	check(Ids.crew_id().begins_with("cre_"), "پیشوند خدمه")
