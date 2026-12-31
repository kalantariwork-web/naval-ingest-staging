extends NavTestCase

func test_weather_warning_hud() -> void:
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	gs.load_supplies(sid, "msn_calm_coast", 10, 10)
	var session := VoyageSession.new()
	session.start("msn_calm_coast", gs, sid)
	session.weather._weather_timer = 10.0
	var hud := preload("res://scenes/ui/HUD.tscn").instantiate()
	hud.setup(session, null)
	hud._refresh()
	check(hud._lbl_weather_warning.text != "", "warning shown")