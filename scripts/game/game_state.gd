class_name GameState
extends RefCounted
## وضعیت پایدار بازی (قابل ذخیره): بازیکن، بندر، کشتی‌ها، تراکنش‌های غنیمت.
## شناسه‌ها از ابتدا جدا هستند تا اتصال آینده به سرور EGHLIM ساده باشد:
## Player ID، Harbor ID، Ship ID، Crew ID، Mission ID، Reward Transaction ID.

const SAVE_VERSION := 1
const INITIAL_STOCK := {"coin": 600, "wood": 300, "crystal": 15, "sulfur": 40, "cloth": 80, "food": 600, "water": 600}
const STARVATION_HULL_DAMAGE_PER_UNIT := 5.0
const SINK_RECOVERY_HULL_RATIO := 0.15
const COMPONENT_REPAIR_ORDER := ["hull", "rudder", "sail", "mast", "deck", "magazine"]

var player: Dictionary = {}
var harbor: Harbor = null
var ships: Dictionary = {}
var reward_transactions: Array = []
var current_mission_id := ""
var active_ship_id := ""


static func new_game() -> GameState:
	var gs := GameState.new()
	gs.harbor = Harbor.new("", "بندر سیراف", 1)
	for r in INITIAL_STOCK:
		gs.harbor.stock[r] = int(INITIAL_STOCK[r])
	gs.player = {"id": Ids.new_id("player"), "name_fa": "ناخدا", "harbor_id": gs.harbor.id, "xp": 0, "missions_completed": 0}
	for cls in GameData.SHIP_ORDER:
		var def: Dictionary = GameData.SHIPS[cls]
		var comps := {"hull": float(def["hull_hp"])}
		var comp_def: Dictionary = def["components"]
		for c in comp_def:
			comps[c] = float(comp_def[c])
		var sid := Ids.new_id("ship")
		gs.ships[sid] = {"id": sid, "class": cls, "name_fa": str(def["name_fa"]), "components": comps, "upgrade": 1.0, "load": {"food": 0, "water": 0}}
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


func ship_crew(ship_id: String) -> int:
	var def: Dictionary = GameData.SHIPS.get(str(ships[ship_id]["class"]), {})
	return int(def.get("crew", 0))


func max_component_hp(ship_class: String, component: String) -> float:
	var def: Dictionary = GameData.SHIPS.get(ship_class, {})
	if component == "hull":
		return float(def.get("hull_hp", 1.0))
	var comp_def: Dictionary = def.get("components", {})
	return float(comp_def.get(component, 1.0))


## آذوقه لازم برای بارگیری در بندر (بر اساس زمان برنامه‌ریزی‌شده مأموریت).
func planned_supplies(ship_id: String, mission_key: String) -> Dictionary:
	var mission: Dictionary = GameData.MISSIONS[mission_key]
	var storm: bool = str(mission["weather"]) == "storm"
	return Consumption.calc(ship_crew(ship_id), float(mission["planned_minutes"]), storm, false)


## بارگیری غذا و آب از انبار بندر به کشتی.
func load_supplies(ship_id: String, mission_key: String) -> Dictionary:
	if not ships.has(ship_id) or not GameData.MISSIONS.has(mission_key):
		return {"ok": false, "reason": "کشتی یا مأموریت نامعتبر است", "need": {}}
	var need := planned_supplies(ship_id, mission_key)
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
	var cls: String = str(ship["class"])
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
			candidate["coin"] = int(loot["coin"])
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
	if won:
		player["xp"] = int(player.get("xp", 0)) + int(mission["xp"])
		player["missions_completed"] = int(player.get("missions_completed", 0)) + 1
	var txn := {
		"id": Ids.new_id("transaction"), "mission_id": mission_key, "ship_id": ship_id,
		"player_id": str(player.get("id", "")), "harbor_id": harbor.id, "outcome": outcome,
		"loot_offered": loot.duplicate(), "loot_stored": report["loot_stored"].duplicate(),
		"loot_lost": report["loot_lost"].duplicate(), "created_at": Time.get_datetime_string_from_system(true),
	}
	reward_transactions.append(txn)
	report["transaction_id"] = str(txn["id"])
	current_mission_id = ""
	return report


## تعمیر کشتی در بندر با سکه. تا جایی که سکه اجازه دهد تعمیر می‌کند (اول بدنه، بعد سکان، بادبان، دکل، عرشه، انبار مهمات).
func repair_ship(ship_id: String) -> Dictionary:
	var ship: Dictionary = ships[ship_id]
	var cls: String = str(ship["class"])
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


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(true),
		"player": player.duplicate(true),
		"harbor": harbor.to_dict(),
		"ships": ships.duplicate(true),
		"ship_order": ship_ids(),
		"active_ship_id": active_ship_id,
		"reward_transactions": reward_transactions.duplicate(true),
	}


static func from_dict(d: Dictionary) -> GameState:
	var gs := GameState.new()
	gs.harbor = Harbor.from_dict(d.get("harbor", {}))
	var p: Dictionary = d.get("player", {})
	gs.player = {
		"id": str(p.get("id", Ids.new_id("player"))),
		"name_fa": str(p.get("name_fa", "ناخدا")),
		"harbor_id": str(p.get("harbor_id", gs.harbor.id)),
		"xp": int(p.get("xp", 0)),
		"missions_completed": int(p.get("missions_completed", 0)),
	}
	var ships_in: Dictionary = d.get("ships", {})
	for sid in ships_in:
		var s: Dictionary = ships_in[sid]
		gs.ships[str(sid)] = {
			"id": str(s.get("id", sid)),
			"class": str(s.get("class", "light")),
			"name_fa": str(s.get("name_fa", "")),
			"components": (s.get("components", {}) as Dictionary).duplicate(true),
			"upgrade": float(s.get("upgrade", 1.0)),
			"load": {"food": 0, "water": 0},
		}
	gs.active_ship_id = str(d.get("active_ship_id", ""))
	if not gs.ships.has(gs.active_ship_id) and gs.ships.size() > 0:
		gs.active_ship_id = gs.ship_ids()[0]
	# سفر نیمه‌کاره ذخیره نمی‌شود؛ بازگشت به بندر با آخرین وضعیت ذخیره‌شده.
	gs.current_mission_id = ""
	gs.reward_transactions = (d.get("reward_transactions", []) as Array).duplicate(true)
	return gs
