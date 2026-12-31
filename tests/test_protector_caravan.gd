extends NavTestCase

func test_protector_uses_caravan() -> void:
	var protector := ShipSim.create_enemy("protector")
	var player := ShipSim.create_player("ship_ram")
	var trader := ShipSim.create_trader("merchant_transport")
	player.pos = Vector2(300.0, 0.0)
	trader.pos = Vector2(40.0, 0.0)
	protector.pos = Vector2(0.0, 0.0)
	var d := EnemyAI.decide(protector, player, 0.0, 0.8, "clear", trader)
	check(str(d["state"]) in ["approach", "defend"], "محافظ به کاروان واکنش دارد")