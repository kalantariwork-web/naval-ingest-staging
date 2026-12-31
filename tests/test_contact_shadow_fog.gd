extends NavTestCase

func test_contact_shadow_fog() -> void:
	var port := preload("res://scenes/port/Port.tscn").instantiate()
	port._ready()
	check(port._sun != null, "port sun")
	check(port._sun.shadow_bias <= 0.05, "port contact shadow bias")
	check(port._sun.light_angular_distance > 0.0, "port soft shadow")
	check(port._env != null and port._env.environment != null, "port env")
	check(port._env.environment.fog_enabled, "port fog enabled")
	check(port._env.environment.fog_depth_begin >= 0.0, "port fog depth")
	var sea_scene := preload("res://scenes/sea/Sea.tscn")
	# sea setup needs session; skip env read if unavailable
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	gs.load_supplies(sid, "msn_calm_coast", 10, 10)
	var session := VoyageSession.new()
	session.start("msn_calm_coast", gs, sid)
	var sea = sea_scene.instantiate()
	sea.setup(session)
	check(sea._sun.shadow_bias <= 0.05, "sea contact shadow bias")
	check(sea._env.environment.fog_enabled, "sea fog enabled")