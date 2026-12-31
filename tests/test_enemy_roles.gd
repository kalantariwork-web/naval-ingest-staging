extends NavTestCase

func test_enemy_roles() -> void:
	check_eq(GameData.ENEMY_ROLE_ORDER.size(), 6, "شش نقش")
	var e := ShipSim.create_enemy("fast_rowboat")
	check_eq(EnemyAI.role(e), "chaser", "قایق تندرو تعقیب‌گر")
	var a := ShipSim.create_enemy("archer_boat")
	check_eq(EnemyAI.role(a), "sniper", "کماندار تیرانداز")
	var f := ShipSim.create_enemy("fire_ship")
	check_eq(EnemyAI.role(f), "ambusher", "آتش‌زا کمین‌گر")
	# رفتار قابل تشخیص
	var target := ShipSim.create_player("ship_ram")
	target.pos = Vector2(120.0, 0.0)
	var d := EnemyAI.decide(a, target, 0.0, 0.8, "clear")
	check(str(d["state"]) in ["attack", "pursuit", "approach"], "تیرانداز واکنش دارد")