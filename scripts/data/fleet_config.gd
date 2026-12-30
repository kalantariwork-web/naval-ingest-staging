class_name FleetConfig
extends RefCounted
## تنظیمات مرکزی ناوگان (مرحلهٔ ۱): شناسه‌ها، ترتیب قدرت، جان، سلاح‌ها و آیکون‌ها.
## اعداد پایه در همین فایل‌اند تا بدون تغییر کد عوض شوند.

## رده‌های بازیکن از قوی‌ترین (۱) تا ضعیف‌ترین (۵).
const SHIP_ORDER := ["ship_steamboat", "ship_ballista", "ship_catapult", "ship_rocketship", "ship_ram"]

## نگاشت امن و قابل تکرار شناسه‌های قدیمی به شناسه‌های جدید.
const LEGACY_SHIP_IDS := {
	"warship": "ship_steamboat",
	"merchant": "ship_catapult",
	"light": "ship_ram",
}

## اگر شناسه‌ای ناشناخته بود، کشتی ناپدید نشود و به ضعیف‌ترین رده هم نیفتد.
const UNKNOWN_SHIP_FALLBACK := "ship_steamboat"

const SHIP_ICON_DIR := "res://assets/icons/ships/"

## ناوگان پنج‌گانهٔ بازیکن. جان بر حسب HP، سرعت بر حسب گره، فاصله‌ها بر حسب متر.
const SHIPS := {
	"ship_steamboat": {
		"name_fa": "کشتی بخار",
		"rank": 1,
		"icon": "res://assets/icons/ships/ship_steamboat.png",
		"golden_shield": true,
		"role_fa": "قوی‌ترین؛ چند سلاح سنگین با شلیک اصلی ۵۰۰",
		"hull_hp": 4000.0,
		"armor": "heavy_plating",
		"speed_kn": 7.0,
		"cargo": 180,
		"crew": 36,
		"weapon_slots": 4,
		"ammo_capacity": 120,
		"agility": 0.55,
		"agility_fa": "کم",
		"main_damage": 500.0,
		"components": {"sail": 1400.0, "mast": 1050.0, "rudder": 700.0, "deck": 1400.0, "magazine": 950.0},
		"weapons": ["steam_cannon", "heavy_harpoon", "fire_pot"],
		"length": 34.0,
		"width": 10.5,
		"mast_h": 19.0,
		"colors": {"hull": Color(0.33, 0.20, 0.12), "deck": Color(0.50, 0.38, 0.24), "sail": Color(0.92, 0.88, 0.78), "flag": Color(0.85, 0.62, 0.18)},
	},
	"ship_ballista": {
		"name_fa": "کشتی بالستیک",
		"rank": 2,
		"icon": "res://assets/icons/ships/ship_ballista.png",
		"golden_shield": false,
		"role_fa": "برد زیاد، بارگذاری متوسط، نفوذ بالا به بدنه و دکل",
		"hull_hp": 2800.0,
		"armor": "reinforced_wood",
		"speed_kn": 8.0,
		"cargo": 160,
		"crew": 26,
		"weapon_slots": 3,
		"ammo_capacity": 90,
		"agility": 0.70,
		"agility_fa": "کم",
		"main_damage": 380.0,
		"components": {"sail": 1000.0, "mast": 800.0, "rudder": 520.0, "deck": 1000.0, "magazine": 700.0},
		"weapons": ["naval_ballista", "heavy_harpoon"],
		"length": 28.0,
		"width": 8.4,
		"mast_h": 17.0,
		"colors": {"hull": Color(0.42, 0.26, 0.15), "deck": Color(0.62, 0.48, 0.30), "sail": Color(0.90, 0.87, 0.74), "flag": Color(0.20, 0.42, 0.72)},
	},
	"ship_catapult": {
		"name_fa": "کشتی منجنیق",
		"rank": 3,
		"icon": "res://assets/icons/ships/ship_catapult.png",
		"golden_shield": false,
		"role_fa": "محدوده‌ای و آتش‌زا؛ بارگذاری کندتر",
		"hull_hp": 2000.0,
		"armor": "wood",
		"speed_kn": 8.5,
		"cargo": 300,
		"crew": 20,
		"weapon_slots": 2,
		"ammo_capacity": 60,
		"agility": 0.9,
		"agility_fa": "متوسط",
		"main_damage": 280.0,
		"components": {"sail": 800.0, "mast": 600.0, "rudder": 400.0, "deck": 800.0, "magazine": 500.0},
		"weapons": ["catapult", "fire_pot"],
		"length": 24.0,
		"width": 7.2,
		"mast_h": 15.0,
		"colors": {"hull": Color(0.45, 0.30, 0.17), "deck": Color(0.65, 0.50, 0.32), "sail": Color(0.90, 0.84, 0.68), "flag": Color(0.80, 0.55, 0.10)},
	},
	"ship_rocketship": {
		"name_fa": "کشتی راکتی",
		"rank": 4,
		"icon": "res://assets/icons/ships/ship_rocketship.png",
		"golden_shield": false,
		"role_fa": "سریع و ضربه‌ای؛ رگبار ۴ راکت ۶۰ تایی (جمع ۲۴۰)، مهمات کم",
		"hull_hp": 1200.0,
		"armor": "wood",
		"speed_kn": 11.0,
		"cargo": 110,
		"crew": 12,
		"weapon_slots": 2,
		"ammo_capacity": 32,
		"agility": 1.15,
		"agility_fa": "زیاد",
		"main_damage": 60.0,
		"salvo_count": 4,
		"components": {"sail": 520.0, "mast": 420.0, "rudder": 300.0, "deck": 520.0, "magazine": 340.0},
		"weapons": ["rocket_rack", "heavy_bow"],
		"length": 18.0,
		"width": 5.4,
		"mast_h": 12.5,
		"colors": {"hull": Color(0.55, 0.38, 0.20), "deck": Color(0.72, 0.55, 0.34), "sail": Color(0.93, 0.88, 0.72), "flag": Color(0.88, 0.36, 0.16)},
	},
	"ship_ram": {
		"name_fa": "کشتی دژکوب",
		"rank": 5,
		"icon": "res://assets/icons/ships/ship_ram.png",
		"golden_shield": false,
		"role_fa": "ضعیف‌ترین؛ برخورد مستقیم از جلو ۱۲۰۰، برخورد از پهلو خیلی کمتر",
		"hull_hp": 800.0,
		"armor": "reinforced_wood",
		"speed_kn": 13.0,
		"cargo": 100,
		"crew": 8,
		"weapon_slots": 1,
		"ammo_capacity": 0,
		"agility": 1.35,
		"agility_fa": "زیاد",
		"main_damage": 0.0,
		"ram_damage": 1200.0,
		"ram_front_angle_deg": 45.0,
		"ram_side_mult": 0.15,
		"ram_self_damage": 120.0,
		"components": {"sail": 450.0, "mast": 350.0, "rudder": 250.0, "deck": 450.0, "magazine": 300.0},
		"weapons": [],
		"length": 14.0,
		"width": 4.0,
		"mast_h": 9.0,
		"colors": {"hull": Color(0.55, 0.36, 0.20), "deck": Color(0.72, 0.55, 0.35), "sail": Color(0.93, 0.88, 0.75), "flag": Color(0.10, 0.55, 0.50)},
	},
}

## سلاح‌های بازیکن. آسیب پایه هر پرتابه، بارگذاری (ثانیه واقعی)، برد (متر).
## salvo = تعداد پرتابه در هر نوبت شلیک؛ component_weights = وزن انتخاب جزء اصابت.
const WEAPONS := {
	"steam_cannon": {
		"name_fa": "توپ بخار", "damage": 500.0, "reload": 6.5, "range": 320.0, "salvo": 1,
		"accuracy_mult": 1.0, "ammo_per_shot": 1, "role_fa": "شلیک اصلی بخار",
	},
	"naval_ballista": {
		"name_fa": "بالستیک دریایی", "damage": 380.0, "reload": 5.5, "range": 360.0, "salvo": 1,
		"accuracy_mult": 1.05, "ammo_per_shot": 1, "role_fa": "نفوذ بالا به بدنه و دکل",
		"component_weights": {"hull": 45, "mast": 30, "deck": 10, "sail": 5, "rudder": 5, "magazine": 5},
	},
	"catapult": {
		"name_fa": "منجنیق", "damage": 280.0, "reload": 9.0, "range": 280.0, "salvo": 1,
		"accuracy_mult": 0.9, "ammo_per_shot": 1, "role_fa": "محدوده‌ای و آتش‌زا",
		"splash_radius": 35.0, "splash_mult": 0.5,
		"burn_chance": 0.35, "burn_damage": 15.0, "burn_interval": 2.0, "burn_duration": 8.0,
	},
	"rocket_rack": {
		"name_fa": "رگبار راکت", "damage": 60.0, "reload": 4.0, "range": 230.0, "salvo": 4,
		"accuracy_mult": 0.85, "ammo_per_shot": 1, "role_fa": "۴ راکت ۶۰ تایی در هر رگبار",
	},
	"heavy_harpoon": {
		"name_fa": "زوبین سنگین", "damage": 150.0, "reload": 8.0, "range": 220.0, "salvo": 1,
		"accuracy_mult": 1.0, "ammo_per_shot": 1, "role_fa": "سلاح کمکی",
	},
	"fire_pot": {
		"name_fa": "کوزه آتش‌زا", "damage": 90.0, "reload": 10.0, "range": 140.0, "salvo": 1,
		"accuracy_mult": 0.9, "ammo_per_shot": 1, "role_fa": "سلاح کمکی آتش‌زا",
		"burn_chance": 0.35, "burn_damage": 15.0, "burn_interval": 2.0, "burn_duration": 8.0,
	},
	"heavy_bow": {
		"name_fa": "کمان سنگین", "damage": 40.0, "reload": 3.0, "range": 180.0, "salvo": 1,
		"accuracy_mult": 1.0, "ammo_per_shot": 1, "role_fa": "سلاح کمکی سبک",
	},
}
const WEAPON_ORDER := ["steam_cannon", "naval_ballista", "catapult", "rocket_rack", "heavy_harpoon", "fire_pot", "heavy_bow"]

## کشتی‌های تجاری بی‌طرف: گروه مستقل اقتصادی، جدا از ناوگان بازیکن و جدا از دشمنان.
const TRADER_SHIPS := {
	"merchant_transport": {
		"name_fa": "کشتی تجاری بی‌طرف",
		"role": "trader",
		"badge_fa": "تجاری بی‌طرف — نه دشمن",
		"icon": "res://assets/icons/ships/ship_catapult.png",
		"hull_hp": 2000.0,
		"armor": "wood",
		"speed_kn": 9.0,
		"cargo": 300,
		"crew": 20,
		"weapon_slots": 2,
		"agility": 0.9,
		"agility_fa": "متوسط",
		"components": {"sail": 800.0, "mast": 600.0, "rudder": 400.0, "deck": 800.0, "magazine": 500.0},
		"weapons": [],
		"length": 22.0,
		"width": 6.5,
		"mast_h": 15.0,
		"colors": {"hull": Color(0.45, 0.30, 0.17), "deck": Color(0.65, 0.50, 0.32), "sail": Color(0.90, 0.84, 0.68), "flag": Color(0.80, 0.55, 0.10)},
	},
}
const TRADER_ORDER := ["merchant_transport"]


## متن کوتاه قدرت حمله برای کارت کشتی.
static func attack_text(def: Dictionary) -> String:
	if def.has("ram_damage"):
		return "برخورد مستقیم %d (پهلو %d٪)" % [int(def["ram_damage"]), int(round(float(def.get("ram_side_mult", 0.15)) * 100.0))]
	var salvo := int(def.get("salvo_count", 1))
	var dmg := float(def.get("main_damage", 0.0))
	if salvo > 1:
		return "%d × %d = %d" % [salvo, int(dmg), int(round(dmg * salvo))]
	return "%d" % int(round(dmg))
