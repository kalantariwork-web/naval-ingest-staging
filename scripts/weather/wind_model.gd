class_name WindModel
extends RefCounted
## ضریب سرعت بر اساس زاویه باد و سلامت اجزا.
## جهت باد (wind_dir) جهتی است که باد به آن سو می‌وزد؛ پس باد پشت سر یعنی زاویه ۰ درجه.

const SECTORS := [
	{"key": "tail", "name_fa": "باد پشت سر", "from_deg": 0.0, "to_deg": 45.0, "from_factor": 1.20, "to_factor": 1.00},
	{"key": "broad", "name_fa": "باد مایل موافق", "from_deg": 45.0, "to_deg": 90.0, "from_factor": 1.00, "to_factor": 0.90},
	{"key": "beam", "name_fa": "باد جانبی", "from_deg": 90.0, "to_deg": 135.0, "from_factor": 0.90, "to_factor": 0.75},
	{"key": "head", "name_fa": "باد مخالف", "from_deg": 135.0, "to_deg": 180.0, "from_factor": 0.65, "to_factor": 0.45},
]
const WEAK_WIND_NAME_FA := "باد بسیار ضعیف"
const WEAK_WIND_THRESHOLD := 0.35
const WEAK_FACTOR_MIN := 0.30
const WEAK_FACTOR_MAX := 0.40
const SAIL_DAMAGE_FLOOR := 0.30
const MAST_DAMAGE_FLOOR := 0.35
const RUDDER_DAMAGE_FLOOR := 0.25
const ROPE_DAMAGE_FLOOR := 0.30
const OAR_FACTOR := 0.42


## زاویه بین جهت کشتی و جهت باد، بین ۰ (پشت سر) و ۱۸۰ (مخالف) درجه.
static func relative_angle_deg(ship_heading_rad: float, wind_dir_rad: float) -> float:
	return absf(rad_to_deg(wrapf(ship_heading_rad - wind_dir_rad, -PI, PI)))


static func sector_for_angle(angle_deg: float) -> Dictionary:
	var a := clampf(angle_deg, 0.0, 180.0)
	for i in SECTORS.size():
		var s: Dictionary = SECTORS[i]
		if a <= float(s["to_deg"]) or i == SECTORS.size() - 1:
			return s
	return SECTORS[SECTORS.size() - 1]


static func sector_key_for_angle(angle_deg: float) -> String:
	return str(sector_for_angle(angle_deg)["key"])


static func sector_name_fa(angle_deg: float) -> String:
	return str(sector_for_angle(angle_deg)["name_fa"])


## ضریب خام باد بر اساس زاویه (بدون اثر باد ضعیف و آسیب اجزا).
static func raw_factor(angle_deg: float) -> float:
	var a := clampf(angle_deg, 0.0, 180.0)
	var s := sector_for_angle(a)
	var span: float = float(s["to_deg"]) - float(s["from_deg"])
	var t: float = 0.0 if span <= 0.0 else clampf((a - float(s["from_deg"])) / span, 0.0, 1.0)
	return lerpf(float(s["from_factor"]), float(s["to_factor"]), t)


static func is_weak_wind(wind_strength: float) -> bool:
	return wind_strength <= WEAK_WIND_THRESHOLD


## ضریب باد بسیار ضعیف: بین ۳۰٪ و ۴۰٪.
static func weak_factor(wind_strength: float) -> float:
	var t := clampf(wind_strength / WEAK_WIND_THRESHOLD, 0.0, 1.0)
	return lerpf(WEAK_FACTOR_MIN, WEAK_FACTOR_MAX, t)


## ضریب سرعت باد برای کشتی با جهت و قدرت باد داده‌شده.
static func wind_factor(ship_heading_rad: float, wind_dir_rad: float, wind_strength: float) -> float:
	if is_weak_wind(wind_strength):
		return weak_factor(wind_strength)
	return raw_factor(relative_angle_deg(ship_heading_rad, wind_dir_rad))


static func wind_name_fa(ship_heading_rad: float, wind_dir_rad: float, wind_strength: float) -> String:
	if is_weak_wind(wind_strength):
		return WEAK_WIND_NAME_FA
	return sector_name_fa(relative_angle_deg(ship_heading_rad, wind_dir_rad))


## آسیب بادبان: سرعت را کم می‌کند (کف ۳۰٪).
static func sail_factor(sail_ratio: float) -> float:
	return lerpf(SAIL_DAMAGE_FLOOR, 1.0, clampf(sail_ratio, 0.0, 1.0))


## آسیب دکل: بهره‌گیری از باد را کم می‌کند (کف ۳۵٪).
static func mast_factor(mast_ratio: float) -> float:
	return lerpf(MAST_DAMAGE_FLOOR, 1.0, clampf(mast_ratio, 0.0, 1.0))


## خرابی سکان: چرخش را کم می‌کند (کف ۲۵٪).
static func rudder_factor(rudder_ratio: float) -> float:
	return lerpf(RUDDER_DAMAGE_FLOOR, 1.0, clampf(rudder_ratio, 0.0, 1.0))


## آسیب طناب: کارایی بادبان را کم می‌کند (کف ۳۰٪).
static func rope_factor(rope_ratio: float) -> float:
	return lerpf(ROPE_DAMAGE_FLOOR, 1.0, clampf(rope_ratio, 0.0, 1.0))


## ضریب حرکت با بادبان با در نظر گرفتن سلامت بادبان، دکل و طناب.
static func sail_propulsion(ship_heading_rad: float, wind_dir_rad: float, wind_strength: float, sail_ratio: float, mast_ratio: float, rope_ratio: float = 1.0) -> float:
	return wind_factor(ship_heading_rad, wind_dir_rad, wind_strength) * sail_factor(sail_ratio) * mast_factor(mast_ratio) * rope_factor(rope_ratio)


## ضریب حرکت با پارو؛ در باد ضعیف یا برای فرار کاربرد دارد.
static func oar_propulsion(crew: int = 8) -> float:
	if crew <= 0:
		return 0.0
	var scale := clampf(sqrt(float(crew) / 8.0), 0.0, 1.0)
	return OAR_FACTOR * scale
