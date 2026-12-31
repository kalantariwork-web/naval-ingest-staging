extends NavTestCase

func _state_with_ship(ship_class: String) -> GameState:
	var gs := GameState.new_game()
	for sid in gs.ship_ids():
		if str(gs.ships[sid]["class"]) == GameData.resolve_ship_class(ship_class):
			gs.active_ship_id = str(sid)
	return gs

func test_between_wave_repair_and_reload() -> void:
	var gs := _state_with_ship("ship_rocketship")
	var sid := gs.active_ship_id
	var loaded := gs.load_supplies(sid, "msn_multi_wave")
	check(bool(loaded["ok"]), "بارگیری")
	var session := VoyageSession.new()
	session.start("msn_multi_wave", gs, sid, 1)
	session.enemies.clear()
	session._check_phase()
	check_eq(session.phase, "between_waves", "فاز بین موج‌ها")
	check(session.between_wave_repair_available, "فرصت تعمیر فعال")
	var r := session.repair_between_waves("hull", 5.0)
	check(bool(r["ok"]), "تعمیر موفق")
	var rr := session.reload_weapons()
	check(bool(rr["ok"]), "بارگذاری سلاح")
	var rs := session.resupply_between_waves(2, 3)
	check(bool(rs["ok"]), "بارگیری آذوقه")
	session.wave_break_left = 0.0
	session.update(0.1)
	check_eq(session.phase, "combat", "موج بعدی شروع شد")
	check_eq(session.current_wave, 1, "موج دوم")