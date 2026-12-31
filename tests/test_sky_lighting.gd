extends NavTestCase

const SEA_SCENE := preload("res://scenes/sea/Sea.tscn")

func test_sky_lighting() -> void:
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	gs.load_supplies(sid, "msn_calm_coast", 10, 10)
	var tops := {}
	for key in ["clear", "cloudy", "storm"]:
		var session := VoyageSession.new()
		session.start("msn_calm_coast", gs, sid)
		session.weather.weather_key = key
		var sea = SEA_SCENE.instantiate()
		sea.setup(session)
		var sm: ProceduralSkyMaterial = sea._env.environment.sky.sky_material
		tops[key] = sm.sky_top_color
		check(sea._sun.rotation_degrees.x >= -35.0 and sea._sun.rotation_degrees.x <= -25.0, "sun angle %s" % key)
	check(tops["clear"] != tops["cloudy"], "clear vs cloudy sky")
	check(tops["clear"] != tops["storm"], "clear vs storm sky")
	# lantern at night
	var session_n := VoyageSession.new()
	session_n.start("msn_calm_coast", gs, sid)
	session_n.environment = "night"
	session_n.weather.weather_key = "clear"
	var sea_n = SEA_SCENE.instantiate()
	sea_n.setup(session_n)
	check(sea_n._lantern_light != null, "lantern exists")
	check(sea_n._lantern_light.light_energy > 0.0, "lantern on at night")
	# lantern off by day
	var session_d := VoyageSession.new()
	session_d.start("msn_calm_coast", gs, sid)
	session_d.environment = "clear"
	session_d.weather.weather_key = "clear"
	var sea_d = SEA_SCENE.instantiate()
	sea_d.setup(session_d)
	check(sea_d._lantern_light.light_energy <= 0.0, "lantern off by day")