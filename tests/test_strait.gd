extends NavTestCase

func test_strait_has_walls() -> void:
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	var session := VoyageSession.new()
	session.start("msn_strait", gs, sid, 1)
	check_eq(session.environment, "strait", "محیط تنگه")
	var found := false
	for o in session.obstacles:
		if str(o.get("kind", "")) == "strait_wall":
			found = true
			break
	check(found, "دیوار تنگه وجود دارد")
	check(session.obstacles.size() > 10, "موانع تنگه اضافه شدند")