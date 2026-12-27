extends NavTestCase
## ضریب باد بر اساس زاویه و اثر آسیب بادبان، دکل و سکان.


func test_relative_angle() -> void:
	check_near(WindModel.relative_angle_deg(0.0, 0.0), 0.0, 0.001, "هم‌جهت: صفر")
	check_near(WindModel.relative_angle_deg(deg_to_rad(10.0), deg_to_rad(350.0)), 20.0, 0.001, "عبور از ۳۶۰ درجه")
	check_near(WindModel.relative_angle_deg(deg_to_rad(350.0), deg_to_rad(10.0)), 20.0, 0.001, "برعکس هم ۲۰ درجه")
	check_near(WindModel.relative_angle_deg(deg_to_rad(0.0), deg_to_rad(180.0)), 180.0, 0.001, "باد مخالف کامل")
	check_near(WindModel.relative_angle_deg(deg_to_rad(0.0), deg_to_rad(270.0)), 90.0, 0.001, "باد جانبی")


func test_tailwind_100_to_120() -> void:
	check_near(WindModel.raw_factor(0.0), 1.20, 0.0001, "پشت سر کامل: ۱۲۰٪")
	check_near(WindModel.raw_factor(22.5), 1.10, 0.0001, "میانه پشت سر: ۱۱۰٪")
	check_near(WindModel.raw_factor(45.0), 1.00, 0.0001, "مرز ۴۵ درجه: ۱۰۰٪")
	for a in [0.0, 10.0, 20.0, 30.0, 40.0, 45.0]:
		var f := WindModel.raw_factor(a)
		check(f >= 1.0 - 0.0001 and f <= 1.2 + 0.0001, "بازه پشت سر برای %s" % str(a))
	check_eq(WindModel.sector_key_for_angle(20.0), "tail", "ناحیه پشت سر")


func test_broad_90_to_100() -> void:
	check_near(WindModel.raw_factor(67.5), 0.95, 0.0001, "میانه مایل موافق: ۹۵٪")
	check_near(WindModel.raw_factor(90.0), 0.90, 0.0001, "مرز ۹۰ درجه: ۹۰٪")
	for a in [46.0, 55.0, 70.0, 80.0, 90.0]:
		var f := WindModel.raw_factor(a)
		check(f >= 0.9 - 0.0001 and f <= 1.0 + 0.0001, "بازه مایل موافق برای %s" % str(a))
	check_eq(WindModel.sector_key_for_angle(60.0), "broad", "ناحیه مایل موافق")


func test_beam_75_to_90() -> void:
	check_near(WindModel.raw_factor(112.5), 0.825, 0.0001, "میانه جانبی: ۸۲٫۵٪")
	check_near(WindModel.raw_factor(135.0), 0.75, 0.0001, "مرز ۱۳۵ درجه: ۷۵٪")
	for a in [91.0, 100.0, 115.0, 125.0, 135.0]:
		var f := WindModel.raw_factor(a)
		check(f >= 0.75 - 0.0001 and f <= 0.9 + 0.0001, "بازه جانبی برای %s" % str(a))
	check_eq(WindModel.sector_key_for_angle(110.0), "beam", "ناحیه جانبی")


func test_headwind_45_to_65() -> void:
	check_near(WindModel.raw_factor(135.01), 0.65, 0.001, "شروع باد مخالف: ۶۵٪")
	check_near(WindModel.raw_factor(157.5), 0.55, 0.0001, "میانه مخالف: ۵۵٪")
	check_near(WindModel.raw_factor(180.0), 0.45, 0.0001, "مخالف کامل: ۴۵٪")
	for a in [136.0, 145.0, 160.0, 170.0, 180.0]:
		var f := WindModel.raw_factor(a)
		check(f >= 0.45 - 0.0001 and f <= 0.65 + 0.0001, "بازه مخالف برای %s" % str(a))
	check_eq(WindModel.sector_key_for_angle(170.0), "head", "ناحیه مخالف")


func test_weak_wind_30_to_40() -> void:
	var min_f := WindModel.wind_factor(0.0, PI, 0.0)
	check_near(min_f, 0.30, 0.0001, "باد خیلی ضعیف: ۳۰٪")
	var mid_f := WindModel.wind_factor(0.0, 0.0, WindModel.WEAK_WIND_THRESHOLD * 0.5)
	check_near(mid_f, 0.35, 0.0001, "میانه باد ضعیف: ۳۵٪")
	var max_f := WindModel.wind_factor(0.0, 0.0, WindModel.WEAK_WIND_THRESHOLD)
	check_near(max_f, 0.40, 0.0001, "مرز باد ضعیف: ۴۰٪")
	check(WindModel.wind_factor(0.0, PI, 0.1) >= 0.30 - 0.0001 and WindModel.wind_factor(0.0, PI, 0.1) <= 0.40 + 0.0001, "در باد ضعیف جهت مهم نیست و ضریب بین ۳۰ تا ۴۰ است")
	check(not WindModel.is_weak_wind(0.36), "بالاتر از آستانه: باد ضعیف نیست")
	check_near(WindModel.wind_factor(0.0, 0.0, 0.5), 1.20, 0.0001, "باد معمولی پشت سر: ۱۲۰٪")


func test_component_damage_factors() -> void:
	check_near(WindModel.sail_factor(1.0), 1.0, 0.0001, "بادبان سالم")
	check_near(WindModel.sail_factor(0.5), 0.65, 0.0001, "بادبان نیمه‌سالم")
	check_near(WindModel.sail_factor(0.0), 0.30, 0.0001, "بادبان از بین رفته")
	check_near(WindModel.mast_factor(1.0), 1.0, 0.0001, "دکل سالم")
	check_near(WindModel.mast_factor(0.5), 0.675, 0.0001, "دکل نیمه‌سالم")
	check_near(WindModel.mast_factor(0.0), 0.35, 0.0001, "دکل از بین رفته")
	check_near(WindModel.rudder_factor(1.0), 1.0, 0.0001, "سکان سالم")
	check_near(WindModel.rudder_factor(0.0), 0.25, 0.0001, "سکان خراب")
	check(WindModel.sail_factor(0.5) < WindModel.sail_factor(0.9), "آسیب بیشتر بادبان = سرعت کمتر")
	check_near(WindModel.sail_propulsion(0.0, 0.0, 0.8, 0.5, 1.0), 1.2 * 0.65, 0.0001, "ضریب ترکیبی بادبان و دکل")
	check_near(WindModel.oar_propulsion(), 0.42, 0.0001, "ضریب پارو")
