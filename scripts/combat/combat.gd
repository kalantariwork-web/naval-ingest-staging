class_name Combat
extends RefCounted
## فرمول آسیب و انتخاب جزء اصابت‌شده.
## Damage = BaseDamage × Upgrade × HitMultiplier × ArmorFactor

const HIT_MULTIPLIER_HIT := 1.0
const HIT_MULTIPLIER_MISS := 0.0


## ArmorFactor = 1 - درصد کاهش آسیب زره.
static func armor_factor(armor_key: String) -> float:
	var a: Dictionary = GameData.ARMOR_TYPES.get(armor_key, GameData.ARMOR_TYPES["wood"])
	return 1.0 - float(a["reduction"])


static func compute_damage(base_damage: float, upgrade: float = 1.0, hit_multiplier: float = HIT_MULTIPLIER_HIT, p_armor_factor: float = 1.0) -> float:
	return base_damage * upgrade * hit_multiplier * p_armor_factor


## انتخاب تصادفی جزء اصابت‌شده بر اساس وزن‌های GameData.COMPONENT_HIT_WEIGHTS.
## وزن‌های جایگزین (مثلاً بالستیک: نفوذ بالا به بدنه و دکل)؛ خالی یعنی وزن‌های پیش‌فرض.
static func pick_component(rng: RandomNumberGenerator, weights: Dictionary = {}) -> String:
	var table: Dictionary = weights if not weights.is_empty() else GameData.COMPONENT_HIT_WEIGHTS
	var total := 0
	for c in GameData.COMPONENTS:
		total += int(table.get(c, 0))
	if total <= 0:
		return "hull"
	var roll := rng.randi_range(1, total)
	var acc := 0
	for c in GameData.COMPONENTS:
		acc += int(table.get(c, 0))
		if roll <= acc:
			return c
	return "hull"
