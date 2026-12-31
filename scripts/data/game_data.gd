class_name GameData
extends RefCounted
## داده‌های ثابت نمونه اولیه، برگرفته از docs/design.md (خلاصه نسخه ۱.۲).


## تجهیزات قابل خرید/نصب (مرحلهٔ آذوقه و تجهیزات).
const RESOURCES := ["coin", "wood", "crystal", "sulfur", "cloth", "food", "water"]


## تجهیزات قابل خرید/نصب (مرحلهٔ آذوقه و تجهیزات).
const EQUIPMENT := {
	"hull_armor": {"name_fa": "زره بدنه", "category": "defensive", "slots": 1, "weight": 20, "levels": 5, "prices": [500, 800, 1200, 1800, 2500], "effect": "armor", "effect_per_level": 0.05},
	"deck_shields": {"name_fa": "سپرهای عرشه", "category": "defensive", "slots": 1, "weight": 12, "levels": 4, "prices": [400, 700, 1100, 1600], "effect": "crew", "effect_per_level": 0.05},
	"mast_reinforcement": {"name_fa": "تقویت دکل", "category": "defensive", "slots": 1, "weight": 10, "levels": 4, "prices": [350, 600, 950, 1400], "effect": "mast", "effect_per_level": 0.05},
	"reinforced_sails": {"name_fa": "بادبان تقویت‌شده", "category": "defensive", "slots": 1, "weight": 12, "levels": 4, "prices": [350, 600, 950, 1400], "effect": "sail", "effect_per_level": 0.05},
	"bilge_pump": {"name_fa": "پمپ تخلیه آب", "category": "defensive", "slots": 1, "weight": 15, "levels": 4, "prices": [450, 750, 1150, 1700], "effect": "pump", "effect_per_level": 0.10},
	"firefighting_gear": {"name_fa": "تجهیزات آتش‌نشانی", "category": "defensive", "slots": 1, "weight": 10, "levels": 4, "prices": [400, 700, 1050, 1500], "effect": "fire", "effect_per_level": 0.20},
	"emergency_repair": {"name_fa": "تعمیرگاه اضطراری", "category": "defensive", "slots": 1, "weight": 12, "levels": 4, "prices": [500, 850, 1250, 1800], "effect": "repair", "effect_per_level": 0.10},
	"advanced_sails": {"name_fa": "بادبان پیشرفته", "category": "movement", "slots": 1, "weight": 8, "levels": 5, "prices": [450, 750, 1150, 1700, 2400], "effect": "speed", "effect_per_level": 0.05},
	"reinforced_rudder": {"name_fa": "سکان تقویت‌شده", "category": "movement", "slots": 1, "weight": 8, "levels": 4, "prices": [400, 700, 1050, 1500], "effect": "turn", "effect_per_level": 0.05},
	"emergency_anchor": {"name_fa": "لنگر اضطراری", "category": "movement", "slots": 1, "weight": 6, "levels": 3, "prices": [300, 550, 900], "effect": "stop", "effect_per_level": 0.10},
	"escape_sails": {"name_fa": "بادبان فرار", "category": "movement", "slots": 1, "weight": 8, "levels": 3, "prices": [500, 900, 1400], "effect": "speed", "effect_per_level": 0.10},
	"lookout": {"name_fa": "دیده‌بان", "category": "movement", "slots": 1, "weight": 5, "levels": 3, "prices": [300, 550, 900], "effect": "detect", "effect_per_level": 0.10},
	"sea_compass": {"name_fa": "قطب‌نمای دریایی", "category": "movement", "slots": 1, "weight": 4, "levels": 3, "prices": [250, 450, 750], "effect": "nav", "effect_per_level": 0.10},
	"ballistic_mount": {"name_fa": "بالستیک", "category": "offensive", "slots": 1, "weight": 14, "levels": 5, "prices": [500, 800, 1200, 1800, 2500], "effect": "weapon", "effect_per_level": 0.05},
	"catapult_mount": {"name_fa": "منجنیق", "category": "offensive", "slots": 2, "weight": 22, "levels": 5, "prices": [700, 1100, 1600, 2300, 3200], "effect": "weapon", "effect_per_level": 0.05},
	"fire_catapult": {"name_fa": "منجنیق آتشین", "category": "offensive", "slots": 2, "weight": 24, "levels": 5, "prices": [800, 1250, 1800, 2600, 3600], "effect": "fire_weapon", "effect_per_level": 0.05},
	"harpoon_launcher": {"name_fa": "زوبین‌انداز", "category": "offensive", "slots": 1, "weight": 12, "levels": 4, "prices": [450, 750, 1150, 1700], "effect": "weapon", "effect_per_level": 0.05},
	"archers": {"name_fa": "تیراندازان", "category": "offensive", "slots": 1, "weight": 8, "levels": 4, "prices": [350, 600, 950, 1400], "effect": "crew", "effect_per_level": 0.05},
	"fire_projector": {"name_fa": "آتش‌انداز", "category": "offensive", "slots": 1, "weight": 12, "levels": 4, "prices": [500, 850, 1250, 1800], "effect": "fire_weapon", "effect_per_level": 0.05},
	"grapple_hooks": {"name_fa": "قلاب‌انداز", "category": "offensive", "slots": 1, "weight": 10, "levels": 3, "prices": [400, 700, 1100], "effect": "boarding", "effect_per_level": 0.10},
	"ram_mount": {"name_fa": "دژکوب دریایی", "category": "offensive", "slots": 2, "weight": 30, "levels": 3, "prices": [900, 1500, 2300], "effect": "ram", "effect_per_level": 0.10},
}
const EQUIPMENT_ORDER := ["hull_armor", "deck_shields", "mast_reinforcement", "reinforced_sails", "bilge_pump", "firefighting_gear", "emergency_repair", "advanced_sails", "reinforced_rudder", "emergency_anchor", "escape_sails", "lookout", "sea_compass", "ballistic_mount", "catapult_mount", "fire_catapult", "harpoon_launcher", "archers", "fire_projector", "grapple_hooks", "ram_mount"]


static func equipment_def(key: String) -> Dictionary:
	var k := str(key)
	if EQUIPMENT.has(k):
		return EQUIPMENT[k]
	# aliasهای رایج
	var aliases := {"armor": "hull_armor", "advanced_sail": "advanced_sails", "pump": "bilge_pump", "firefighting": "firefighting_gear", "bilge": "bilge_pump"}
	if aliases.has(k):
		return EQUIPMENT.get(str(aliases[k]), {})
	return {}

static func equipment_price(key: String, level: int) -> int:
	var d := equipment_def(key)
	var prices: Array = d.get("prices", [])
	var idx := clampi(level - 1, 0, max(0, prices.size() - 1))
	if prices.is_empty():
		return 0
	return int(prices[idx])

static func equipment_max_level(key: String) -> int:
	return int(equipment_def(key).get("levels", 1))

## سطوح بالن جنگی (حمله هوایی). همهٔ اعداد اینجا تنظیم می‌شوند.
const BALLOON_LEVELS := {
	1: {"name_fa": "بالن جنگی سطح ۱", "bomb_count": 3, "delay": 4.0, "radius": 40.0, "base_damage": 35.0, "bomb_interval": 0.45, "bomb_fall_time": 1.1, "reload": 20.0, "ammo": 2, "subsystem_mult": 0.30, "crew_loss": 1},
	2: {"name_fa": "بالن جنگی سطح ۲", "bomb_count": 4, "delay": 3.8, "radius": 40.0, "base_damage": 40.0, "bomb_interval": 0.40, "bomb_fall_time": 1.0, "reload": 18.0, "ammo": 2, "subsystem_mult": 0.32, "crew_loss": 1},
	3: {"name_fa": "بالن جنگی سطح ۳", "bomb_count": 4, "delay": 3.6, "radius": 45.0, "base_damage": 50.0, "bomb_interval": 0.38, "bomb_fall_time": 1.0, "reload": 16.0, "ammo": 2, "subsystem_mult": 0.35, "crew_loss": 2},
	4: {"name_fa": "بالن جنگی سطح ۴", "bomb_count": 5, "delay": 3.4, "radius": 55.0, "base_damage": 55.0, "bomb_interval": 0.35, "bomb_fall_time": 0.9, "reload": 14.0, "ammo": 3, "subsystem_mult": 0.38, "crew_loss": 2},
	5: {"name_fa": "بالن جنگی سطح ۵", "bomb_count": 6, "delay": 3.0, "radius": 60.0, "base_damage": 65.0, "bomb_interval": 0.32, "bomb_fall_time": 0.9, "reload": 12.0, "ammo": 3, "subsystem_mult": 0.40, "crew_loss": 2},
}
const BALLOON_DEFAULT_LEVEL := 1

static func balloon_def(level: int) -> Dictionary:
	var lvl := clampi(level, 1, BALLOON_LEVELS.size())
	return BALLOON_LEVELS.get(lvl, BALLOON_LEVELS[1]).duplicate()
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
const COMPONENTS := ["hull", "sail", "mast", "rudder", "deck", "magazine", "rope", "weapon"]
const COMPONENT_NAMES_FA := {
	"hull": "بدنه",
	"sail": "بادبان",
	"mast": "دکل",
	"rudder": "سکان",
	"deck": "عرشه",
	"magazine": "انبار مهمات",
	"rope": "طناب",
	"weapon": "سلاح",
}
# وزن انتخاب جزء هنگام اصابت؛ مجموع ۱۰۰.
const COMPONENT_HIT_WEIGHTS := {
	"hull": 50,
	"sail": 15,
	"mast": 10,
	"rudder": 10,
	"deck": 10,
	"magazine": 5,
	"rope": 5,
	"weapon": 5,
}

# زره‌ها: کاهش آسیب و جریمه سرعت و چابکی.
const ARMOR_TYPES := {
	"wood": {"name_fa": "چوب عادی", "reduction": 0.0, "speed_mult": 1.0, "turn_mult": 1.0},
	"reinforced_wood": {"name_fa": "چوب تقویت‌شده", "reduction": 0.20, "speed_mult": 0.92, "turn_mult": 0.92},
	"heavy_plating": {"name_fa": "پوشش سنگین", "reduction": 0.35, "speed_mult": 0.82, "turn_mult": 0.80},
}

# ناوگان بازیکن، سلاح‌ها، کشتی تجاری بی‌طرف و نگاشت شناسه‌های قدیمی در FleetConfig است.
# این‌ها نام‌های کوتاه برای سازگاری با کد موجود‌اند و همان دادهٔ مرکزی را نشان می‌دهند.
const SHIPS := FleetConfig.SHIPS
const SHIP_ORDER := FleetConfig.SHIP_ORDER
const WEAPONS := FleetConfig.WEAPONS
const WEAPON_ORDER := FleetConfig.WEAPON_ORDER
const TRADER_SHIPS := FleetConfig.TRADER_SHIPS
const TRADER_ORDER := FleetConfig.TRADER_ORDER
const LEGACY_SHIP_IDS := FleetConfig.LEGACY_SHIP_IDS


## تبدیل شناسهٔ قدیمی یا ناشناخته به شناسهٔ معتبر بازیکن.
## قدیمی‌ها طبق نگاشت مهاجرت برمی‌گردند؛ ناشناخته به ردهٔ امن fallback می‌رود (نه دژکوب).
static func resolve_ship_class(ship_class: String) -> String:
	if SHIPS.has(ship_class):
		return ship_class
	if LEGACY_SHIP_IDS.has(ship_class):
		return str(LEGACY_SHIP_IDS[ship_class])
	return FleetConfig.UNKNOWN_SHIP_FALLBACK


static func is_legacy_ship_class(ship_class: String) -> bool:
	return LEGACY_SHIP_IDS.has(ship_class)


static func is_player_ship_class(ship_class: String) -> bool:
	return SHIPS.has(ship_class)


static func trader_def(trader_key: String) -> Dictionary:
	return TRADER_SHIPS.get(trader_key, {})

static func trader_cargo(trader_key: String, mission_key: String = "", level: int = 1, seed: int = -1) -> Dictionary:
	var def := trader_def(trader_key)
	var base_cap := int(def.get("cargo_capacity", def.get("cargo", 300)))
	var cap := int(round(float(base_cap) * (1.0 + 0.15 * float(max(1, level) - 1))))
	var rng := RandomNumberGenerator.new()
	if seed >= 0:
		rng.seed = seed
	else:
		rng.seed = hash(str(trader_key) + "|" + str(mission_key) + "|" + str(level))
	var out := {}
	var resources := ["coin", "wood", "crystal", "sulfur", "cloth", "food", "water"]
	var weights := {"coin": 4, "wood": 6, "crystal": 18, "sulfur": 18, "cloth": 10, "food": 8, "water": 8}
	var total_weight := 0
	for r in resources:
		total_weight += int(weights.get(r, 10))
	var remaining := cap
	for r in resources:
		var share := float(weights.get(r, 10)) / float(total_weight)
		var amount := int(round(float(cap) * share * rng.randf_range(0.35, 1.65)))
		amount = clampi(amount, 0, remaining)
		if amount > 0:
			out[str(r)] = amount
			remaining -= amount
	if not out.has("coin"):
		out["coin"] = max(1, int(cap * 0.12))
	if not out.has("wood"):
		out["wood"] = max(1, int(cap * 0.06))
	if not out.has("cloth"):
		out["cloth"] = max(1, int(cap * 0.03))
	# حداقل مقداری غذا و آب تا محموله معنی‌دار بماند.
	if not out.has("food"):
		out["food"] = max(1, int(cap * 0.04))
	if not out.has("water"):
		out["water"] = max(1, int(cap * 0.04))
	return out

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
	"heavy_catapult": {
		"name_fa": "منجنیق‌انداز سنگین", "hull_hp": 2600.0, "speed_kn": 4.5, "accuracy": 0.60,
		"damage": 220.0, "reload": 12.0, "range": 260.0, "agility": 0.45, "crew": 28,
		"weapon_name_fa": "منجنیق سنگین", "length": 30.0, "width": 9.0, "mast_h": 18.0,
		"colors": {"hull": Color(0.30, 0.20, 0.14), "deck": Color(0.45, 0.34, 0.24), "sail": Color(0.40, 0.25, 0.18), "flag": Color(0.20, 0.10, 0.10)},
	},
	"fire_ship": {
		"name_fa": "کشتی آتش‌زا", "hull_hp": 900.0, "speed_kn": 11.0, "accuracy": 0.50,
		"damage": 40.0, "reload": 6.0, "range": 90.0, "agility": 1.2, "crew": 8,
		"weapon_name_fa": "مواد آتش‌زا", "length": 16.0, "width": 4.8, "mast_h": 10.0,
		"colors": {"hull": Color(0.55, 0.22, 0.12), "deck": Color(0.62, 0.30, 0.18), "sail": Color(0.85, 0.45, 0.20), "flag": Color(0.90, 0.20, 0.10)},
	},
	"boarder_ship": {
		"name_fa": "کشتی تصرف‌کننده", "hull_hp": 1500.0, "speed_kn": 7.5, "accuracy": 0.55,
		"damage": 80.0, "reload": 8.0, "range": 110.0, "agility": 0.8, "crew": 20,
		"weapon_name_fa": "قلاب و طناب", "length": 22.0, "width": 6.5, "mast_h": 14.0,
		"colors": {"hull": Color(0.32, 0.22, 0.16), "deck": Color(0.50, 0.38, 0.26), "sail": Color(0.60, 0.48, 0.30), "flag": Color(0.15, 0.40, 0.30)},
	},
	"commander_ship": {
		"name_fa": "کشتی فرمانده", "hull_hp": 3200.0, "speed_kn": 7.0, "accuracy": 0.75,
		"damage": 180.0, "reload": 8.0, "range": 200.0, "agility": 0.7, "crew": 32,
		"weapon_name_fa": "فرماندهی", "length": 32.0, "width": 9.5, "mast_h": 20.0,
		"colors": {"hull": Color(0.18, 0.18, 0.22), "deck": Color(0.35, 0.30, 0.24), "sail": Color(0.95, 0.90, 0.70), "flag": Color(0.95, 0.75, 0.20)},
	},
	"chaser": {
		"name_fa": "تعقیب‌گر مستقیم", "hull_hp": 300.0, "speed_kn": 14.0, "accuracy": 0.55,
		"damage": 15.0, "reload": 3.0, "range": 120.0, "agility": 1.4, "crew": 6,
		"weapon_name_fa": "تیر و کمان", "length": 10.0, "width": 2.6, "mast_h": 5.0,
		"colors": {"hull": Color(0.42, 0.25, 0.20), "deck": Color(0.55, 0.40, 0.28), "sail": Color(0.72, 0.32, 0.26), "flag": Color(0.15, 0.12, 0.12)},
	},
	"sniper": {
		"name_fa": "تیرانداز دور", "hull_hp": 500.0, "speed_kn": 10.0, "accuracy": 0.65,
		"damage": 25.0, "reload": 4.0, "range": 150.0, "agility": 1.1, "crew": 10,
		"weapon_name_fa": "کمان سنگین", "length": 12.0, "width": 3.4, "mast_h": 7.0,
		"colors": {"hull": Color(0.38, 0.26, 0.18), "deck": Color(0.55, 0.42, 0.28), "sail": Color(0.75, 0.62, 0.38), "flag": Color(0.55, 0.20, 0.12)},
	},
	"protector": {
		"name_fa": "محافظ کاروان", "hull_hp": 3200.0, "speed_kn": 7.0, "accuracy": 0.75,
		"damage": 180.0, "reload": 8.0, "range": 200.0, "agility": 0.7, "crew": 32,
		"weapon_name_fa": "فرماندهی", "length": 32.0, "width": 9.5, "mast_h": 20.0,
		"colors": {"hull": Color(0.18, 0.18, 0.22), "deck": Color(0.35, 0.30, 0.24), "sail": Color(0.95, 0.90, 0.70), "flag": Color(0.95, 0.75, 0.20)},
	},
	"ambusher": {
		"name_fa": "کمین‌گر", "hull_hp": 900.0, "speed_kn": 11.0, "accuracy": 0.50,
		"damage": 40.0, "reload": 6.0, "range": 90.0, "agility": 1.2, "crew": 8,
		"weapon_name_fa": "مواد آتش‌زا", "length": 16.0, "width": 4.8, "mast_h": 10.0,
		"colors": {"hull": Color(0.55, 0.22, 0.12), "deck": Color(0.62, 0.30, 0.18), "sail": Color(0.85, 0.45, 0.20), "flag": Color(0.90, 0.20, 0.10)},
	},
	"rammer": {
		"name_fa": "دژکوب", "hull_hp": 1500.0, "speed_kn": 7.5, "accuracy": 0.55,
		"damage": 80.0, "reload": 8.0, "range": 110.0, "agility": 0.8, "crew": 20,
		"weapon_name_fa": "قلاب و طناب", "length": 22.0, "width": 6.5, "mast_h": 14.0,
		"colors": {"hull": Color(0.32, 0.22, 0.16), "deck": Color(0.50, 0.38, 0.26), "sail": Color(0.60, 0.48, 0.30), "flag": Color(0.15, 0.40, 0.30)},
	},
	"fugitive": {
		"name_fa": "فراری", "hull_hp": 300.0, "speed_kn": 14.0, "accuracy": 0.55,
		"damage": 15.0, "reload": 3.0, "range": 120.0, "agility": 1.4, "crew": 6,
		"weapon_name_fa": "تیر و کمان", "length": 10.0, "width": 2.6, "mast_h": 5.0,
		"colors": {"hull": Color(0.42, 0.25, 0.20), "deck": Color(0.55, 0.40, 0.28), "sail": Color(0.72, 0.32, 0.26), "flag": Color(0.15, 0.12, 0.12)},
	},
}
const ENEMY_ORDER := ["fast_rowboat", "archer_boat", "heavy_pirate", "heavy_catapult", "fire_ship", "boarder_ship", "commander_ship"]

const ENEMY_ROLE_ORDER := ["chaser", "sniper", "protector", "ambusher", "rammer", "fugitive"]

const SHIPYARD_REQUIRED_LEVEL := {
	"ship_ram": 1,
	"ship_cannon": 2,
	"ship_rocketship": 3,
	"ship_fireship": 2,
	"ship_boarding": 2,
}

const SHIP_BUILD_COSTS := {
	"ship_ram": {"coin": 500, "wood": 20},
	"ship_cannon": {"coin": 1200, "wood": 40, "sulfur": 10},
	"ship_rocketship": {"coin": 2000, "wood": 60, "crystal": 5},
	"ship_fireship": {"coin": 1500, "wood": 50, "sulfur": 20},
	"ship_boarding": {"coin": 1800, "wood": 55, "cloth": 10},
}

static func shipyard_required_level(ship_class: String) -> int:
	return int(SHIPYARD_REQUIRED_LEVEL.get(resolve_ship_class(ship_class), 1))

static func ship_build_cost(ship_class: String) -> Dictionary:
	return (SHIP_BUILD_COSTS.get(resolve_ship_class(ship_class), {"coin": 1000, "wood": 30}) as Dictionary).duplicate()

const ENEMY_ROLES := {
	"chaser": "chaser",
	"sniper": "sniper",
	"protector": "protector",
	"ambusher": "ambusher",
	"rammer": "rammer",
	"fugitive": "fugitive",
}

static func enemy_role(enemy_key: String) -> String:
	var resolved := resolve_enemy_class(enemy_key)
	for role in ENEMY_ROLE_ORDER:
		if str(ENEMY_ROLES.get(role, "")) == resolved:
			return str(role)
	match resolved:
		"fast_rowboat":
			return "chaser"
		"archer_boat", "heavy_catapult":
			return "sniper"
		"commander_ship":
			return "protector"
		"fire_ship":
			return "ambusher"
		"boarder_ship", "heavy_pirate":
			return "rammer"
		_:
			return "fugitive"

## اعداد سیستم کشتی آتش‌زا و آتش‌سوزی (فایل داده).
const FIRE_SHIP_SPEC := {
	"spread_radius": 70.0,
	"spread_chance_base": 0.35,
	"spread_speed": 0.12,
	"water_use_per_second": 0.30,
	"fire_damage_per_second": 15.0,
	"burn_duration": 8.0,
	"ignition_on_contact": true,
	"consumable": true,
}
const FIRE_SHIP_STATS := FIRE_SHIP_SPEC
const FIRE_SHIP_DATA := FIRE_SHIP_SPEC
const FIRE_SHIP_CONFIG := FIRE_SHIP_SPEC
const FIRE_SHIP := FIRE_SHIP_SPEC
const FIRE_SPREAD_RADIUS := 70.0
const FIRE_SPREAD_SPEED := 0.12

## انواع خدمه و هزینهٔ استخدام با سکه.
const CREW_TYPES := {
	"captain": {"name_fa": "ناخدا", "cost": 100, "role": "command", "wage": 5},
	"sailor": {"name_fa": "ملوان", "cost": 20, "role": "sail", "wage": 1},
	"oarsman": {"name_fa": "پاروزن", "cost": 15, "role": "rowing", "wage": 1},
	"gunner": {"name_fa": "توپچی", "cost": 25, "role": "weapon", "wage": 2},
	"repairer": {"name_fa": "تعمیرکار", "cost": 25, "role": "repair", "wage": 2},
	"marine": {"name_fa": "سرباز دریایی", "cost": 30, "role": "boarding", "wage": 2},
	"firefighter": {"name_fa": "آتش‌نشان", "cost": 20, "role": "fire", "wage": 1},
}
const CREW_TYPE_ORDER := ["captain", "sailor", "oarsman", "gunner", "repairer", "marine", "firefighter"]

const CREW_EXPERIENCE_PER_LEVEL := 100.0
const CREW_STARVATION_DAMAGE_PER_MINUTE := 0.001

static func default_crew_counts(ship_class: String) -> Dictionary:
	var cls := resolve_ship_class(ship_class)
	var def: Dictionary = SHIPS.get(cls, {})
	var cap: int = int(def.get("crew_capacity", def.get("crew", 0)))
	var out := {}
	for t in CREW_TYPE_ORDER:
		out[t] = 0
	if cap <= 0:
		return out
	# توزیع اولیهٔ منطقی: یک ناخدا و سهمی از هر تخصص.
	out["captain"] = 1 if cap >= 1 else 0
	out["oarsman"] = max(1, int(floor(float(cap) / 4.0))) if cap >= 4 else 0
	out["gunner"] = max(1, int(floor(float(cap) / 4.0))) if cap >= 4 else 0
	out["marine"] = max(1, int(floor(float(cap) / 5.0))) if cap >= 5 else 0
	out["repairer"] = max(1, int(floor(float(cap) / 8.0))) if cap >= 8 else 0
	out["firefighter"] = max(1, int(floor(float(cap) / 8.0))) if cap >= 8 else 0
	# اگر جمع از ظرفیت بیشتر شد، تخصص‌ها را کم کن تا جا شود.
	var used := 0
	for t in CREW_TYPE_ORDER:
		used += int(out[t])
	while used > cap:
		var reduced := false
		for t in ["repairer", "firefighter", "marine", "gunner", "oarsman"]:
			if int(out[t]) > 1:
				out[t] = int(out[t]) - 1
				used -= 1
				reduced = true
				break
		if not reduced:
			break
	used = 0
	for t in CREW_TYPE_ORDER:
		used += int(out[t])
	out["sailor"] = max(0, cap - used)
	return out

# وضعیت آب‌وهوا: ضریب دقت و ضریب سرعت کشتی‌ها.
const WEATHERS := {
	"clear": {"name_fa": "آفتابی", "accuracy_mult": 1.00, "speed_mult": 1.00},
	"cloudy": {"name_fa": "ابری", "accuracy_mult": 0.85, "speed_mult": 0.95},
	"fog": {"name_fa": "مه‌آلود", "accuracy_mult": 0.70, "speed_mult": 0.85},
	"storm": {"name_fa": "طوفانی", "accuracy_mult": 0.65, "speed_mult": 0.75},
}
const WEATHER_ORDER := ["clear", "cloudy", "fog", "storm"]
const GRAPHICS_LEVEL_ORDER := ["very_low", "low", "normal", "high", "ultra"]
const GRAPHICS_LEVELS := {
	"very_low": {"name_fa": "خیلی کم", "texture_size": 512, "shadow_quality": 0, "shadow_distance": 20.0, "water_quality": 0, "reflections": false, "lighting": "low", "ao": "baked", "decals": 0, "particles": "low", "vfx": "low", "lod_bias": 0.5, "view_distance": 500.0, "render_scale": 0.5, "postprocess": "off",
		"ambient_energy": 0.70, "lighting_scale": 0.75, "fog_density": 0.0012, "shadow_enabled": true, "shadow_blur": 0.10, "shadow_max_distance": 80.0, "water_wave_scale": 0.60, "water_foam_scale": 0.45, "msaa": 0, "effect_scale": 0.45, "detail_distance": 700.0, "reflection_strength": 0.45, "cloud_count_scale": 0.40, "water_subdivision": 48},
	"low": {"name_fa": "کم", "texture_size": 512, "shadow_quality": 1, "shadow_distance": 40.0, "water_quality": 1, "reflections": false, "lighting": "medium", "ao": "baked", "decals": 0, "particles": "medium", "vfx": "medium", "lod_bias": 0.75, "view_distance": 900.0, "render_scale": 0.65, "postprocess": "low",
		"ambient_energy": 0.82, "lighting_scale": 0.85, "fog_density": 0.0008, "shadow_enabled": true, "shadow_blur": 0.15, "shadow_max_distance": 120.0, "water_wave_scale": 0.70, "water_foam_scale": 0.55, "msaa": 0, "effect_scale": 0.55, "detail_distance": 900.0, "reflection_strength": 0.55, "cloud_count_scale": 0.60, "water_subdivision": 64},
	"normal": {"name_fa": "معمولی", "texture_size": 1024, "shadow_quality": 2, "shadow_distance": 80.0, "water_quality": 2, "reflections": true, "lighting": "high", "ao": "baked", "decals": 4, "particles": "high", "vfx": "high", "lod_bias": 1.0, "view_distance": 1500.0, "render_scale": 0.85, "postprocess": "medium",
		"ambient_energy": 0.95, "lighting_scale": 1.00, "fog_density": 0.0004, "shadow_enabled": true, "shadow_blur": 0.45, "shadow_max_distance": 240.0, "water_wave_scale": 1.00, "water_foam_scale": 1.00, "msaa": 1, "effect_scale": 1.00, "detail_distance": 1800.0, "reflection_strength": 0.80, "cloud_count_scale": 1.00, "water_subdivision": 128},
	"high": {"name_fa": "بالا", "texture_size": 2048, "shadow_quality": 3, "shadow_distance": 140.0, "water_quality": 3, "reflections": true, "lighting": "high", "ao": "baked", "decals": 8, "particles": "high", "vfx": "high", "lod_bias": 1.15, "view_distance": 2200.0, "render_scale": 1.0, "postprocess": "high",
		"ambient_energy": 1.00, "lighting_scale": 1.05, "fog_density": 0.00035, "shadow_enabled": true, "shadow_blur": 0.60, "shadow_max_distance": 320.0, "water_wave_scale": 1.10, "water_foam_scale": 1.10, "msaa": 2, "effect_scale": 1.15, "detail_distance": 2600.0, "reflection_strength": 0.90, "cloud_count_scale": 1.15, "water_subdivision": 160},
	"ultra": {"name_fa": "خیلی بالا", "texture_size": 2048, "shadow_quality": 4, "shadow_distance": 220.0, "water_quality": 4, "reflections": true, "lighting": "ultra", "ao": "baked", "decals": 12, "particles": "ultra", "vfx": "ultra", "lod_bias": 1.35, "view_distance": 3200.0, "render_scale": 1.0, "postprocess": "ultra",
		"ambient_energy": 1.05, "lighting_scale": 1.12, "fog_density": 0.0003, "shadow_enabled": true, "shadow_blur": 0.75, "shadow_max_distance": 420.0, "water_wave_scale": 1.15, "water_foam_scale": 1.20, "msaa": 2, "effect_scale": 1.35, "detail_distance": 3600.0, "reflection_strength": 0.95, "cloud_count_scale": 1.25, "water_subdivision": 192},
}

const CAMERA_MODES := {
	"travel": {"distance": 28.0, "height": 16.0, "side": 5.0, "ahead": 14.0, "distance_per_length": 0.72, "height_per_length": 0.52, "side_per_length": 0.12, "ahead_per_length": 0.65, "fov": 66.0},
	"combat": {"distance": 34.0, "height": 18.0, "side": 6.0, "ahead": 16.0, "distance_per_length": 0.78, "height_per_length": 0.56, "side_per_length": 0.14, "ahead_per_length": 0.70, "fov": 72.0},
	"aerial": {"distance": 42.0, "height": 30.0, "side": 0.0, "ahead": 18.0, "distance_per_length": 0.85, "height_per_length": 0.62, "side_per_length": 0.0, "ahead_per_length": 0.75, "fov": 74.0},
}
const CAMERA_ORBIT_MIN := 0.12
const CAMERA_ORBIT_MAX := 1.48

const ENVIRONMENTS := {
	"clear": {"name_fa": "آفتابی", "vision_mult": 1.00, "accuracy_mult": 1.00, "wave_height_mult": 1.00, "passage_width_mult": 1.00},
	"cloudy": {"name_fa": "ابری", "vision_mult": 0.90, "accuracy_mult": 0.85, "wave_height_mult": 1.05, "passage_width_mult": 1.00},
	"fog": {"name_fa": "مه", "vision_mult": 0.45, "accuracy_mult": 0.70, "wave_height_mult": 1.00, "passage_width_mult": 1.00},
	"storm": {"name_fa": "طوفان", "vision_mult": 0.60, "accuracy_mult": 0.65, "wave_height_mult": 1.50, "passage_width_mult": 1.00},
	"night": {"name_fa": "شب", "vision_mult": 0.40, "accuracy_mult": 0.90, "wave_height_mult": 1.00, "passage_width_mult": 1.00},
	"strait": {"name_fa": "تنگه", "vision_mult": 0.85, "accuracy_mult": 0.95, "wave_height_mult": 1.10, "passage_width_mult": 0.55},
}

static func environment_def(key: String) -> Dictionary:
	return ENVIRONMENTS.get(key, ENVIRONMENTS["clear"])

static func environment_effect(key: String) -> Dictionary:
	return environment_def(key)

static func environment_vision_mult(key: String) -> float:
	return float(environment_def(key).get("vision_mult", 1.0))

static func vision_mult(key: String) -> float:
	return environment_vision_mult(key)

static func environment_accuracy_mult(key: String) -> float:
	return float(environment_def(key).get("accuracy_mult", 1.0))

static func environment_wave_height_mult(key: String) -> float:
	return float(environment_def(key).get("wave_height_mult", 1.0))

static func environment_passage_width_mult(key: String) -> float:
	return float(environment_def(key).get("passage_width_mult", 1.0))

static func strait_width_mult(key: String) -> float:
	return environment_passage_width_mult(key)

# مأموریت‌های نمونه اولیه روی یک مسیر دریایی. distance = طول یک‌طرفه مسیر (متر).
const MISSIONS := {
	"msn_calm_coast": {
		"name_fa": "ساحل آرام",
		"level": 1,
		"weather": "clear",
		"wind_dir_deg": 20.0,
		"distance": 500.0,
		"dest_fa": "منطقهٔ گشت ساحل آرام",
		"planned_minutes": 30.0,
		"enemies": ["fast_rowboat"],
		"traders": ["merchant_transport"],
		"loot": {"coin": 160, "wood": 30, "food": 20},
		"xp": 40,
		"goal_fa": "قایق پارویی سریع دشمن را غرق کن و به بندر برگرد.",
		"win_fa": "پیروزی: قایق پارویی سریع را غرق کنی و سالم به بندر برگردی.",
		"lose_fa": "باخت: کشتی‌ات غرق شود یا بدون غرق کردن دشمن به بندر برگردی.",
		"waves": [["fast_rowboat"]],
		"objective_type": "sink_all",
		"objective_fa": "قایق پارویی سریع دشمن را غرق کن.",
		"reward_id": "rwd_calm_coast",
		"failure_rule": "player_sunk_or_abandon_or_flee",
		"environment": "clear",
		"description_fa": "گشت کوتاه در ساحل؛ یک قایق پارویی سریع.",
	},
	"msn_trade_route": {
		"name_fa": "مسیر تجاری",
		"level": 1,
		"weather": "cloudy",
		"wind_dir_deg": 70.0,
		"distance": 550.0,
		"dest_fa": "نقطهٔ اسکورت مسیر تجاری",
		"planned_minutes": 40.0,
		"enemies": ["archer_boat", "fast_rowboat"],
		"traders": ["merchant_transport"],
		"loot": {"coin": 340, "cloth": 30, "crystal": 4, "wood": 40},
		"xp": 80,
		"goal_fa": "قایق کماندار و قایق پارویی دشمن را غرق کن و به بندر برگرد.",
		"win_fa": "پیروزی: هر دو دشمن را غرق کنی و سالم به بندر برگردی.",
		"lose_fa": "باخت: کشتی‌ات غرق شود یا بدون غرق کردن هر دو دشمن به بندر برگردی.",
		"waves": [["archer_boat", "fast_rowboat"]],
		"objective_type": "escort",
		"objective_fa": "قایق تجاری را اسکورت کن و دشمنان را غرق کن.",
		"reward_id": "rwd_trade_route",
		"failure_rule": "player_sunk_or_abandon_or_trader_sunk",
		"environment": "cloudy",
		"description_fa": "اسکورت مسیر تجاری؛ یک قایق کماندار و یک قایق پارویی.",
	},
	"msn_pirate_ambush": {
		"name_fa": "کمین دزدان",
		"level": 2,
		"weather": "storm",
		"wind_dir_deg": 300.0,
		"distance": 300.0,
		"dest_fa": "تنگهٔ کمین دزدان",
		"planned_minutes": 30.0,
		"enemies": ["heavy_pirate", "archer_boat", "fast_rowboat"],
		"traders": [],
		"loot": {"coin": 780, "sulfur": 25, "crystal": 10, "cloth": 40},
		"xp": 160,
		"goal_fa": "کشتی سنگین دزدان و دو قایق همراه را غرق کن و به بندر برگرد.",
		"win_fa": "پیروزی: هر سه دشمن را غرق کنی و سالم به بندر برگردی.",
		"lose_fa": "باخت: کشتی‌ات غرق شود یا بدون غرق کردن هر سه دشمن به بندر برگردی.",
		"waves": [["heavy_pirate", "archer_boat", "fast_rowboat"]],
		"objective_type": "break_blockade",
		"objective_fa": "محاصره را بشکن و همه دشمنان را غرق کن.",
		"reward_id": "rwd_pirate_ambush",
		"failure_rule": "player_sunk_or_abandon_or_flee",
		"environment": "storm",
		"description_fa": "کمین در آب‌های طوفانی؛ کشتی سنگین دزدان با دو قایق همراه.",
	},
	"msn_group_assault": {
		"name_fa": "حملهٔ گروهی",
		"level": 3,
		"weather": "clear",
		"wind_dir_deg": 0.0,
		"distance": 420.0,
		"dest_fa": "منطقهٔ حملهٔ گروهی",
		"planned_minutes": 35.0,
		"enemies": ["commander_ship", "heavy_pirate", "fast_rowboat"],
		"traders": [],
		"loot": {"coin": 900, "crystal": 12, "sulfur": 20},
		"xp": 220,
		"goal_fa": "فرمانده و همراهان را غرق کن.",
		"win_fa": "پیروزی: همه دشمنان غرق شوند.",
		"lose_fa": "باخت: کشتی غرق شود.",
		"waves": [["commander_ship", "heavy_pirate", "fast_rowboat"]],
		"objective_type": "sink_all",
		"objective_fa": "فرمانده و همراهان را غرق کن.",
		"reward_id": "rwd_group_assault",
		"failure_rule": "player_sunk_or_abandon_or_flee",
		"environment": "clear",
		"description_fa": "حملهٔ هماهنگ از چند جهت.",
	},
	"msn_strait": {
		"name_fa": "تنگه",
		"level": 2,
		"weather": "clear",
		"wind_dir_deg": 0.0,
		"distance": 420.0,
		"dest_fa": "تنگه",
		"planned_minutes": 45.0,
		"enemies": ["fast_rowboat"],
		"waves": [["fast_rowboat"]],
		"traders": [],
		"loot": {"coin": 100},
		"xp": 50,
		"goal_fa": "از تنگه عبور کن.",
		"win_fa": "پیروزی.",
		"lose_fa": "باخت.",
		"objective_type": "reach_point",
		"objective_fa": "به نقطه برس.",
		"reward_id": "rwd_calm_coast",
		"failure_rule": "player_sunk",
		"environment": "strait",
		"description_fa": "تنگه.",
	},
	"msn_multi_wave": {
		"name_fa": "مأموریت چندموجی",
		"level": 2,
		"weather": "clear",
		"wind_dir_deg": 0.0,
		"distance": 420.0,
		"dest_fa": "منطقهٔ نبرد چندموجی",
		"planned_minutes": 45.0,
		"enemies": ["fast_rowboat"],
		"waves": [["fast_rowboat"], ["archer_boat", "fast_rowboat"]],
		"traders": [],
		"loot": {"coin": 500, "wood": 40},
		"xp": 120,
		"goal_fa": "همه موج‌های دشمن را غرق کن.",
		"win_fa": "پیروزی: همه موج‌ها غرق شوند.",
		"lose_fa": "باخت: کشتی غرق شود.",
		"objective_type": "sink_all",
		"objective_fa": "همه موج‌های دشمن را غرق کن.",
		"reward_id": "rwd_multi_wave",
		"failure_rule": "player_sunk_or_abandon_or_flee",
		"environment": "clear",
		"description_fa": "دو موج دشمن با فاصله تعمیر.",
	},
	"msn_waves": {
		"name_fa": "مأموریت چندموجی",
		"level": 2,
		"weather": "clear",
		"wind_dir_deg": 0.0,
		"distance": 420.0,
		"dest_fa": "منطقهٔ نبرد چندموجی",
		"planned_minutes": 45.0,
		"enemies": ["fast_rowboat"],
		"waves": [["fast_rowboat"], ["archer_boat", "fast_rowboat"]],
		"traders": [],
		"loot": {"coin": 500, "wood": 40},
		"xp": 120,
		"goal_fa": "همه موج‌های دشمن را غرق کن.",
		"win_fa": "پیروزی: همه موج‌ها غرق شوند.",
		"lose_fa": "باخت: کشتی غرق شود.",
		"objective_type": "sink_all",
		"objective_fa": "همه موج‌های دشمن را غرق کن.",
		"reward_id": "rwd_multi_wave",
		"failure_rule": "player_sunk_or_abandon_or_flee",
		"environment": "clear",
		"description_fa": "دو موج دشمن با فاصله تعمیر.",
	},
}
const MISSION_ORDER := ["msn_calm_coast", "msn_trade_route", "msn_pirate_ambush", "msn_group_assault"]

const REWARDS := {
	"rwd_calm_coast": {"id": "rwd_calm_coast", "loot": {"coin": 160, "wood": 30, "food": 20}, "xp": 40},
	"rwd_trade_route": {"id": "rwd_trade_route", "loot": {"coin": 340, "cloth": 30, "crystal": 4, "wood": 40}, "xp": 80},
	"rwd_pirate_ambush": {"id": "rwd_pirate_ambush", "loot": {"coin": 780, "sulfur": 25, "crystal": 10, "cloth": 40}, "xp": 160},
	"rwd_group_assault": {"id": "rwd_group_assault", "loot": {"coin": 900, "crystal": 12, "sulfur": 20}, "xp": 220},
	"rwd_multi_wave": {"id": "rwd_multi_wave", "loot": {"coin": 500, "wood": 40}, "xp": 120},
}

const CAPTAIN_LEVELS := [
	{"level": 1, "xp_required": 0, "power_mult": 1.00, "unlocks": ["basic_missions"]},
	{"level": 2, "xp_required": 100, "power_mult": 1.05, "unlocks": ["medium_missions", "better_equipment"]},
	{"level": 3, "xp_required": 260, "power_mult": 1.10, "unlocks": ["hard_missions", "extra_capacity"]},
	{"level": 4, "xp_required": 500, "power_mult": 1.15, "unlocks": ["new_ship"]},
	{"level": 5, "xp_required": 840, "power_mult": 1.20, "unlocks": ["elite_missions"]},
]

static func captain_level_for_xp(xp: int) -> int:
	var out := 1
	for row in CAPTAIN_LEVELS:
		if xp >= int(row["xp_required"]):
			out = int(row["level"])
		else:
			break
	return out

static func captain_xp_to_next(xp: int) -> int:
	var lvl := captain_level_for_xp(xp)
	for row in CAPTAIN_LEVELS:
		if int(row["level"]) == lvl + 1:
			return max(0, int(row["xp_required"]) - xp)
	return 0

static func captain_power_mult(level: int) -> float:
	for row in CAPTAIN_LEVELS:
		if int(row["level"]) == level:
			return float(row["power_mult"])
	return 1.0

static func captain_unlocks(level: int) -> Array:
	for row in CAPTAIN_LEVELS:
		if int(row["level"]) == level:
			return (row["unlocks"] as Array).duplicate()
	return []

const BUILDING_ORDER := ["dock", "shipyard", "warehouse", "repair_yard", "barracks", "armory", "market", "lookout", "captain_quarters"]

const BUILDINGS := {
	"dock": {"name_fa": "اسکله", "max_level": 30, "prereq": []},
	"shipyard": {"name_fa": "کشتی‌سازی", "max_level": 30, "prereq": [{"building": "dock", "level": 2}]},
	"warehouse": {"name_fa": "انبار", "max_level": 30, "prereq": [{"building": "dock", "level": 1}]},
	"repair_yard": {"name_fa": "تعمیرگاه", "max_level": 30, "prereq": [{"building": "dock", "level": 3}]},
	"barracks": {"name_fa": "سربازخانه", "max_level": 30, "prereq": [{"building": "dock", "level": 4}]},
	"armory": {"name_fa": "انبار مهمات", "max_level": 30, "prereq": [{"building": "shipyard", "level": 2}]},
	"market": {"name_fa": "بازار", "max_level": 30, "prereq": [{"building": "dock", "level": 5}]},
	"lookout": {"name_fa": "دیده‌بانی", "max_level": 30, "prereq": [{"building": "dock", "level": 6}]},
	"captain_quarters": {"name_fa": "اقامتگاه ناخدا", "max_level": 30, "prereq": [{"building": "dock", "level": 8}]},
}

static func building_def(key: String) -> Dictionary:
	return BUILDINGS.get(key, {})

static func building_name(key: String) -> String:
	return str(BUILDINGS.get(key, {}).get("name_fa", key))

static func building_prerequisites(key: String) -> Array:
	return (BUILDINGS.get(key, {}).get("prereq", []) as Array).duplicate()

static func building_cost(key: String, target_level: int) -> Dictionary:
	var base := 100
	match key:
		"dock": base = 120
		"shipyard": base = 200
		"warehouse": base = 150
		"repair_yard": base = 180
		"barracks": base = 160
		"armory": base = 220
		"market": base = 240
		"lookout": base = 130
		"captain_quarters": base = 300
	var lvl := maxi(1, target_level)
	var coin := int(round(float(base) * pow(1.12, float(lvl - 1))))
	var wood := int(round(float(base) * 0.5 * pow(1.10, float(lvl - 1))))
	return {"coin": coin, "wood": wood}

static func building_effect(key: String, level: int) -> Dictionary:
	var l := maxi(0, level)
	match key:
		"warehouse":
			return {"warehouse_mult": 1.0 + 0.05 * float(l)}
		"repair_yard":
			return {"repair_discount": clampf(0.30 * (1.0 - exp(-float(l) / 8.0)), 0.0, 0.30)}
		"market":
			return {"reward_mult": 1.0 + 0.03 * float(l)}
		"shipyard":
			return {"unlock_ships": l >= 5}
		"barracks":
			return {"crew_capacity_mult": 1.0 + 0.04 * float(l)}
		"armory":
			return {"equipment_slots_bonus": int(l / 5)}
		"lookout":
			return {"detection_mult": 1.0 + 0.02 * float(l)}
		"captain_quarters":
			return {"captain_xp_mult": 1.0 + 0.05 * float(l)}
		"dock":
			return {"harbor_level_bonus": l}
	return {}


static func ship_def(ship_class: String) -> Dictionary:
	var cls := resolve_ship_class(ship_class)
	return SHIPS.get(cls, {})


static func ship_attack_text(ship_class: String) -> String:
	return FleetConfig.attack_text(ship_def(ship_class))

static func weapon_def(weapon_key: String) -> Dictionary:
	return WEAPONS.get(weapon_key, {})


static func ship_icon_path(ship_class: String) -> String:
	if TRADER_SHIPS.has(ship_class):
		return str(TRADER_SHIPS[ship_class].get("icon", ""))
	return str(ship_def(ship_class).get("icon", ""))

const ENEMY_ALIASES := {
	"fireship": "fire_ship",
	"fireboat": "fire_ship",
	"commander": "commander_ship",
	"flagship": "commander_ship",
	"boarder": "boarder_ship",
	"grappler": "boarder_ship",
	"catapult_ship": "heavy_catapult",
	"heavy_warship": "commander_ship",
}

static func resolve_enemy_class(enemy_key: String) -> String:
	var key := str(enemy_key)
	if ENEMIES.has(key):
		return key
	if ENEMY_ALIASES.has(key):
		return str(ENEMY_ALIASES[key])
	return key

static func enemy_def(enemy_key: String) -> Dictionary:
	return ENEMIES.get(resolve_enemy_class(enemy_key), {})

static func mission_def(mission_key: String) -> Dictionary:
	return MISSIONS.get(mission_key, {})

static func mission_waves(mission_key: String) -> Array:
	var m: Dictionary = MISSIONS.get(mission_key, {})
	if m.has("waves") and m["waves"] is Array:
		return (m["waves"] as Array).duplicate(true)
	return [m.get("enemies", []).duplicate()]

static func mission_objective_type(mission_key: String) -> String:
	return str(MISSIONS.get(mission_key, {}).get("objective_type", "sink_all"))

static func mission_objective_text(mission_key: String) -> String:
	return str(MISSIONS.get(mission_key, {}).get("objective_fa", MISSIONS.get(mission_key, {}).get("goal_fa", "")))

static func mission_reward_id(mission_key: String) -> String:
	return str(MISSIONS.get(mission_key, {}).get("reward_id", ""))

static func mission_failure_rule(mission_key: String) -> String:
	return str(MISSIONS.get(mission_key, {}).get("failure_rule", "player_sunk"))

static func mission_environment(mission_key: String) -> String:
	return str(MISSIONS.get(mission_key, {}).get("environment", MISSIONS.get(mission_key, {}).get("weather", "clear")))

static func mission_reward_def(mission_key: String) -> Dictionary:
	var rid := mission_reward_id(mission_key)
	if rid != "" and REWARDS.has(rid):
		return REWARDS[rid]
	var m: Dictionary = MISSIONS.get(mission_key, {})
	return {"id": rid, "loot": m.get("loot", {}).duplicate(), "xp": int(m.get("xp", 0))}

static func weather_name(weather_key: String) -> String:
	return str(WEATHERS.get(weather_key, {}).get("name_fa", weather_key))

static func resource_name(resource: String) -> String:
	return str(RESOURCE_NAMES_FA.get(resource, resource))

static func component_name(component: String) -> String:
	return str(COMPONENT_NAMES_FA.get(component, component))
