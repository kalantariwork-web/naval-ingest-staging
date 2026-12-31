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


func daily_cap(resource: String) -> float:
	if not DAILY_CAP_L1.has(resource):
		return 0.0
	return float(DAILY_CAP_L1[resource]) * pow(float(DAILY_CAP_L30[resource]) / float(DAILY_CAP_L1[resource]), float(level - 1) / float(MAX_LEVEL - 1))


func warehouse_capacity(resource: String) -> int:
	return int(floor(maxf(WAREHOUSE_MIN, WAREHOUSE_MULT * daily_cap(resource))))


func get_amount(resource: String) -> int:
	return int(stock.get(resource, 0))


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
	return {"id": id, "name_fa": name_fa, "level": level, "stock": stock.duplicate()}


static func from_dict(d: Dictionary) -> Harbor:
	var h := Harbor.new(str(d.get("id", "")), str(d.get("name_fa", "بندر سیراف")), int(d.get("level", 1)))
	var s: Dictionary = d.get("stock", {})
	for r in GameData.RESOURCES:
		h.stock[r] = int(s.get(r, 0))
	return h
