extends NavTestCase

func test_repair_cost_and_spend() -> void:
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	var loaded := gs.load_supplies(sid, "msn_multi_wave")
	check(bool(loaded["ok"]), "بارگیری")
	var session := VoyageSession.new()
	session.start("msn_multi_wave", gs, sid, 1)
	session.enemies.clear()
	session._check_phase()
	check_eq(session.phase, "between_waves", "بین موج‌ها")
	var before := gs.harbor.get_amount("coin")
	var r := session.repair_between_waves("hull", 5.0)
	check(bool(r["ok"]), "تعمیر موفق")
	check(int(r["cost"]["coin"]) > 0, "هزینهٔ سکه")
	check(gs.harbor.get_amount("coin") < before, "سکه کم شد")
	var rc := session.repair_cost("hull", 5.0)
	check(int(rc["coin"]) > 0, "پیش‌نمایش هزینه")