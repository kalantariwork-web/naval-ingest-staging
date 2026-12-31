extends NavTestCase

func test_crew_experience_persists() -> void:
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	gs.apply_crew_experience(sid, 123.0)
	gs.ships[sid]["crew_health"] = 0.7
	var path := "user://test_crew_exp.json"
	SaveManager.save_state(gs, path)
	var loaded := SaveManager.load_state(path)
	check(loaded != null, "بارگذاری")
	check(absf(loaded.crew_experience(sid) - 123.0) < 0.001, "تجربه ماند")
	check(absf(float(loaded.ships[sid].get("crew_health", 1.0)) - 0.7) < 0.001, "سلامت ماند")
	SaveManager.delete_save(path)