extends NavTestCase
## فرمول مصرف: Q = N × max(1, ceil(T / 10))، طوفان یا پاروزدن طولانی ۲۵٪ بیشتر.


func test_minimum_one_per_crew() -> void:
	check_eq(Consumption.units(8, 0.0), 8, "سفر صفر دقیقه‌ای: حداقل یک وعده برای هر خدمه")
	check_eq(Consumption.units(8, 0.5), 8, "سفر نیم دقیقه‌ای")
	check_eq(Consumption.units(8, 10.0), 8, "سفر دقیقاً ۱۰ دقیقه: یک پنجره")
	check_eq(Consumption.units(20, 1.0), 20, "خدمه ۲۰ نفره، سفر کوتاه")


func test_windows_round_up() -> void:
	check_eq(Consumption.units(8, 10.01), 16, "کمی بیش از ۱۰ دقیقه: دو پنجره")
	check_eq(Consumption.units(8, 12.0), 16, "۱۲ دقیقه: دو پنجره")
	check_eq(Consumption.units(8, 20.0), 16, "۲۰ دقیقه: دو پنجره")
	check_eq(Consumption.units(8, 25.0), 24, "۲۵ دقیقه: سه پنجره")
	check_eq(Consumption.units(20, 25.0), 60, "خدمه ۲۰ نفره، ۲۵ دقیقه")
	check_eq(Consumption.units(30, 30.01), 120, "خدمه ۳۰ نفره، کمی بیش از ۳۰ دقیقه")


func test_storm_and_long_rowing_extra_25_percent() -> void:
	# پایه ۱۶؛ ۱۶ × ۱٫۲۵ = ۲۰
	check_eq(Consumption.units(8, 12.0, true, false), 20, "طوفان: ۲۵٪ بیشتر")
	check_eq(Consumption.units(8, 12.0, false, true), 20, "پاروزدن طولانی: ۲۵٪ بیشتر")
	check_eq(Consumption.units(8, 12.0, true, true), 20, "هر دو با هم: یک بار ۲۵٪")
	# پایه ۸؛ ۸ × ۱٫۲۵ = ۱۰
	check_eq(Consumption.units(8, 5.0, true, false), 10, "طوفان در سفر کوتاه")
	# پایه ۲۴؛ ۲۴ × ۱٫۲۵ = ۳۰
	check_eq(Consumption.units(8, 25.0, true, false), 30, "طوفان با سه پنجره")
	# گرد شدن به بالا: ۳ × ۱ × ۱٫۲۵ = ۳٫۷۵ → ۴
	check_eq(Consumption.units(3, 5.0, true, false), 4, "گرد شدن به بالا")


func test_long_rowing_threshold() -> void:
	check(not Consumption.is_long_rowing(0.0), "بدون پارو")
	check(not Consumption.is_long_rowing(4.99), "زیر ۵ دقیقه: طولانی نیست")
	check(Consumption.is_long_rowing(5.0), "دقیقاً ۵ دقیقه: طولانی")
	check(Consumption.is_long_rowing(12.0), "۱۲ دقیقه: طولانی")


func test_calc_returns_food_and_water() -> void:
	var q := Consumption.calc(8, 12.0)
	check_eq(int(q["food"]), 16, "غذا")
	check_eq(int(q["water"]), 16, "آب")
	check_eq(q.keys().size(), 2, "فقط غذا و آب")
	var q2 := Consumption.calc(20, 25.0, false, true)
	check_eq(int(q2["food"]), 75, "خدمه ۲۰ نفره، ۳ پنجره، پاروزدن طولانی")
	check_eq(int(q2["water"]), 75, "آب هم‌اندازه غذا")
