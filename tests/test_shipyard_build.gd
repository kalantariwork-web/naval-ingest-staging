extends NavTestCase

func test_shipyard_build_requires_level_and_resources() -> void:
	var gs := GameState.new_game()
	gs.harbor.buildings["shipyard"] = 0
	check(not gs.can_build_ship("ship_ram"), "بدون کشتی‌سازی نمی‌شود")
	gs.harbor.buildings["shipyard"] = 1
	gs.harbor.stock["coin"] = 10000
	gs.harbor.stock["wood"] = 100
	var r := gs.build_ship("ship_ram")
	check(bool(r["ok"]), "ساخت کشتی")
	check(gs.ships.has(str(r["ship_id"])), "کشتی اضافه شد")
	check(int(gs.shipyard_level_required("ship_ram")) == 1, "پیش‌نیاز سطح")