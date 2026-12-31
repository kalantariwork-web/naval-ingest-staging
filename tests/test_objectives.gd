extends NavTestCase

func test_objective_types_and_results() -> void:
	check_eq(GameData.mission_objective_type("msn_trade_route"), "escort", "اسکورت")
	check_eq(GameData.mission_objective_type("msn_strait"), "reach_point", "رسیدن به نقطه")
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	var session := VoyageSession.new()
	session.start("msn_strait", gs, sid, 1)
	check_eq(session.objective_type, "reach_point", "نوع هدف جلسه")
	# رسیدن به نقطه
	session.player.pos = session.turnaround
	session._check_phase()
	check(session.objective_reached, "رسیدن ثبت شد")
	check(session.objective_met, "هدف برآورده شد")