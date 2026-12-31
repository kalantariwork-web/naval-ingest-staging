extends NavTestCase

func test_ui_small_screen_touch() -> void:
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	gs.load_supplies(sid, "msn_calm_coast", 10, 10)
	var session := VoyageSession.new()
	session.start("msn_calm_coast", gs, sid)
	var hud := preload("res://scenes/ui/HUD.tscn").instantiate()
	hud.setup(session, null)
	hud._refresh()
	check(hud._btn_exit != null, "exit button exists")
	check(hud._btn_exit.custom_minimum_size.y >= 44.0, "exit button touch height")
	check(hud._btn_exit.custom_minimum_size.x >= 44.0, "exit button touch width")