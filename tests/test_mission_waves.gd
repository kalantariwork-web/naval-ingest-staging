extends NavTestCase

func _state_with_ship(ship_class: String) -> GameState:
	var gs := GameState.new_game()
	for sid in gs.ship_ids():
		if str(gs.ships[sid]["class"]) == GameData.resolve_ship_class(ship_class):
			gs.active_ship_id = str(sid)
	return gs

func test_multi_wave_mission_has_waves() -> void:
	check(GameData.MISSIONS.has("msn_multi_wave"), "مأموریت چندموجی وجود دارد")
	var waves := GameData.mission_waves("msn_multi_wave")
	check_eq(waves.size(), 2, "دو موج")
	check_eq(GameData.mission_objective_type("msn_multi_wave"), "sink_all", "نوع هدف")
	check(str(GameData.mission_reward_id("msn_multi_wave")) != "", "شناسه پاداش")
	check(str(GameData.mission_failure_rule("msn_multi_wave")) != "", "قاعده شکست")

func test_voyage_session_multi_wave() -> void:
	var gs := _state_with_ship("ship_rocketship")
	var sid := gs.active_ship_id
	var loaded := gs.load_supplies(sid, "msn_multi_wave")
	check(bool(loaded["ok"]), "بارگیری")
	var session := VoyageSession.new()
	session.start("msn_multi_wave", gs, sid, 1)
	check_eq(session.wave_count, 2, "تعداد موج‌ها")
	check_eq(session.total_waves, 2, "alias total_waves")
	check_eq(session.waves_total, 2, "alias waves_total")
	check_eq(session.current_wave, 0, "موج اول")
	check_eq(session.enemies.size(), 1, "دشمنان موج اول")
	session.spawn_wave(1)
	check_eq(session.current_wave, 1, "موج دوم")
	check_eq(session.enemies.size(), 2, "دشمنان موج دوم")
	check_eq(session.wave_index, 1, "wave_index")