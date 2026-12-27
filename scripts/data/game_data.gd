class_name GameData
extends RefCounted
## داده‌های ثابت نمونه اولیه، برگرفته از docs/design.md (خلاصه نسخه ۱.۲).

const RESOURCES := ["coin", "wood", "crystal", "sulfur", "cloth", "food", "water"]
const RESOURCE_NAMES_FA := {
	"coin": "سکه",
	"wood": "چوب",
	"crystal": "کریستال",
	"sulfur": "گوگرد",
	"cloth": "پارچه",
	"food": "غذا",
	"water": "آب",
}

# اجزای مستقل کشتی؛ جان هر جزء جداست.
const COMPONENTS := ["hull", "sail", "mast", "rudder", "deck", "magazine"]
const COMPONENT_NAMES_FA := {
	"hull": "بدنه",
	"sail": "بادبان",
	"mast": "دکل",
	"rudder": "سکان",
	"deck": "عرشه",
	"magazine": "انبار مهمات",
}
# وزن انتخاب جزء هنگام اصابت؛ مجموع ۱۰۰.
const COMPONENT_HIT_WEIGHTS := {
	"hull": 50,
	"sail": 15,
	"mast": 10,
	"rudder": 10,
	"deck": 10,
	"magazine": 5,
}

# زره‌ها: کاهش آسیب و جریمه سرعت و چابکی.
const ARMOR_TYPES := {
	"wood": {"name_fa": "چوب عادی", "reduction": 0.0, "speed_mult": 1.0, "turn_mult": 1.0},
	"reinforced_wood": {"name_fa": "چوب تقویت‌شده", "reduction": 0.20, "speed_mult": 0.92, "turn_mult": 0.92},
	"heavy_plating": {"name_fa": "پوشش سنگین", "reduction": 0.35, "speed_mult": 0.82, "turn_mult": 0.80},
}

# سه کشتی بازیکن. سرعت بر حسب گره، جان بر حسب HP، فاصله‌ها بر حسب متر.
const SHIPS := {
	"light": {
		"name_fa": "کشتی سبک",
		"hull_hp": 1000.0,
		"speed_kn": 12.0,
		"cargo": 100,
		"crew": 8,
		"weapon_slots": 2,
		"agility": 1.3,
		"agility_fa": "زیاد",
		"armor": "wood",
		"components": {"sail": 450.0, "mast": 350.0, "rudder": 250.0, "deck": 450.0, "magazine": 300.0},
		"weapons": ["bow", "heavy_bow"],
		"length": 16.0,
		"width": 4.6,
		"mast_h": 12.0,
		"colors": {"hull": Color(0.55, 0.36, 0.20), "deck": Color(0.72, 0.55, 0.35), "sail": Color(0.93, 0.88, 0.75), "flag": Color(0.10, 0.55, 0.50)},
	},
	"merchant": {
		"name_fa": "کشتی تجاری",
		"hull_hp": 2000.0,
		"speed_kn": 9.0,
		"cargo": 300,
		"crew": 20,
		"weapon_slots": 2,
		"agility": 0.9,
		"agility_fa": "متوسط",
		"armor": "wood",
		"components": {"sail": 800.0, "mast": 600.0, "rudder": 400.0, "deck": 800.0, "magazine": 500.0},
		"weapons": ["heavy_bow", "harpoon"],
		"length": 22.0,
		"width": 6.5,
		"mast_h": 15.0,
		"colors": {"hull": Color(0.45, 0.30, 0.17), "deck": Color(0.65, 0.50, 0.32), "sail": Color(0.90, 0.84, 0.68), "flag": Color(0.80, 0.55, 0.10)},
	},
	"warship": {
		"name_fa": "کشتی جنگی",
		"hull_hp": 3500.0,
		"speed_kn": 7.0,
		"cargo": 180,
		"crew": 30,
		"weapon_slots": 4,
		"agility": 0.55,
		"agility_fa": "کم",
		"armor": "wood",
		"components": {"sail": 1200.0, "mast": 900.0, "rudder": 600.0, "deck": 1200.0, "magazine": 800.0},
		"weapons": ["catapult", "heavy_harpoon", "heavy_bow", "fire_pot"],
		"length": 28.0,
		"width": 8.5,
		"mast_h": 17.0,
		"colors": {"hull": Color(0.33, 0.20, 0.12), "deck": Color(0.50, 0.38, 0.24), "sail": Color(0.82, 0.78, 0.68), "flag": Color(0.70, 0.12, 0.10)},
	},
}
const SHIP_ORDER := ["light", "merchant", "warship"]

# سلاح‌ها: آسیب، بارگذاری (ثانیه واقعی)، برد (متر).
const WEAPONS := {
	"bow": {"name_fa": "تیر و کمان", "damage": 15.0, "reload": 2.0, "range": 120.0},
	"heavy_bow": {"name_fa": "کمان سنگین", "damage": 25.0, "reload": 3.0, "range": 180.0},
	"harpoon": {"name_fa": "زوبین", "damage": 70.0, "reload": 6.0, "range": 150.0},
	"heavy_harpoon": {"name_fa": "زوبین سنگین", "damage": 120.0, "reload": 9.0, "range": 200.0},
	"catapult": {"name_fa": "منجنیق", "damage": 150.0, "reload": 12.0, "range": 250.0},
	"fire_pot": {
		"name_fa": "کوزه آتش‌زا", "damage": 60.0, "reload": 14.0, "range": 100.0,
		"burn_chance": 0.30, "burn_damage": 15.0, "burn_interval": 2.0, "burn_duration": 8.0,
	},
}
const WEAPON_ORDER := ["bow", "heavy_bow", "harpoon", "heavy_harpoon", "catapult", "fire_pot"]

# دشمنان نمونه اولیه. reload بر حسب ثانیه واقعی، range بر حسب متر.
const ENEMIES := {
	"fast_rowboat": {
		"name_fa": "قایق پارویی سریع", "hull_hp": 300.0, "speed_kn": 14.0, "accuracy": 0.55,
		"damage": 15.0, "reload": 3.0, "range": 120.0, "agility": 1.4, "crew": 6,
		"weapon_name_fa": "تیر و کمان", "length": 10.0, "width": 2.6, "mast_h": 5.0,
		"colors": {"hull": Color(0.42, 0.25, 0.20), "deck": Color(0.55, 0.40, 0.28), "sail": Color(0.72, 0.32, 0.26), "flag": Color(0.15, 0.12, 0.12)},
	},
	"archer_boat": {
		"name_fa": "قایق کماندار", "hull_hp": 500.0, "speed_kn": 10.0, "accuracy": 0.65,
		"damage": 25.0, "reload": 4.0, "range": 150.0, "agility": 1.1, "crew": 10,
		"weapon_name_fa": "کمان سنگین", "length": 12.0, "width": 3.4, "mast_h": 7.0,
		"colors": {"hull": Color(0.38, 0.26, 0.18), "deck": Color(0.55, 0.42, 0.28), "sail": Color(0.75, 0.62, 0.38), "flag": Color(0.55, 0.20, 0.12)},
	},
	"heavy_pirate": {
		"name_fa": "کشتی سنگین دزدان", "hull_hp": 2000.0, "speed_kn": 6.0, "accuracy": 0.70,
		"damage": 120.0, "reload": 10.0, "range": 180.0, "agility": 0.6, "crew": 24,
		"weapon_name_fa": "منجنیق", "length": 26.0, "width": 8.0, "mast_h": 16.0,
		"colors": {"hull": Color(0.24, 0.15, 0.12), "deck": Color(0.40, 0.30, 0.22), "sail": Color(0.35, 0.13, 0.12), "flag": Color(0.08, 0.08, 0.08)},
	},
}
const ENEMY_ORDER := ["fast_rowboat", "archer_boat", "heavy_pirate"]

# وضعیت آب‌وهوا: ضریب دقت و ضریب سرعت کشتی‌ها.
const WEATHERS := {
	"clear": {"name_fa": "آفتابی", "accuracy_mult": 1.00, "speed_mult": 1.00},
	"cloudy": {"name_fa": "ابری", "accuracy_mult": 0.85, "speed_mult": 0.95},
	"fog": {"name_fa": "مه‌آلود", "accuracy_mult": 0.70, "speed_mult": 0.85},
	"storm": {"name_fa": "طوفانی", "accuracy_mult": 0.65, "speed_mult": 0.75},
}
const WEATHER_ORDER := ["clear", "cloudy", "fog", "storm"]

# مأموریت‌های نمونه اولیه روی یک مسیر دریایی. distance = طول یک‌طرفه مسیر (متر).
const MISSIONS := {
	"msn_calm_coast": {
		"name_fa": "ساحل آرام",
		"level": 1,
		"weather": "clear",
		"wind_dir_deg": 20.0,
		"distance": 500.0,
		"planned_minutes": 30.0,
		"enemies": ["fast_rowboat"],
		"loot": {"coin": 160, "wood": 30, "food": 20},
		"xp": 40,
		"description_fa": "گشت کوتاه در ساحل؛ یک قایق پارویی سریع.",
	},
	"msn_trade_route": {
		"name_fa": "مسیر تجاری",
		"level": 1,
		"weather": "cloudy",
		"wind_dir_deg": 70.0,
		"distance": 550.0,
		"planned_minutes": 40.0,
		"enemies": ["archer_boat", "fast_rowboat"],
		"loot": {"coin": 340, "cloth": 30, "crystal": 4, "wood": 40},
		"xp": 80,
		"description_fa": "اسکورت مسیر تجاری؛ یک قایق کماندار و یک قایق پارویی.",
	},
	"msn_pirate_ambush": {
		"name_fa": "کمین دزدان",
		"level": 2,
		"weather": "storm",
		"wind_dir_deg": 300.0,
		"distance": 300.0,
		"planned_minutes": 30.0,
		"enemies": ["heavy_pirate", "archer_boat", "fast_rowboat"],
		"loot": {"coin": 780, "sulfur": 25, "crystal": 10, "cloth": 40},
		"xp": 160,
		"description_fa": "کمین در آب‌های طوفانی؛ کشتی سنگین دزدان با دو قایق همراه.",
	},
}
const MISSION_ORDER := ["msn_calm_coast", "msn_trade_route", "msn_pirate_ambush"]


static func ship_def(ship_class: String) -> Dictionary:
	return SHIPS.get(ship_class, {})

static func weapon_def(weapon_key: String) -> Dictionary:
	return WEAPONS.get(weapon_key, {})

static func enemy_def(enemy_key: String) -> Dictionary:
	return ENEMIES.get(enemy_key, {})

static func mission_def(mission_key: String) -> Dictionary:
	return MISSIONS.get(mission_key, {})

static func weather_name(weather_key: String) -> String:
	return str(WEATHERS.get(weather_key, {}).get("name_fa", weather_key))

static func resource_name(resource: String) -> String:
	return str(RESOURCE_NAMES_FA.get(resource, resource))

static func component_name(component: String) -> String:
	return str(COMPONENT_NAMES_FA.get(component, component))
