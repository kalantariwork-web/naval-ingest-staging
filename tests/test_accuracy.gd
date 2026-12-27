extends NavTestCase
## دقت: نزدیک ۸۰٪، متوسط ۶۰٪، دور ۳۵٪؛ ضرایب محیط و هدف سریع؛ محدوده ۱۰٪ تا ۹۵٪.


func test_distance_bands() -> void:
	# برد ۱۲۰ متر: نزدیک تا ۴۰، متوسط تا ۸۰، دور تا ۱۲۰
	check_eq(HitCalc.distance_band(10.0, 120.0), "near", "فاصله کم")
	check_eq(HitCalc.distance_band(40.0, 120.0), "near", "مرز نزدیک")
	check_eq(HitCalc.distance_band(40.01, 120.0), "mid", "کمی بعد از مرز نزدیک")
	check_eq(HitCalc.distance_band(80.0, 120.0), "mid", "مرز متوسط")
	check_eq(HitCalc.distance_band(80.01, 120.0), "far", "کمی بعد از مرز متوسط")
	check_eq(HitCalc.distance_band(120.0, 120.0), "far", "لبه برد")
	check_near(HitCalc.base_chance("near"), 0.80, 0.0001, "دقت پایه نزدیک")
	check_near(HitCalc.base_chance("mid"), 0.60, 0.0001, "دقت پایه متوسط")
	check_near(HitCalc.base_chance("far"), 0.35, 0.0001, "دقت پایه دور")


func test_weather_multipliers() -> void:
	check_near(HitCalc.weather_mult("clear"), 1.00, 0.0001, "آفتابی/آرام")
	check_near(HitCalc.weather_mult("cloudy"), 0.85, 0.0001, "ابری/موج متوسط")
	check_near(HitCalc.weather_mult("fog"), 0.70, 0.0001, "مه")
	check_near(HitCalc.weather_mult("storm"), 0.65, 0.0001, "طوفان")


func test_final_chance_player() -> void:
	# هدف کند (زیر ۱۰ گره)
	check_near(HitCalc.final_chance(20.0, 120.0, "clear", 5.0), 0.80, 0.0001, "نزدیک، آفتابی، هدف کند")
	check_near(HitCalc.final_chance(60.0, 120.0, "cloudy", 5.0), 0.60 * 0.85, 0.0001, "متوسط، ابری")
	check_near(HitCalc.final_chance(100.0, 120.0, "storm", 5.0), 0.35 * 0.65, 0.0001, "دور، طوفانی")
	check_near(HitCalc.final_chance(100.0, 120.0, "fog", 5.0), 0.35 * 0.70, 0.0001, "دور، مه")
	# هدف سریع (بیش از ۱۰ گره)
	check_near(HitCalc.final_chance(100.0, 120.0, "storm", 12.0), 0.35 * 0.65 * 0.85, 0.0001, "دور، طوفانی، هدف سریع")
	check_near(HitCalc.final_chance(20.0, 120.0, "cloudy", 10.0), 0.80 * 0.85, 0.0001, "سرعت دقیقاً ۱۰ گره: هدف سریع نیست")
	check_near(HitCalc.final_chance(20.0, 120.0, "cloudy", 10.1), 0.80 * 0.85 * 0.85, 0.0001, "سرعت ۱۰٫۱ گره: هدف سریع")
	check_near(HitCalc.final_chance(20.0, 180.0, "clear", 5.0), 0.80, 0.0001, "نزدیک با کمان سنگین")


func test_out_of_range_and_clamps() -> void:
	check_near(HitCalc.final_chance(120.5, 120.0, "clear", 5.0), 0.0, 0.0001, "خارج از برد: صفر")
	check_near(HitCalc.final_chance(300.0, 250.0, "clear", 5.0), 0.0, 0.0001, "خارج از برد منجنیق")
	# کف ۱۰٪
	check_near(HitCalc.enemy_chance(0.05, "storm", 12.0), 0.10, 0.0001, "دقت خیلی کم به ۱۰٪ محدود می‌شود")
	# سقف ۹۵٪
	check_near(HitCalc.enemy_chance(1.0, "clear", 5.0), 0.95, 0.0001, "دقت خیلی زیاد به ۹۵٪ محدود می‌شود")
	# دقت دشمن طبق جدول
	check_near(HitCalc.enemy_chance(0.55, "clear", 5.0), 0.55, 0.0001, "قایق پارویی سریع در هوای صاف")
	check_near(HitCalc.enemy_chance(0.70, "cloudy", 8.0), 0.70 * 0.85, 0.0001, "کشتی سنگین دزدان در هوای ابری")
	check_near(HitCalc.enemy_chance(0.65, "clear", 12.0), 0.65 * 0.85, 0.0001, "دقت ۶۵٪ در برابر هدف سریع")
	# همه خروجی‌های داخل برد در بازه مجاز هستند
	for dist in [5.0, 39.0, 41.0, 79.0, 81.0, 119.0]:
		for w in ["clear", "cloudy", "fog", "storm"]:
			for sp in [0.0, 9.0, 14.0]:
				var c := HitCalc.final_chance(dist, 120.0, w, sp)
				check(c >= 0.10 - 0.0001 and c <= 0.95 + 0.0001, "دقت در بازه مجاز: %s/%s/%s" % [str(dist), w, str(sp)])
