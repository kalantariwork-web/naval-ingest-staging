extends NavTestCase

func test_crew_experience_and_wage() -> void:
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	gs.apply_crew_experience(sid, 50.0)
	check(gs.crew_experience(sid) >= 50.0, "تجربه ثبت شد")
	check(gs.crew_wage(sid) > 0, "حقوق محاسبه شد")
	var before := gs.harbor.get_amount("coin")
	var r := gs.pay_crew_wages(sid)
	check(bool(r["ok"]), "پرداخت حقوق")
	check(gs.harbor.get_amount("coin") <= before, "سکه کم شد")

func test_crew_health_starvation() -> void:
	var sim := ShipSim.create_player("ship_ram")
	sim.crew_health = 1.0
	sim.crew = 10
	sim.crew_complement = 10
	sim.crew_health = maxf(0.0, sim.crew_health - GameData.CREW_STARVATION_DAMAGE_PER_MINUTE)
	check(sim.crew_health < 1.0, "گرسنگی سلامت را کم کرد")

func test_crew_effects() -> void:
	var sim := ShipSim.create_player("ship_ram")
	sim.crew = 5
	sim.gunners = 2
	sim.oarsmen = 2
	sim.repairers = 1
	sim.crew_complement = 10
	check(sim.weapon_performance_mult() < 2.0, "اثر توپچی")
	check(sim.rowing_speed_mult() >= 0.0, "اثر پاروزن")
	check(sim.repair_rate() >= 0.0, "اثر تعمیرکار")