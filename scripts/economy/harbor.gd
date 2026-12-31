class_name Harbor
extends RefCounted
## بندر: سطح، انبار و سقف ظرفیت انبار.
## ظرفیت انبار: W_r(L) = max(1000, 3 × C_r(L))
## سقف روزانه: C(L) = C1 × (C30 / C1)^((L - 1) / 29)

const MAX_LEVEL := 30
const DAILY_CAP_L1 := {"wood": 100.0, "crystal": 100.0, "sulfur": 100.0, "food": 100.0, "water": 100.0, "cloth": 100.0, "coin": 200.0}
const DAILY_CAP_L30 := {"wood": 500000.0, "crystal": 100000.0, "sulfur": 200000.0, "food": 600000.0, "water": 100000.0, "cloth": 100000.0, "coin": 1000000.0}
const WAREHOUSE_MIN := 1000.0
const WAREHOUSE_MULT := 3.0

var id := ""
var name_fa := "بندر سیراف"
var level := 1
var stock: Dictionary = {}
var buildings: Dictionary = {}
var overflow: Dictionary = {}
var overflow_lost: Dictionary = {}
var last_overflow: Dictionary = {}
var lost: Dictionary = {}


func _init(p_id := "", p_name := "بندر سیراف", p_level := 1) -> void:
	id = p_id if p_id != "" else Ids.new_id("harbor")
	name_fa = p_name
	level = clampi(p_level, 1, MAX_LEVEL)
	for r in GameData.RESOURCES:
		stock[r] = 0
	for b in GameData.BUILDING_ORDER:
		buildings[b] = 0
	if buildings.has("dock"):
		buildings["dock"] = 1


func daily_cap(resource: String) -> float:
	if not DAILY_CAP_L1.has(resource):
		return 0.0
	return float(DAILY_CAP_L1[resource]) * pow(float(DAILY_CAP_L30[resource]) / float(DAILY_CAP_L1[resource]), float(level - 1) / float(MAX_LEVEL - 1))


func warehouse_capacity(resource: String) -> int:
	var base := int(floor(maxf(WAREHOUSE_MIN, WAREHOUSE_MULT * daily_cap(resource))))
	var mult := float(GameData.building_effect("warehouse", building_level("warehouse")).get("warehouse_mult", 1.0))
	return int(floor(float(base) * mult))


func get_amount(resource: String) -> int:
	return int(stock.get(resource, 0))


func reward_mult() -> float:
	return float(GameData.building_effect("market", building_level("market")).get("reward_mult", 1.0))


func repair_discount() -> float:
	return float(GameData.building_effect("repair_yard", building_level("repair_yard")).get("repair_discount", 0.0))


## افزودن به انبار. مقدار برگشتی = مقدار واقعاً ذخیره‌شده؛ مازاد بر ظرفیت از بین می‌رود.
func add(resource: String, amount: int) -> int:
	if amount <= 0 or not stock.has(resource):
		return 0
	var room: int = warehouse_capacity(resource) - int(stock[resource])
	var stored: int = clampi(amount, 0, max(0, room))
	var lost_amount: int = max(0, amount - stored)
	stock[resource] = int(stock[resource]) + stored
	var report := {resource: lost_amount}
	overflow = report.duplicate()
	overflow_lost = report.duplicate()
	last_overflow = report.duplicate()
	lost = report.duplicate()
	return stored


func add_resource(resource: String, amount: int) -> Dictionary:
	var stored := add(resource, amount)
	var lost_amount: int = max(0, amount - stored)
	return {"stored": stored, "lost": lost_amount, "overflow": lost_amount, "capacity": warehouse_capacity(resource)}


func receive(resource: String, amount: int) -> int:
	return add(resource, amount)


func can_afford(costs: Dictionary) -> bool:
	for r in costs:
		if get_amount(str(r)) < int(costs[r]):
			return false
	return true


func spend(costs: Dictionary) -> bool:
	if not can_afford(costs):
		return false
	for r in costs:
		stock[str(r)] = get_amount(str(r)) - int(costs[r])
	return true


func to_dict() -> Dictionary:
	return {"id": id, "name_fa": name_fa, "level": level, "stock": stock.duplicate(), "buildings": buildings.duplicate()}


func building_level(key: String) -> int:
	return int(buildings.get(key, 0))


func building_max_level(key: String) -> int:
	return int(GameData.building_def(key).get("max_level", 30))


func building_prerequisites_met(key: String) -> bool:
	for req in GameData.building_prerequisites(key):
		if building_level(str(req.get("building", ""))) < int(req.get("level", 1)):
			return false
	return true


func building_upgrade_cost(key: String) -> Dictionary:
	var next_level := building_level(key) + 1
	return GameData.building_cost(key, next_level)


func can_upgrade_building(key: String) -> bool:
	if not GameData.BUILDINGS.has(key):
		return false
	if building_level(key) >= building_max_level(key):
		return false
	if not building_prerequisites_met(key):
		return false
	return can_afford(building_upgrade_cost(key))


func upgrade_building(key: String) -> Dictionary:
	if not GameData.BUILDINGS.has(key):
		return {"ok": false, "reason": "ساختمان نامعتبر"}
	if building_level(key) >= building_max_level(key):
		return {"ok": false, "reason": "به حداکثر سطح رسیده است"}
	if not building_prerequisites_met(key):
		return {"ok": false, "reason": "پیش‌نیازها برآورده نشده‌اند"}
	var cost := building_upgrade_cost(key)
	if not spend(cost):
		return {"ok": false, "reason": "منابع کافی نیست", "cost": cost}
	buildings[key] = building_level(key) + 1
	return {"ok": true, "reason": "", "building": key, "level": int(buildings[key]), "cost": cost}


static func from_dict(d: Dictionary) -> Harbor:
	var h := Harbor.new(str(d.get("id", "")), str(d.get("name_fa", "بندر سیراف")), int(d.get("level", 1)))
	var s: Dictionary = d.get("stock", {})
	for r in GameData.RESOURCES:
		h.stock[r] = int(s.get(r, 0))
	var b: Dictionary = d.get("buildings", {})
	for key in GameData.BUILDING_ORDER:
		h.buildings[key] = int(b.get(key, 0))
	if int(h.buildings.get("dock", 0)) <= 0:
		h.buildings["dock"] = 1
	return h
