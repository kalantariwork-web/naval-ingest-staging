extends NavTestCase

func test_voyage_resume_state() -> void:
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	gs.load_supplies(sid, "msn_calm_coast", 10, 10)
	var session := VoyageSession.new()
	session.start("msn_calm_coast", gs, sid)
	session.weather.weather_key = "storm"
	session.weather.weather_changes = 3
	session.enemies[0].pos = Vector2(12.0, 34.0)
	var d := session.to_dict()
	var resumed := VoyageSession.new()
	resumed.from_dict(d, gs, sid)
	check(resumed.weather.weather_key == "storm", "weather restored")
	check(resumed.weather.weather_changes == 3, "weather changes restored")
	check(resumed.enemies.size() == session.enemies.size(), "enemies restored")
	if resumed.enemies.size() > 0:
		check(resumed.enemies[0].pos.distance_to(Vector2(12.0, 34.0)) < 0.001, "enemy pos restored")
	check(resumed.waves.size() == session.waves.size(), "waves restored")