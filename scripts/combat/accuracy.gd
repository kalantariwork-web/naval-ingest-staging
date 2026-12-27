class_name HitCalc
extends RefCounted
## محاسبه دقت شلیک بر اساس فاصله، آب‌وهوا و سرعت هدف.
## دقت پایه: نزدیک ۸۰٪، متوسط ۶۰٪، دور ۳۵٪. دقت نهایی بین ۱۰٪ و ۹۵٪ محدود می‌شود.

const NEAR_CHANCE := 0.80
const MID_CHANCE := 0.60
const FAR_CHANCE := 0.35
const NEAR_FRACTION := 1.0 / 3.0
const MID_FRACTION := 2.0 / 3.0
# ضریب آب‌وهوا: آفتابی/دریای آرام ۱۰۰٪، ابری/موج متوسط ۸۵٪، مه ۷۰٪، طوفان ۶۵٪.
const WEATHER_ACCURACY_MULT := {"clear": 1.00, "cloudy": 0.85, "fog": 0.70, "storm": 0.65}
const FAST_TARGET_MULT := 0.85
const FAST_TARGET_KNOTS := 10.0
const MIN_CHANCE := 0.10
const MAX_CHANCE := 0.95


static func distance_band(distance: float, weapon_range: float) -> String:
	if weapon_range <= 0.0:
		return "far"
	if distance <= weapon_range * NEAR_FRACTION:
		return "near"
	if distance <= weapon_range * MID_FRACTION:
		return "mid"
	return "far"


static func base_chance(band: String) -> float:
	match band:
		"near":
			return NEAR_CHANCE
		"mid":
			return MID_CHANCE
		_:
			return FAR_CHANCE


static func weather_mult(weather_key: String) -> float:
	return float(WEATHER_ACCURACY_MULT.get(weather_key, 1.0))


static func target_speed_mult(target_speed_kn: float) -> float:
	return FAST_TARGET_MULT if target_speed_kn > FAST_TARGET_KNOTS else 1.0


## دقت نهایی سلاح بازیکن. خارج از برد = صفر. در برد، بین ۱۰٪ و ۹۵٪ محدود می‌شود.
static func final_chance(distance: float, weapon_range: float, weather_key: String, target_speed_kn: float) -> float:
	if distance > weapon_range:
		return 0.0
	var chance := base_chance(distance_band(distance, weapon_range)) * weather_mult(weather_key) * target_speed_mult(target_speed_kn)
	return clampf(chance, MIN_CHANCE, MAX_CHANCE)


## دقت نهایی دشمن: دقت پایه دشمن ضرب در ضریب آب‌وهوا و ضریب هدف سریع.
static func enemy_chance(base_accuracy: float, weather_key: String, target_speed_kn: float) -> float:
	var chance := base_accuracy * weather_mult(weather_key) * target_speed_mult(target_speed_kn)
	return clampf(chance, MIN_CHANCE, MAX_CHANCE)
