extends NavTestCase

func test_harbor_building_upgrade() -> void:
	var h := Harbor.new("hrb", "بندر", 1)
	h.stock["coin"] = 10000
	h.stock["wood"] = 10000
	check_eq(h.building_level("dock"), 1, "اسکله سطح ۱")
	# پیش‌نیاز: بدون اسکله سطح ۲ شکست
	var r0 := h.upgrade_building("shipyard")
	check(not bool(r0["ok"]), "کشتی‌سازی بدون پیش‌نیاز نمی‌شود")
	var r := h.upgrade_building("dock")
	check(bool(r["ok"]), "ارتقاء اسکله")
	check_eq(h.building_level("dock"), 2, "اسکله سطح ۲")
	var r2 := h.upgrade_building("shipyard")
	check(bool(r2["ok"]), "کشتی‌سازی با پیش‌نیاز")
	check(GameData.building_prerequisites("shipyard").size() > 0, "پیش‌نیاز تعریف شده")
	check(GameData.BUILDING_ORDER.size() == 9, "۹ ساختمان")