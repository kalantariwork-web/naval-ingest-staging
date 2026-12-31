extends NavTestCase

func test_warehouse_overflow_burns_and_reports() -> void:
	var h := Harbor.new("hrb_test", "بندر تست", 1)
	var stored := h.add("wood", 1200)
	check_eq(stored, 1000, "فقط ظرفیت ذخیره شد")
	check_eq(h.get_amount("wood"), 1000, "مازاد سوزانده شد")
	check_eq(int(h.overflow.get("wood", 0)), 200, "مازاد گزارش شد")
	check_eq(int(h.overflow_lost.get("wood", 0)), 200, "alias overflow_lost")
	check_eq(int(h.last_overflow.get("wood", 0)), 200, "alias last_overflow")
	check_eq(int(h.lost.get("wood", 0)), 200, "alias lost")
	var r := h.add_resource("wood", 50)
	check_eq(int(r["stored"]), 0, "انبار پر: ذخیره صفر")
	check_eq(int(r["lost"]), 50, "مازاد گزارش شد")
	check_eq(int(r["overflow"]), 50, "overflow در نتیجه")
	for res in GameData.RESOURCES:
		var cap := h.warehouse_capacity(str(res))
		check(cap >= 1000, "ظرفیت حداقل ۱۰۰۰ برای %s" % str(res))