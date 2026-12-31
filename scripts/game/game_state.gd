class_name GameState
extends RefCounted
## وضعیت پایدار بازی (قابل ذخیره): بازیکن، بندر، کشتی‌ها، تراکنش‌های غنیمت.
## شناسه‌ها از ابتدا جدا هستند تا اتصال آینده به سرور EGHLIM ساده باشد:
## Player ID، Harbor ID، Ship ID، Crew ID، Mission ID، Reward Transaction ID.

const SAVE_VERSION := 2
const INITIAL_STOCK := {"coin": 600, "wood": 300, "crystal": 15, "sulfur": 40, "cloth": 80, "food": 600, "water": 600}
const STARVATION_HULL_DAMAGE_PER_UNIT := 5.0
const SINK_RECOVERY_HULL_RATIO := 0.15
const COMPONENT_REPAIR_ORDER := ["hull", "rudder", "sail", "mast", "deck", "magazine"]

var player: Dictionary = {}
var harbor: Harbor = null
var ships: Dictionary = {}
var captured_ships: Array = []
var looted_traders: Array = []
var reward_transactions: Array = []
var current_mission_id := ""
var active_ship_id := ""
## گزارش مهاجرت ذخیره‌های قدیمی (شناسه‌های تبدیل‌شده یا ناشناخته).
var migration_report: Array = []
var voyage: Dictionary = {}


static func new_game() -> GameState:
	var gs := GameState.new()
	gs.harbor = Harbor.new("", "بندر سیراف", 1)
	for r in INITIAL_STOCK:
		gs.harbor.stock[r] = int(INITIAL_STOCK[r])
	gs.player = {"id": Ids.new_id("player"), "name_fa": "ناخدا", "harbor_id": gs.harbor.id, "xp": 0, "missions_completed": 0, "reputation": 100, "captain_level": 1, "level": 1}
	for cls in GameData.SHIP_ORDER:
		var def: Dictionary = GameData.SHIPS[cls]
		var comps := {"hull": float(def["hull_hp"])}
		var comp_def: Dictionary = def["components"]
		for c in comp_def:
			comps[c] = float(comp_def[c])
		var sid := Ids.new_id("ship")
		gs.ships[sid] = {"id": sid, "class": cls, "name_fa": str(def["name_fa"]), "components": comps, "upgrade": 1.0, 	"load": {"food": 0, "water": 0}, "crew": GameData.default_crew_counts(cls), "crew_losses": {}, "crew_experience": 0.0, "crew_health": 1.0, "equipment": {}}
	gs.active_ship_id = gs.ship_ids()[0]
	return gs


func ship_ids() -> Array:
	var out := []
	for cls in GameData.SHIP_ORDER:
		for sid in ships:
			if str(ships[sid]["class"]) == cls:
				out.append(str(sid))
	for sid in ships:
		if not out.has(str(sid)):
			out.append(str(sid))
	return out


func get_ship(ship_id: String) -> Dictionary:
	return ships.get(ship_id, {})


func crew(ship_id: String) -> int:
	return ship_crew(ship_id)


func ship_crew(ship_id: String) -> int:
	if not ships.has(ship_id):
		return 0
	var c: Dictionary = ships[ship_id].get("crew", {})
	if c is Dictionary and not c.is_empty():
		var total := 0
		for k in c:
			total += int(c[k])
		return total
	var def: Dictionary = GameData.SHIPS.get(GameData.resolve_ship_class(str(ships[ship_id]["class"])), {})
	return int(def.get("crew", 0))


func crew_counts(ship_id: String) -> Dictionary:
	if not ships.has(ship_id):
		return {}
	var c: Dictionary = ships[ship_id].get("crew", {})
	if not (c is Dictionary) or c.is_empty():
		c = GameData.default_crew_counts(str(ships[ship_id]["class"]))
		ships[ship_id]["crew"] = c.duplicate()
	return (ships[ship_id]["crew"] as Dictionary).duplicate()


func crew_capacity(ship_id: String) -> int:
	if not ships.has(ship_id):
		return 0
	var cls: String = GameData.resolve_ship_class(str(ships[ship_id]["class"]))
	var def: Dictionary = GameData.SHIPS.get(cls, {})
	var cap := int(def.get("crew_capacity", def.get("crew", 0)))
	var mult := float(GameData.building_effect("barracks", harbor.building_level("barracks")).get("crew_capacity_mult", 1.0))
	return int(round(float(cap) * mult))


func hire_crew(ship_id: String, crew_type: String, count: int = 1) -> Dictionary:
	if not ships.has(ship_id) or count <= 0 or not GameData.CREW_TYPES.has(crew_type):
		return {"ok": false, "reason": "پارامتر نامعتبر", "hired": 0, "cost": 0}
	var cap: int = crew_capacity(ship_id)
	var total: int = ship_crew(ship_id)
	if total + count > cap:
		return {"ok": false, "reason": "ظرفیت خدمه تکمیل است", "hired": 0, "cost": 0}
	var cost: int = int(GameData.CREW_TYPES[crew_type]["cost"]) * count
	if not harbor.can_afford({"coin": cost}):
		return {"ok": false, "reason": "سکه کافی نیست", "hired": 0, "cost": 0}
	harbor.spend({"coin": cost})
	var c := crew_counts(ship_id)
	c[crew_type] = int(c.get(crew_type, 0)) + count
	ships[ship_id]["crew"] = c
	return {"ok": true, "reason": "", "hired": count, "cost": cost}

func crew_experience(ship_id: String) -> float:
	if not ships.has(ship_id):
		return 0.0
	return float(ships[ship_id].get("crew_experience", 0.0))

func crew_health_state(ship_id: String) -> float:
	if not ships.has(ship_id):
		return 1.0
	return float(ships[ship_id].get("crew_health", 1.0))

func crew_wage(ship_id: String) -> int:
	if not ships.has(ship_id):
		return 0
	var c := crew_counts(ship_id)
	var total := 0
	for t in c:
		total += int(c[t]) * int(GameData.CREW_TYPES.get(t, {}).get("wage", 1))
	return total

func pay_crew_wages(ship_id: String) -> Dictionary:
	var cost := crew_wage(ship_id)
	if not harbor.can_afford({"coin": cost}):
		return {"ok": false, "reason": "سکه کافی نیست", "cost": cost}
	harbor.spend({"coin": cost})
	return {"ok": true, "reason": "", "cost": cost}

func apply_crew_experience(ship_id: String, amount: float) -> void:
	if not ships.has(ship_id):
		return
	ships[ship_id]["crew_experience"] = float(ships[ship_id].get("crew_experience", 0.0)) + amount

func apply_crew_health(ship_id: String, amount: float) -> void:
	if not ships.has(ship_id):
		return
	ships[ship_id]["crew_health"] = clampf(float(ships[ship_id].get("crew_health", 1.0)) + amount, 0.0, 1.0)

func can_build_ship(ship_class: String) -> bool:
	var cls := GameData.resolve_ship_class(ship_class)
	if not GameData.SHIPS.has(cls):
		return false
	if harbor.building_level("shipyard") < GameData.shipyard_required_level(cls):
		return false
	return harbor.can_afford(GameData.ship_build_cost(cls))

func build_ship(ship_class: String, ship_name: String = "") -> Dictionary:
	var cls := GameData.resolve_ship_class(ship_class)
	if not GameData.SHIPS.has(cls):
		return {"ok": false, "reason": "کشتی نامعتبر"}
	if harbor.building_level("shipyard") < GameData.shipyard_required_level(cls):
		return {"ok": false, "reason": "سطح کشتی‌سازی کافی نیست"}
	var cost := GameData.ship_build_cost(cls)
	if not harbor.spend(cost):
		return {"ok": false, "reason": "منابع کافی نیست", "cost": cost}
	var sid := Ids.new_id("ship")
	var def: Dictionary = GameData.SHIPS.get(cls, {})
	var comps: Dictionary = {}
	for comp in GameData.COMPONENTS:
		comps[comp] = float(def.get("hull_hp", 100.0))
	ships[sid] = {"id": sid, "class": cls, "name_fa": (ship_name if ship_name != "" else str(def["name_fa"])), "components": comps, "upgrade": 1.0, 	"load": {"food": 0, "water": 0}, "crew": GameData.default_crew_counts(cls), "crew_losses": {}, "crew_experience": 0.0, "crew_health": 1.0, "equipment": {}}
	return {"ok": true, "reason": "", "ship_id": sid, "ship_class": cls, "cost": cost}

func shipyard_level_required(ship_class: String) -> int:
	return GameData.shipyard_required_level(ship_class)

func can_upgrade_ship(ship_id: String, amount: float = 0.1) -> bool:
	if not ships.has(ship_id):
		return false
	var cls := GameData.resolve_ship_class(str(ships[ship_id]["class"]))
	if harbor.building_level("shipyard") < GameData.shipyard_required_level(cls):
		return false
	var cost := {"coin": int(ceil(amount * 500.0)), "wood": int(ceil(amount * 20.0))}
	return harbor.can_afford(cost)

func upgrade_ship(ship_id: String, amount: float = 0.1) -> Dictionary:
	if not ships.has(ship_id):
		return {"ok": false, "reason": "کشتی نامعتبر"}
	var cls := GameData.resolve_ship_class(str(ships[ship_id]["class"]))
	if harbor.building_level("shipyard") < GameData.shipyard_required_level(cls):
		return {"ok": false, "reason": "سطح کشتی‌سازی کافی نیست"}
	var cost := {"coin": int(ceil(amount * 500.0)), "wood": int(ceil(amount * 20.0))}
	if not harbor.spend(cost):
		return {"ok": false, "reason": "منابع کافی نیست", "cost": cost}
	var cur := float(ships[ship_id].get("upgrade", 1.0))
	ships[ship_id]["upgrade"] = cur + amount
	# اجزا کمی افزایش می‌یابند
	var comps: Dictionary = ships[ship_id].get("components", {})
	for c in comps:
		comps[c] = float(comps[c]) * (1.0 + amount * 0.5)
	ships[ship_id]["components"] = comps
	return {"ok": true, "reason": "", "ship_id": ship_id, "upgrade": ships[ship_id]["upgrade"], "cost": cost}


func casualties(ship_id: String) -> Dictionary:
	return crew_losses(ship_id)

func crew_losses(ship_id: String) -> Dictionary:
	if not ships.has(ship_id):
		return {}
	var l: Dictionary = ships[ship_id].get("crew_losses", {})
	if not (l is Dictionary):
		l = {}
		ships[ship_id]["crew_losses"] = l
	return l.duplicate()


func apply_crew_casualties(ship_id: String, losses: Dictionary) -> Dictionary:
	return record_crew_losses(ship_id, losses)

func record_casualties(ship_id: String, losses: Dictionary) -> Dictionary:
	return record_crew_losses(ship_id, losses)

func record_crew_losses(ship_id: String, losses: Dictionary) -> Dictionary:
	if not ships.has(ship_id):
		return {"ok": false}
	var c := crew_counts(ship_id)
	var l := crew_losses(ship_id)
	for t in losses:
		var n: int = int(losses[t])
		if n <= 0:
			continue
		c[t] = max(0, int(c.get(t, 0)) - n)
		l[t] = int(l.get(t, 0)) + n
	ships[ship_id]["crew"] = c
	ships[ship_id]["crew_losses"] = l
	return {"ok": true, "losses": l.duplicate()}


## نام‌های جایگزین برای تست‌ها/رابط
func hire_crewman(ship_id: String, crew_type: String, count: int = 1) -> Dictionary:
	return hire_crew(ship_id, crew_type, count)

func recruit_crew(ship_id: String, crew_type: String, count: int = 1) -> Dictionary:
	return hire_crew(ship_id, crew_type, count)

func crew_casualties(ship_id: String) -> Dictionary:
	return crew_losses(ship_id)


func max_component_hp(ship_class: String, component: String) -> float:
	var def: Dictionary = GameData.SHIPS.get(GameData.resolve_ship_class(ship_class), {})
	if component == "hull":
		return float(def.get("hull_hp", 1.0))
	var comp_def: Dictionary = def.get("components", {})
	return float(comp_def.get(component, 1.0))


## آذوقه لازم برای بارگیری در بندر (بر اساس زمان برنامه‌ریزی‌شده مأموریت).
func planned_supplies(ship_id: String, mission_key: String) -> Dictionary:
	var mission: Dictionary = GameData.MISSIONS[mission_key]
	var storm: bool = str(mission["weather"]) == "storm"
	return Consumption.calc(ship_crew(ship_id), float(mission["planned_minutes"]), storm, false)


func ship_food_capacity(ship_id: String) -> int:
	if not ships.has(ship_id):
		return 0
	var cls: String = GameData.resolve_ship_class(str(ships[ship_id]["class"]))
	var def: Dictionary = GameData.SHIPS.get(cls, {})
	return int(def.get("food_capacity", 0))

func ship_water_capacity(ship_id: String) -> int:
	if not ships.has(ship_id):
		return 0
	var cls: String = GameData.resolve_ship_class(str(ships[ship_id]["class"]))
	var def: Dictionary = GameData.SHIPS.get(cls, {})
	return int(def.get("water_capacity", 0))

func ship_cargo_capacity(ship_id: String) -> int:
	if not ships.has(ship_id):
		return 0
	var cls: String = GameData.resolve_ship_class(str(ships[ship_id]["class"]))
	var def: Dictionary = GameData.SHIPS.get(cls, {})
	var base := int(def.get("cargo_capacity", def.get("cargo", 0)))
	return int(round(float(base) * captain_power_mult()))

func ship_equipment_slots(ship_id: String) -> int:
	if not ships.has(ship_id):
		return 0
	var cls: String = GameData.resolve_ship_class(str(ships[ship_id]["class"]))
	var def: Dictionary = GameData.SHIPS.get(cls, {})
	return int(def.get("equipment_slots", int(def.get("weapon_slots", 1)) + 2)) + int(GameData.building_effect("armory", harbor.building_level("armory")).get("equipment_slots_bonus", 0))

## بارگیری غذا و آب از انبار بندر به کشتی.
func load_supplies(ship_id: String, mission_key: String, food_amount: int = -1, water_amount: int = -1) -> Dictionary:
	if not ships.has(ship_id) or not GameData.MISSIONS.has(mission_key):
		return {"ok": false, "reason": "کشتی یا مأموریت نامعتبر است", "need": {}}
	var need := planned_supplies(ship_id, mission_key)
	if food_amount >= 0:
		need["food"] = food_amount
	if water_amount >= 0:
		need["water"] = water_amount
	for r in ["food", "water"]:
		need[r] = max(0, int(need.get(r, 0)))
	if int(need["food"]) <= 0 or int(need["water"]) <= 0:
		return {"ok": false, "reason": "بدون آذوقه یا آب سفر شروع نمی‌شود", "need": need}
	if int(need["food"]) > ship_food_capacity(ship_id) or int(need["water"]) > ship_water_capacity(ship_id):
		return {"ok": false, "reason": "بارگیری بیش از ظرفیت کشتی است", "need": need}
	# اگر همین مأموریت قبلاً بارگیری شده باشد، دوباره سکه/انبار کم نشود.
	if current_mission_id == mission_key and active_ship_id == ship_id:
		var load: Dictionary = ships[ship_id].get("load", {})
		if int(load.get("food", 0)) == int(need["food"]) and int(load.get("water", 0)) == int(need["water"]) and harbor.can_afford({}):
			return {"ok": true, "need": need, "reason": ""}
	if not harbor.can_afford(need):
		return {"ok": false, "reason": "غذا یا آب کافی در انبار بندر نیست", "need": need}
	harbor.spend(need)
	ships[ship_id]["load"] = {"food": int(need["food"]), "water": int(need["water"])}
	active_ship_id = ship_id
	current_mission_id = mission_key
	return {"ok": true, "need": need, "reason": ""}


## اعمال نتیجه سفر: مصرف آذوقه، بازگشت باقیمانده، غنیمت، غرق شدن، تراکنش غنیمت.
## result: خروجی VoyageSession.result. end_components: جان اجزای کشتی در پایان سفر.
func apply_voyage_result(mission_key: String, ship_id: String, result: Dictionary, end_components: Dictionary = {}) -> Dictionary:
	var mission: Dictionary = GameData.MISSIONS[mission_key]
	var ship: Dictionary = ships[ship_id]
	var cls: String = GameData.resolve_ship_class(str(ship["class"]))
	var def: Dictionary = GameData.SHIPS[cls]
	var outcome: String = str(result.get("outcome", "retreat"))
	var storm: bool = bool(result.get("storm", false))
	var long_rowing: bool = bool(result.get("long_rowing", false))
	var elapsed_minutes: float = float(result.get("elapsed_minutes", 0.0))
	var crew: int = int(def["crew"])
	var consumption := Consumption.calc(crew, elapsed_minutes, storm, long_rowing)
	var load: Dictionary = ship.get("load", {"food": 0, "water": 0})
	var report := {
		"outcome": outcome, "mission_id": mission_key, "ship_id": ship_id,
		"consumption": consumption.duplicate(), "shortage": {}, "starvation_damage": 0.0,
		"supplies_returned": {}, "supplies_lost": {"food": 0, "water": 0},
		"loot_offered": {}, "loot_stored": {}, "loot_lost": {}, "overflow": {},
		"transaction_id": "",
		"xp_gained": 0, "coin_gained": 0, "repair_cost": 0,
	}

	# ۱) وضعیت اجزا در پایان سفر
	var comps: Dictionary = ship["components"]
	if not end_components.is_empty():
		for c in GameData.COMPONENTS:
			if end_components.has(c):
				comps[c] = clampf(float(end_components[c]), 0.0, max_component_hp(cls, c))
	var hull_max: float = float(def["hull_hp"])
	if outcome == "sunk" or float(comps.get("hull", 0.0)) <= 0.0:
		# کشتی آسیب‌دیده در بندر بازیابی می‌شود؛ تجهیزات دائمی حفظ می‌شوند.
		comps["hull"] = maxf(1.0, ceil(hull_max * SINK_RECOVERY_HULL_RATIO))
	ship["components"] = comps

	# ۲) کمبود آذوقه: هر واحد کمبود، آسیب گرسنگی به بدنه
	var starvation := 0.0
	for r in ["food", "water"]:
		var short: int = max(0, int(consumption[r]) - int(load.get(r, 0)))
		if short > 0:
			report["shortage"][r] = short
			starvation += float(short) * STARVATION_HULL_DAMAGE_PER_UNIT
	if starvation > 0.0 and outcome != "sunk":
		comps["hull"] = maxf(1.0, float(comps["hull"]) - starvation)
	report["starvation_damage"] = starvation

	# ۳) باقیمانده آذوقه: برگشت به انبار؛ در غرق شدن ۵۰٪ از بین می‌رود
	for r in ["food", "water"]:
		var leftover: int = max(0, int(load.get(r, 0)) - int(consumption[r]))
		var kept: int = leftover
		var lost: int = 0
		if outcome == "sunk":
			var split := Rewards.apply_sink_loss({r: leftover})
			kept = int(split["kept"][r])
			lost = int(split["lost"][r])
		var stored := harbor.add(r, kept)
		report["supplies_returned"][r] = stored
		lost += kept - stored
		report["supplies_lost"][r] = int(report["supplies_lost"][r]) + lost
	ship["load"] = {"food": 0, "water": 0}

	# ۴) غنیمت: فقط با پیروزی؛ در غرق شدن ۵۰٪ محموله سفر از بین می‌رود
	var loot: Dictionary = mission["loot"]
	report["loot_offered"] = loot.duplicate()
	var candidate := {}
	if outcome == "victory":
		var cargo_cap: int = int(def["cargo"])
		var goods_used := 0
		for r in GameData.RESOURCES:
			if r == "coin" or not loot.has(r):
				continue
			var want: int = int(loot[r])
			var room: int = max(0, cargo_cap - goods_used)
			var take: int = min(want, room)
			goods_used += take
			if take > 0:
				candidate[r] = take
			if want > take:
				report["loot_lost"][r] = int(report["loot_lost"].get(r, 0)) + (want - take)
		if loot.has("coin"):
			candidate["coin"] = int(round(float(loot["coin"]) * harbor.reward_mult()))
	elif outcome == "sunk":
		var sink_split := Rewards.apply_sink_loss(loot)
		for r in sink_split["kept"]:
			if int(sink_split["kept"][r]) > 0:
				candidate[r] = int(sink_split["kept"][r])
			if int(sink_split["lost"][r]) > 0:
				report["loot_lost"][r] = int(report["loot_lost"].get(r, 0)) + int(sink_split["lost"][r])
	for r in candidate:
		var stored_loot := harbor.add(str(r), int(candidate[r]))
		if stored_loot > 0:
			report["loot_stored"][r] = stored_loot
		var over: int = int(candidate[r]) - stored_loot
		if over > 0:
			report["loot_lost"][r] = int(report["loot_lost"].get(r, 0)) + over
			report["overflow"][r] = over

	# ۵) تجربه و تراکنش غنیمت
	var won: bool = outcome == "victory"
	var xp_gain: int = int(mission["xp"]) if won else 0
	var old_level: int = GameData.captain_level_for_xp(int(player.get("xp", 0)))
	if won:
		player["xp"] = int(player.get("xp", 0)) + xp_gain
		player["missions_completed"] = int(player.get("missions_completed", 0)) + 1
	var new_level: int = GameData.captain_level_for_xp(int(player.get("xp", 0)))
	player["captain_level"] = new_level
	player["level"] = new_level
	report["xp_gained"] = xp_gain
	report["captain_level"] = new_level
	report["level"] = new_level
	report["level_up"] = won and new_level > old_level
	report["captain_level_up"] = report["level_up"]
	report["coin_gained"] = int((report["loot_stored"] as Dictionary).get("coin", 0))
	# برآورد هزینه تعمیر کشتی در بندر پس از این سفر
	var missing_total := 0.0
	for c in GameData.COMPONENTS:
		missing_total += maxf(0.0, max_component_hp(cls, c) - float(comps.get(c, 0.0)))
	report["repair_cost"] = int(round(float(Rewards.repair_cost(missing_total)) * (1.0 - harbor.repair_discount())))
	var txn := {
		"id": Ids.new_id("transaction"), "mission_id": mission_key, "ship_id": ship_id,
		"player_id": str(player.get("id", "")), "harbor_id": harbor.id, "outcome": outcome,
		"loot_offered": loot.duplicate(), "loot_stored": report["loot_stored"].duplicate(),
		"loot_lost": report["loot_lost"].duplicate(), "created_at": Time.get_datetime_string_from_system(true),
	}
	reward_transactions.append(txn)
	report["transaction_id"] = str(txn["id"])
	var captured_list: Array = result.get("captured_ships", [])
	if captured_list is Array:
		for cid in captured_list:
			if not captured_ships.has(cid):
				captured_ships.append(cid)
	report["captured_ships"] = captured_list
	report["captured_ship_count"] = captured_list.size()
	if ship.has("components"):
		ship["components"] = comps
	current_mission_id = ""
	return report


## تعمیر کشتی در بندر با سکه. تا جایی که سکه اجازه دهد تعمیر می‌کند (اول بدنه، بعد سکان، بادبان، دکل، عرشه، انبار مهمات).
func repair_ship(ship_id: String) -> Dictionary:
	var ship: Dictionary = ships[ship_id]
	var cls: String = GameData.resolve_ship_class(str(ship["class"]))
	var comps: Dictionary = ship["components"]
	var missing := 0.0
	for c in GameData.COMPONENTS:
		missing += maxf(0.0, max_component_hp(cls, c) - float(comps.get(c, 0.0)))
	if missing <= 0.0:
		return {"ok": true, "cost": 0, "repaired": 0.0, "fully_repaired": true, "reason": ""}
	var coins: int = harbor.get_amount("coin")
	var budget_hp: float = float(coins) / Rewards.REPAIR_COST_PER_HP
	var repaired := 0.0
	for c in COMPONENT_REPAIR_ORDER:
		var mx := max_component_hp(cls, c)
		var miss := maxf(0.0, mx - float(comps.get(c, 0.0)))
		if miss <= 0.0 or budget_hp <= 0.0:
			continue
		var do_hp: float = minf(miss, budget_hp)
		comps[c] = float(comps.get(c, 0.0)) + do_hp
		budget_hp -= do_hp
		repaired += do_hp
	var cost: int = min(Rewards.repair_cost(repaired), coins)
	if cost > 0:
		harbor.spend({"coin": cost})
	ship["components"] = comps
	var fully := true
	for c in GameData.COMPONENTS:
		if float(comps.get(c, 0.0)) < max_component_hp(cls, c) - 0.001:
			fully = false
	return {"ok": true, "cost": cost, "repaired": repaired, "fully_repaired": fully, "reason": "" if fully else "سکه کافی برای تعمیر کامل نبود"}


func is_trader_looted(trader_key: String) -> bool:
	return looted_traders.has(trader_key)

func trader_looted_once(trader_key: String) -> bool:
	return is_trader_looted(trader_key)

func loot_trader(trader_key: String = "", trader_sim = null) -> Dictionary:
	var key := trader_key
	if key == "" and trader_sim != null:
		if trader_sim is ShipSim:
			key = str(trader_sim.def_key)
		elif trader_sim is Dictionary:
			key = str(trader_sim.get("def_key", trader_sim.get("key", "")))
	if key == "":
		key = "merchant_transport"
	if looted_traders.has(key):
		return {"ok": false, "reason": "قبلاً غارت شده", "already_looted": true, "cargo": {}, "looted": false}
	var cargo := {}
	if trader_sim != null and trader_sim is ShipSim and not (trader_sim as ShipSim).trader_cargo.is_empty():
		cargo = (trader_sim as ShipSim).trader_cargo.duplicate()
	else:
		cargo = GameData.trader_cargo(key)
	adjust_reputation(-10)
	for r in cargo:
		if int(cargo[r]) > 0:
			harbor.add(str(r), int(cargo[r]))
	looted_traders.append(key)
	return {"ok": true, "reason": "", "already_looted": false, "cargo": cargo.duplicate(), "looted": true, "stored": cargo.duplicate()}

func loot_trader_once(trader_key: String = "", trader_sim = null) -> Dictionary:
	return loot_trader(trader_key, trader_sim)

func plunder_trader(trader_key: String = "", trader_sim = null) -> Dictionary:
	return loot_trader(trader_key, trader_sim)

func capture_trader(trader_key: String = "", trader_sim = null) -> Dictionary:
	return loot_trader(trader_key, trader_sim)

## تجهیزات نصب‌شدهٔ کشتی.
func ship_equipment(ship_id: String) -> Dictionary:
	if not ships.has(ship_id):
		return {}
	var e: Dictionary = ships[ship_id].get("equipment", {})
	if not (e is Dictionary):
		e = {}
		ships[ship_id]["equipment"] = e
	return (ships[ship_id]["equipment"] as Dictionary).duplicate()

func installed_equipment(ship_id: String) -> Dictionary:
	return ship_equipment(ship_id)

func equipment_level(item_key: String) -> int:
	var key := _resolve_equipment_key(item_key)
	var owned: Dictionary = player.get("equipment", {})
	if not (owned is Dictionary):
		owned = {}
		player["equipment"] = owned
	return int(owned.get(key, 0))

func _resolve_equipment_key(item_key: String) -> String:
	var k := str(item_key)
	if GameData.EQUIPMENT.has(k):
		return k
	var d := GameData.equipment_def(k)
	if not d.is_empty():
		# پیدا کردن کلید اصلی
		for key in GameData.EQUIPMENT:
			if GameData.EQUIPMENT[key] == d:
				return str(key)
	return k

func buy_equipment(item_key: String, level: int = 1, ship_id: String = "") -> Dictionary:
	return purchase_equipment(item_key, level, ship_id)

func purchase_equipment(item_key: String, level: int = 1, ship_id: String = "") -> Dictionary:
	var key := _resolve_equipment_key(item_key)
	var def: Dictionary = GameData.equipment_def(key)
	if def.is_empty():
		return {"ok": false, "reason": "تجهیز نامعتبر"}
	var min_level := int(def.get("min_captain_level", 1))
	if captain_level() < min_level:
		return {"ok": false, "reason": "سطح ناخدا کافی نیست", "min_captain_level": min_level}
	level = clampi(level, 1, int(def.get("levels", 1)))
	var price := GameData.equipment_price(key, level)
	if not harbor.can_afford({"coin": price}):
		return {"ok": false, "reason": "سکه کافی نیست", "price": price}
	harbor.spend({"coin": price})
	var owned: Dictionary = player.get("equipment", {})
	if not (owned is Dictionary):
		owned = {}
	player["equipment"] = owned
	owned[key] = max(int(owned.get(key, 0)), level)
	if ship_id != "" and ships.has(ship_id):
		# نصب خودکار اگر جایگاه باشد
		var inst := install_equipment(ship_id, key)
		return {"ok": true, "reason": "", "price": price, "level": level, "installed": bool(inst.get("ok", false))}
	return {"ok": true, "reason": "", "price": price, "level": level, "installed": false}

func upgrade_equipment(item_key: String, ship_id: String = "") -> Dictionary:
	var key := _resolve_equipment_key(item_key)
	var cur := equipment_level(key)
	var def: Dictionary = GameData.equipment_def(key)
	var next_level := cur + 1
	if next_level > int(def.get("levels", 1)):
		return {"ok": false, "reason": "به حداکثر سطح رسیده است"}
	return purchase_equipment(key, next_level, ship_id)

func buy_item(item_key: String, level: int = 1, ship_id: String = "") -> Dictionary:
	return buy_equipment(item_key, level, ship_id)

func install_equipment(ship_id: String, item_key: String, slot: int = -1) -> Dictionary:
	if not ships.has(ship_id):
		return {"ok": false, "reason": "کشتی نامعتبر"}
	var key := _resolve_equipment_key(item_key)
	var def: Dictionary = GameData.equipment_def(key)
	if def.is_empty():
		return {"ok": false, "reason": "تجهیز نامعتبر"}
	if equipment_level(key) <= 0:
		return {"ok": false, "reason": "تجهیز خریداری نشده است"}
	var eq: Dictionary = ships[ship_id].get("equipment", {})
	if not (eq is Dictionary):
		eq = {}
		ships[ship_id]["equipment"] = eq
	# بررسی جایگاه
	var slots: int = ship_equipment_slots(ship_id) + int(GameData.building_effect("armory", harbor.building_level("armory")).get("equipment_slots_bonus", 0))
	if eq.size() >= slots and not eq.has(key):
		return {"ok": false, "reason": "جایگاه خالی نیست"}
	# بررسی وزن
	var weight: float = _equipment_weight_installed(ship_id) + float(def.get("weight", 0)) * float(equipment_level(key))
	var capacity: float = float(ship_cargo_capacity(ship_id))
	if capacity > 0 and weight > capacity:
		return {"ok": false, "reason": "وزن بار بیش از ظرفیت است"}
	eq[key] = equipment_level(key)
	ships[ship_id]["equipment"] = eq
	return {"ok": true, "reason": "", "slot": slot}

func uninstall_equipment(ship_id: String, item_key: String) -> Dictionary:
	if not ships.has(ship_id):
		return {"ok": false, "reason": "کشتی نامعتبر"}
	var key := _resolve_equipment_key(item_key)
	var eq: Dictionary = ships[ship_id].get("equipment", {})
	if eq is Dictionary and eq.has(key):
		eq.erase(key)
		ships[ship_id]["equipment"] = eq
		return {"ok": true, "reason": ""}
	return {"ok": false, "reason": "نصب نشده است"}

func _equipment_weight_installed(ship_id: String) -> float:
	var total := 0.0
	var eq: Dictionary = ship_equipment(ship_id)
	for k in eq:
		var def: Dictionary = GameData.equipment_def(str(k))
		total += float(def.get("weight", 0)) * float(eq[k])
	return total

func equipment_weight(ship_id: String) -> float:
	return _equipment_weight_installed(ship_id)

func can_start_voyage(ship_id: String) -> bool:
	if not ships.has(ship_id):
		return false
	var load: Dictionary = ships[ship_id].get("load", {})
	return int(load.get("food", 0)) > 0 and int(load.get("water", 0)) > 0

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(true),
		"ships_migrated": true,
		"migration_report": migration_report.duplicate(true),
		"player": player.duplicate(true),
		"harbor": harbor.to_dict(),
		"ships": ships.duplicate(true),
		"ship_order": ship_ids(),
		"active_ship_id": active_ship_id,
		"voyage": voyage.duplicate(true),
		"reward_transactions": reward_transactions.duplicate(true),
		"captured_ships": captured_ships.duplicate(true),
		"looted_traders": looted_traders.duplicate(true),
	}


func reputation() -> int:
	return int(player.get("reputation", 100))


func adjust_reputation(delta: int) -> void:
	player["reputation"] = int(player.get("reputation", 100)) + delta

func captain_xp() -> int:
	return int(player.get("xp", 0))

func captain_level() -> int:
	var lvl := int(player.get("captain_level", player.get("level", 0)))
	if lvl <= 0:
		lvl = GameData.captain_level_for_xp(captain_xp())
	return lvl

func level() -> int:
	return captain_level()

func xp_to_next_level() -> int:
	return GameData.captain_xp_to_next(captain_xp())

func captain_power_mult() -> float:
	return GameData.captain_power_mult(captain_level())

func captain_unlocks() -> Array:
	return GameData.captain_unlocks(captain_level())

func add_xp(amount: int) -> Dictionary:
	var old_level := captain_level()
	player["xp"] = int(player.get("xp", 0)) + amount
	var new_level := GameData.captain_level_for_xp(int(player.get("xp", 0)))
	player["captain_level"] = new_level
	player["level"] = new_level
	return {"xp": int(player.get("xp", 0)), "level": new_level, "level_up": new_level > old_level}

func add_captain_xp(amount: int) -> Dictionary:
	return add_xp(amount)


func attack_trader() -> void:
	adjust_reputation(-15)


## مهاجرت امن و قابل تکرار دیکشنری ذخیره (نسخهٔ ۱ → ۲):
## شناسه‌های قدیمی به شناسه‌های جدید ناوگان تبدیل می‌شوند و همهٔ پیشرفت‌ها می‌مانند.
## خروجی: {"dict": دیکشنری مهاجرت‌یافته، "report": گزارش، "changed": آیا چیزی عوض شد}.
## اجرای دوباره روی خروجی، همان نتیجه را می‌دهد و changed برابر false است.
static func migrate_save_dict(d: Dictionary) -> Dictionary:
	var out: Dictionary = d.duplicate(true)
	var report: Array = []
	if out.get("voyage") is Dictionary:
		out["voyage"] = (out.get("voyage") as Dictionary).duplicate(true)
	if out.get("migration_report") is Array:
		for r in out.get("migration_report", []):
			report.append(str(r))
	var changed := false
	var old_version := int(out.get("version", 1))
	if old_version < SAVE_VERSION:
		changed = true
	if not bool(out.get("ships_migrated", false)):
		changed = true
	var ships_in: Dictionary = out.get("ships", {}) if out.get("ships") is Dictionary else {}
	for sid in ships_in:
		if not (ships_in[sid] is Dictionary):
			continue
		var s: Dictionary = ships_in[sid]
		var old_cls := str(s.get("class", ""))
		var new_cls := GameData.resolve_ship_class(old_cls)
		if GameData.is_legacy_ship_class(old_cls):
			report.append("legacy:%s:%s->%s" % [str(sid), old_cls, new_cls])
		elif not GameData.is_player_ship_class(old_cls):
			report.append("unknown:%s:%s->%s" % [str(sid), old_cls, new_cls])
		if new_cls != old_cls:
			s["class"] = new_cls
			changed = true
		if str(s.get("name_fa", "")) == "" or GameData.is_legacy_ship_class(old_cls) or not GameData.is_player_ship_class(old_cls):
			s["name_fa"] = str(GameData.SHIPS[new_cls]["name_fa"])
		# همهٔ اجزا حفظ می‌شوند؛ فقط اگر از سقف ردهٔ جدید بیشتر بودند به سقف محدود می‌شوند.
		var def: Dictionary = GameData.SHIPS[new_cls]
		var comps_in: Dictionary = s.get("components", {}) if s.get("components") is Dictionary else {}
		var comps_out := {}
		for c in GameData.COMPONENTS:
			var mx: float = float(def["hull_hp"]) if c == "hull" else float((def["components"] as Dictionary).get(c, 1.0))
			var v: float = float(comps_in.get(c, mx))
			comps_out[c] = clampf(v, 0.0, mx)
		s["components"] = comps_out
		s["upgrade"] = float(s.get("upgrade", 1.0))
		var load_in: Dictionary = s.get("load", {}) if s.get("load") is Dictionary else {}
		s["load"] = {"food": max(0, int(load_in.get("food", 0))), "water": max(0, int(load_in.get("water", 0)))}
		var crew_in: Dictionary = s.get("crew", {}) if s.get("crew") is Dictionary else {}
		if crew_in.is_empty():
			crew_in = GameData.default_crew_counts(new_cls)
		s["crew"] = crew_in.duplicate()
		var losses_in: Dictionary = s.get("crew_losses", {}) if s.get("crew_losses") is Dictionary else {}
		s["crew_losses"] = losses_in.duplicate()
		s["crew_experience"] = float(s.get("crew_experience", 0.0))
		s["crew_health"] = float(s.get("crew_health", 1.0))
		var eq_in: Dictionary = s.get("equipment", {}) if s.get("equipment") is Dictionary else {}
		s["equipment"] = eq_in.duplicate()
		s["id"] = str(s.get("id", sid))
		ships_in[sid] = s
	out["ships"] = ships_in
	# ترتیب کشتی‌ها بر اساس ترتیب قدرت ناوگان
	var order: Array = []
	for cls in GameData.SHIP_ORDER:
		for sid in ships_in:
			if str((ships_in[sid] as Dictionary).get("class", "")) == cls and not order.has(str(sid)):
				order.append(str(sid))
	for sid in ships_in:
		if not order.has(str(sid)):
			order.append(str(sid))
	if out.get("ship_order") != order:
		out["ship_order"] = order
		changed = true
	out["version"] = SAVE_VERSION
	if not bool(out.get("ships_migrated", false)):
		out["ships_migrated"] = true
	out["migration_report"] = report
	return {"dict": out, "report": report, "changed": changed}


static func from_dict(d: Dictionary) -> GameState:
	var gs := GameState.new()
	gs.harbor = Harbor.from_dict(d.get("harbor", {}))
	var p: Dictionary = d.get("player", {})
	var _xp_val := int(p.get("xp", 0))
	var _lvl_val := GameData.captain_level_for_xp(_xp_val)
	gs.player = {
		"id": str(p.get("id", Ids.new_id("player"))),
		"name_fa": str(p.get("name_fa", "ناخدا")),
		"harbor_id": str(p.get("harbor_id", gs.harbor.id)),
		"xp": _xp_val,
		"missions_completed": int(p.get("missions_completed", 0)),
		"reputation": int(p.get("reputation", 100)),
		"captain_level": int(p.get("captain_level", p.get("level", _lvl_val))),
		"level": int(p.get("level", p.get("captain_level", _lvl_val))),
	}
	var ships_in: Dictionary = d.get("ships", {})
	for sid in ships_in:
		var s: Dictionary = ships_in[sid]
		var cls := GameData.resolve_ship_class(str(s.get("class", "")))
		var def: Dictionary = GameData.SHIPS[cls]
		var comps_in: Dictionary = s.get("components", {}) if s.get("components") is Dictionary else {}
		var comps := {}
		for c in GameData.COMPONENTS:
			var mx: float = float(def["hull_hp"]) if c == "hull" else float((def["components"] as Dictionary).get(c, 1.0))
			comps[c] = clampf(float(comps_in.get(c, mx)), 0.0, mx)
		var load_in: Dictionary = s.get("load", {}) if s.get("load") is Dictionary else {}
		var crew_in: Dictionary = s.get("crew", {}) if s.get("crew") is Dictionary else {}
		if crew_in.is_empty():
			crew_in = GameData.default_crew_counts(cls)
		var losses_in: Dictionary = s.get("crew_losses", {}) if s.get("crew_losses") is Dictionary else {}
		var crew_exp := float(s.get("crew_experience", 0.0))
		var crew_hp := float(s.get("crew_health", 1.0))
		gs.ships[str(sid)] = {
			"id": str(s.get("id", sid)),
			"class": cls,
			"name_fa": str(s.get("name_fa", "")) if str(s.get("name_fa", "")) != "" else str(def["name_fa"]),
			"components": comps,
			"upgrade": float(s.get("upgrade", 1.0)),
			"load": {"food": max(0, int(load_in.get("food", 0))), "water": max(0, int(load_in.get("water", 0)))},
			"crew": crew_in.duplicate(),
			"crew_losses": losses_in.duplicate(),
			"crew_experience": crew_exp,
			"crew_health": crew_hp,
			"equipment": (s.get("equipment", {}) as Dictionary).duplicate() if s.get("equipment") is Dictionary else {},
		}
	gs.active_ship_id = str(d.get("active_ship_id", ""))
	var v = d.get("voyage", {})
	if v is Dictionary:
		gs.voyage = (v as Dictionary).duplicate(true)
	if not gs.ships.has(gs.active_ship_id) and gs.ships.size() > 0:
		gs.active_ship_id = gs.ship_ids()[0]
	# سفر نیمه‌کاره ذخیره نمی‌شود؛ بازگشت به بندر با آخرین وضعیت ذخیره‌شده.
	gs.current_mission_id = ""
	gs.reward_transactions = (d.get("reward_transactions", []) as Array).duplicate(true)
	var cs = d.get("captured_ships", [])
	if cs is Array:
		gs.captured_ships = (cs as Array).duplicate(true)
	if d.get("migration_report") is Array:
		for r in d.get("migration_report", []):
			gs.migration_report.append(str(r))
	var rep := int(p.get("reputation", 100))
	gs.player["reputation"] = rep
	var lt = d.get("looted_traders", [])
	if lt is Array:
		for t in lt:
			if not gs.looted_traders.has(str(t)):
				gs.looted_traders.append(str(t))
	return gs
