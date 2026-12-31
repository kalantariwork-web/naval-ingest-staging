extends NavTestCase

func test_ship_upgrade_requires_shipyard() -> void:
	var gs := GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	gs.harbor.buildings["shipyard"] = 0
	check(not gs.can_upgrade_ship(sid), "بدون کشتی‌سازی نمی‌شود")
	gs.harbor.buildings["shipyard"] = 2
	gs.harbor.stock["coin"] = 10000
	gs.harbor.stock["wood"] = 100
	var before := float(gs.ships[sid]["upgrade"])
	var r := gs.upgrade_ship(sid, 0.1)
	check(bool(r["ok"]), "ارتقاء کشتی")
	check(float(gs.ships[sid]["upgrade"]) > before, "سطح ارتقاء بالا رفت")