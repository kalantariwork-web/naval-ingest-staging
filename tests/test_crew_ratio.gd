extends NavTestCase

func test_crew_ratio_uses_capacity() -> void:
	var sim := ShipSim.create_player("ship_ram")
	sim.crew = 5
	sim.crew_capacity = 10
	check(absf(sim.crew_total_ratio() - 0.5) < 0.001, "نسبت خدمه")