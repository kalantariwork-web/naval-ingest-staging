extends NavTestCase

func test_voyage_resume_runtime() -> void:
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	gs.load_supplies(sid, "msn_calm_coast", 10, 10)
	var session := VoyageSession.new()
	session.start("msn_calm_coast", gs, sid)
	session.weather.weather_key = "storm"
	session.enemies[0].pos = Vector2(12.0, 34.0)
	var saved := session.to_dict()
	var resumed := VoyageSession.new()
	resumed.from_dict(saved, gs, sid)
	var sea := preload("res://scenes/sea/Sea.tscn").instantiate()
	sea.setup(resumed)
	check(sea.session != null, "sea session present")
	check(sea._water_mat != null, "water material present")
	check(sea._water_mat.get_shader_parameter("deep_color") != null, "water color set")
	check(resumed.enemies.size() > 0 and resumed.enemies[0].pos.distance_to(Vector2(12.0, 34.0)) < 0.001, "enemy pos on scene")
	check(resumed.weather.weather_key == "storm", "weather on scene")
	check(sea._ship_views.size() >= resumed.enemies.size() + 1, "ships built")