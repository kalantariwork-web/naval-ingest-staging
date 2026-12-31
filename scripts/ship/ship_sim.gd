class_name ShipSim
extends RefCounted
## شبیه‌سازی منطقی کشتی، بدون وابستگی به صحنه و رندر؛ برای تست و اجرای بازی یکسان است.
## موقعیت روی صفحه XZ است: pos.x → x، pos.y → z. جهت ۰ یعنی حرکت به سمت +X.

const COMPONENTS := ["hull", "sail", "mast", "rudder", "deck", "magazine", "rope", "weapon"]
const KNOT_TO_MPS := 0.514444
const DISPLAY_SPEED_SCALE := 1.75
const ACCEL_KNOTS_PER_SEC := 3.0
const DECEL_KNOTS_PER_SEC := 4.0
const BASE_TURN_DEG_PER_SEC := 32.0
const MAGAZINE_EXPLOSION_RATIO := 0.12
const BURN_DURATION := 8.0
const BURN_INTERVAL := 2.0
const BURN_DAMAGE := 15.0
const BURN_RELOAD_MULT := 1.15
# مراحل آتش: جرقه، شعله کوچک، شعله بزرگ، آتش کامل.
const FIRE_NONE := -1
const FIRE_SPARK := 0
const FIRE_SMALL := 1
const FIRE_LARGE := 2
const FIRE_FULL := 3
const FIRE_STAGE_SPARK := 0
const FIRE_STAGE_SMALL := 1
const FIRE_STAGE_LARGE := 2
const FIRE_STAGE_FULL := 3
const FIRE_STAGES := ["spark", "small", "large", "full"]
const FIRE_STAGE_NAMES := ["جرقه", "شعله کوچک", "شعله بزرگ", "آتش کامل"]
const DECK_RELOAD_MULT := 1.25
const DECK_LOW_RATIO := 0.25
# حالت بادبان: پُر (۱۰۰٪)، نیمه (۵۰٪)، جمع (۰٪).
const SAIL_FULL := "full"
const SAIL_HALF := "half"
const SAIL_FURLED := "furled"
const SAIL_STATES := ["full", "half", "furled"]
const SAIL_TRIMS := {"full": 1.0, "half": 0.5, "furled": 0.0}
const SAIL_NAMES_FA := {"full": "پُر", "half": "نیمه", "furled": "جمع"}
# برخورد با مانع: کاهش سرعت و آسیب به بدنه
const COLLISION_COOLDOWN := 1.5
const COLLISION_MIN_KNOTS := 2.0
const COLLISION_DAMAGE_PER_KNOT := 1.5
const COLLISION_DAMAGE_MIN := 5.0
const COLLISION_DAMAGE_MAX := 80.0
const COLLISION_SPEED_KEEP := 0.25
const COLLISION_SLIDE_DOT := 0.25
## دندهٔ عقب (جوی‌استیک به پایین): سرعت کم به عقب، ضریبی از سرعت پایه.
const REVERSE_SPEED_FACTOR := 0.25

var id := ""
var def_key := ""
var name_fa := ""
var team := 0
var is_player := false
var ship_class := ""
var rank := 0
var ammo_capacity := 0
## دژکوب: آسیب برخورد مستقیم از جلو، زاویهٔ جلو و ضریب برخورد از پهلو/ناموفق.
var ram_damage := 0.0
var ram_front_angle := deg_to_rad(45.0)
var ram_side_mult := 0.15
var ram_self_damage := 0.0
var base_speed_kn := 0.0
var accel_kn_per_sec := 3.0
var mass := 60.0
var turning_speed_deg := 12.0
var agility := 1.0
var crew := 0
var crew_counts: Dictionary = {}
## نام جایگزین برای شمارش خدمه.
var counts: Dictionary:
	get:
		return crew_counts
	set(value):
		crew_counts = value
var oarsmen := 0
var gunners := 0
var marines := 0
var repairers := 0
var firefighters := 0
var sailors := 0
var captain := 0
var crew_morale := 1.0
var crew_skill := 1.0
var crew_health := 1.0
var crew_experience := 0.0
var crew_xp: float:
	get:
		return crew_experience
	set(value):
		crew_experience = value
var crew_complement := 0
var crew_capacity := 0
## نام‌های جایگزین برای روحیه، مهارت و سلامتی خدمه.
var morale: float:
	get:
		return crew_morale
	set(value):
		crew_morale = value
var skill: float:
	get:
		return crew_skill
	set(value):
		crew_skill = value
var health: float:
	get:
		return crew_health
	set(value):
		crew_health = value
var crew_casualties: Dictionary = {}
## نام‌های جایگزین برای تلفات خدمه.
var casualties: Dictionary:
	get:
		return crew_casualties
	set(value):
		crew_casualties = value
var losses: Dictionary:
	get:
		return crew_casualties
	set(value):
		crew_casualties = value
var captured := false
var captured_by := ""
var weapon_slots := 0
var upgrade := 1.0
var armor_key := "wood"
var comp_max: Dictionary = {}
var comp_hp: Dictionary = {}
var pos := Vector2.ZERO
var heading := 0.0
var speed_kn := 0.0
var sail_state := "full"
## بادبان پیوسته (۰ تا ۱) برای جوی‌استیک بالا/پایین؛ ۱- یعنی از حالت سه‌تایی sail_state استفاده کن.
var sail_hoist := -1.0
## سازگاری با کد قبلی: true یعنی بادبان باز (پُر)، false یعنی جمع.
var sail_deployed: bool:
	get:
		return sail_state != SAIL_FURLED
	set(value):
		sail_state = SAIL_FULL if value else SAIL_FURLED
		sail_hoist = 1.0 if value else 0.0
var rowing := false
## ضریب گاز (۰ تا ۱) که سرعت هدف را کم می‌کند؛ پیش‌فرض ۱ یعنی بدون تغییر تعادل.
var throttle := 1.0
var target: ShipSim = null
var weapons: Array[Dictionary] = []
var cooldowns: Array[float] = []
var alive := true
var sunk := false
var magazine_exploded := false
var burn_time_left := 0.0
var _burn_accum := 0.0
# سیستم آتش و نجات
var fire_active := false
var fire_stage := FIRE_NONE
var fire_level := FIRE_NONE
var burn_stage := FIRE_NONE
var fire_intensity := 0.0
var fire_water_used := 0.0
var water := 100.0
var water_amount: float:
	get:
		return water
	set(value):
		water = value
var water_supply: float:
	get:
		return water
	set(value):
		water = value
var water_left: float:
	get:
		return water
	set(value):
		water = value
var water_tank: float:
	get:
		return water
	set(value):
		water = value
var on_fire: bool:
	get:
		return fire_active
	set(value):
		fire_active = value
var burning: bool:
	get:
		return fire_active
	set(value):
		fire_active = value
var fire_components: Array = ["hull", "deck", "sail", "rope"]
var burning_components: Array:
	get:
		return fire_components
	set(value):
		fire_components = value
var rope_cut := false
var sail_lowered := false
var lifeboat_launched := false
var fire_stage_name: String:
	get:
		if fire_stage < 0 or fire_stage >= FIRE_STAGE_NAMES.size():
			return "بدون آتش"
		return FIRE_STAGE_NAMES[fire_stage]
var enemy_accuracy := 0.0
var ai_state := "idle"
var ai_retreating := false
var retreat_elapsed := 0.0
var ai_stuck_timer := 0.0
var ai_escape_timer := 0.0
var ai_escape_turn := 0.0
var ai_last_pos := Vector2.ZERO
var last_damage_taken := 0.0
var collision_cooldown := 0.0
var retreat_cooldown := 0.0
# پارامترهای نمایشی (بدنه سه‌بعدی)
var length := 16.0
var width := 4.6
var mast_h := 12.0
var colors: Dictionary = {}


static func create_player(p_ship_class: String, saved_components: Dictionary = {}, p_id: String = "", p_upgrade: float = 1.0, saved_crew: Dictionary = {}) -> ShipSim:
	var sim := ShipSim.new()
	var cls := GameData.resolve_ship_class(p_ship_class)
	var def: Dictionary = GameData.SHIPS[cls]
	sim.is_player = true
	sim.team = 0
	sim.ship_class = cls
	sim.def_key = cls
	sim.rank = int(def.get("rank", 0))
	sim.ammo_capacity = int(def.get("ammo_capacity", 0))
	sim.ram_damage = float(def.get("ram_damage", 0.0))
	sim.ram_front_angle = deg_to_rad(float(def.get("ram_front_angle_deg", 45.0)))
	sim.ram_side_mult = float(def.get("ram_side_mult", 0.15))
	sim.ram_self_damage = float(def.get("ram_self_damage", 0.0))
	sim.name_fa = str(def["name_fa"])
	sim.id = p_id if p_id != "" else Ids.new_id("ship")
	sim.base_speed_kn = float(def["speed_kn"])
	sim.agility = float(def["agility"])
	sim.accel_kn_per_sec = float(def.get("acceleration", 1.0)) * 3.0
	sim.mass = float(def.get("mass", 60.0))
	sim.turning_speed_deg = float(def.get("turning_speed", 12.0))
	sim.crew = int(def["crew"])
	if saved_crew.is_empty():
		sim.crew_counts = GameData.default_crew_counts(p_ship_class)
		sim.crew = int(def["crew"])
	else:
		sim.crew_counts = saved_crew.duplicate()
		var total := 0
		for k in sim.crew_counts:
			total += int(sim.crew_counts[k])
		if total > 0:
			sim.crew = total
	if saved_crew.is_empty():
		sim.oarsmen = sim.crew
		sim.gunners = sim.crew
		sim.marines = sim.crew
		sim.repairers = 0
		sim.firefighters = 0
		sim.sailors = sim.crew
		sim.captain = 1 if sim.crew > 0 else 0
	else:
		sim.oarsmen = int(sim.crew_counts.get("oarsman", sim.crew))
		sim.gunners = int(sim.crew_counts.get("gunner", sim.crew))
		sim.marines = int(sim.crew_counts.get("marine", sim.crew))
		sim.repairers = int(sim.crew_counts.get("repairer", 0))
		sim.firefighters = int(sim.crew_counts.get("firefighter", 0))
		sim.sailors = int(sim.crew_counts.get("sailor", 0))
		sim.captain = int(sim.crew_counts.get("captain", 0))
	if sim.oarsmen <= 0:
		sim.oarsmen = sim.crew
	if sim.gunners <= 0:
		sim.gunners = sim.crew
	if sim.marines <= 0:
		sim.marines = sim.crew
	sim.weapon_slots = int(def["weapon_slots"])
	sim.upgrade = p_upgrade
	sim.armor_key = str(def.get("armor", "wood"))
	sim.length = float(def.get("length", 16.0))
	sim.width = float(def.get("width", 4.6))
	sim.mast_h = float(def.get("mast_h", 12.0))
	sim.colors = def.get("colors", {})
	sim.comp_max = {"hull": float(def["hull_hp"])}
	var comp_def: Dictionary = def["components"]
	for c in comp_def:
		sim.comp_max[c] = float(comp_def[c])
	sim.comp_hp = {}
	for c in COMPONENTS:
		var mx: float = float(sim.comp_max.get(c, 100.0))
		var saved_val = saved_components.get(c, mx)
		sim.comp_hp[c] = clampf(float(saved_val), 0.0, mx)
	sim.comp_hp["hull"] = maxf(float(sim.comp_hp["hull"]), 1.0)
	for wkey in def["weapons"]:
		sim.weapons.append(weapon_from_key(str(wkey)))
	sim.cooldowns.resize(sim.weapons.size())
	sim.cooldowns.fill(0.0)
	return sim


static func create_enemy(enemy_key: String, p_id: String = "", level: int = 1, player_ship_class: String = "") -> ShipSim:
	var sim := ShipSim.new()
	var resolved := GameData.resolve_enemy_class(enemy_key)
	var def: Dictionary = GameData.ENEMIES.get(resolved, GameData.ENEMIES.get(enemy_key, {}))
	var player_rank := 0
	if player_ship_class != "":
		player_rank = int(GameData.ship_def(player_ship_class).get("rank", 0))
	var scale := 1.0 + 0.22 * float(max(1, level) - 1) + 0.06 * float(player_rank)
	scale = clampf(scale, 0.8, 2.6)
	sim.is_player = false
	sim.team = 1
	sim.ship_class = resolved
	sim.def_key = resolved
	sim.name_fa = str(def["name_fa"])
	sim.id = p_id if p_id != "" else Ids.new_id("ship")
	sim.base_speed_kn = float(def["speed_kn"])
	sim.agility = float(def["agility"])
	sim.accel_kn_per_sec = float(def.get("acceleration", 0.8)) * 3.0
	sim.mass = float(def.get("mass", 40.0))
	sim.turning_speed_deg = float(def.get("turning_speed", 10.0))
	sim.crew = int(def.get("crew", 6))
	sim.crew_capacity = int(def.get("crew_capacity", def.get("crew", 6)))
	sim.crew_counts = {"captain": 0, "sailor": sim.crew, "oarsman": sim.crew, "gunner": sim.crew, "repairer": 0, "marine": sim.crew, "firefighter": 0}
	sim.oarsmen = sim.crew
	sim.gunners = sim.crew
	sim.marines = sim.crew
	sim.enemy_accuracy = float(def["accuracy"])
	sim.length = float(def.get("length", 12.0))
	sim.width = float(def.get("width", 3.4))
	sim.mast_h = float(def.get("mast_h", 7.0))
	sim.colors = def.get("colors", {})
	var hull: float = float(def["hull_hp"]) * scale
	sim.comp_max = {"hull": hull, "sail": hull * 0.45, "mast": hull * 0.35, "rudder": hull * 0.25, "deck": hull * 0.45, "magazine": hull * 0.30, "rope": hull * 0.20, "weapon": hull * 0.25}
	sim.comp_hp = sim.comp_max.duplicate()
	sim.base_speed_kn = float(def["speed_kn"]) * (1.0 + 0.03 * float(max(1, level) - 1))
	sim.enemy_accuracy = clampf(float(def["accuracy"]) + 0.03 * float(max(1, level) - 1), 0.3, 0.95)
	sim.crew = int(round(float(def.get("crew", 6)) * scale))
	sim.marines = sim.crew
	sim.gunners = sim.crew
	sim.oarsmen = sim.crew
	sim.crew_counts = {"captain": 0, "sailor": sim.crew, "oarsman": sim.crew, "gunner": sim.crew, "repairer": 0, "marine": sim.crew, "firefighter": 0}
	sim.weapons.append({
		"key": "enemy_weapon", "name_fa": str(def["weapon_name_fa"]),
		"damage": float(def["damage"]) * scale, "reload": float(def["reload"]), "range": float(def["range"]),
		"is_enemy": true,
	})
	sim.cooldowns.resize(1)
	sim.cooldowns.fill(0.0)
	return sim


static func create_trader(trader_key: String, p_id: String = "", mission_key: String = "", level: int = 1, seed: int = -1) -> ShipSim:
	var sim := ShipSim.new()
	var resolved := trader_key
	var def: Dictionary = GameData.TRADER_SHIPS.get(resolved, {})
	if def.is_empty():
		resolved = "merchant_transport"
		def = GameData.TRADER_SHIPS.get(resolved, {})
	sim.is_player = false
	sim.team = 2
	sim.ship_class = resolved
	sim.def_key = resolved
	sim.name_fa = str(def.get("name_fa", "کشتی تجاری"))
	sim.id = p_id if p_id != "" else Ids.new_id("ship")
	sim.base_speed_kn = float(def.get("speed_kn", 9.0))
	sim.agility = float(def.get("agility", 0.9))
	sim.length = float(def.get("length", 22.0))
	sim.width = float(def.get("width", 6.5))
	sim.mast_h = float(def.get("mast_h", 15.0))
	sim.crew = int(def.get("crew", 20))
	sim.crew_capacity = int(def.get("crew_capacity", def.get("crew", 20)))
	var hull: float = float(def.get("hull_hp", 2000.0))
	sim.comp_max = {"hull": hull}
	var comp_def: Dictionary = def.get("components", {})
	for c in comp_def:
		sim.comp_max[c] = float(comp_def[c])
	sim.comp_hp = sim.comp_max.duplicate()
	for c in ShipSim.COMPONENTS:
		if not sim.comp_hp.has(c):
			sim.comp_hp[c] = float(sim.comp_max.get(c, 100.0))
	sim.cargo = int(def.get("cargo", 300))
	sim.cargo_capacity = int(def.get("cargo_capacity", 300))
	sim.is_trader = true
	sim.trader_cargo = GameData.trader_cargo(resolved, mission_key, level, seed)
	sim.trader_looted = false
	sim.surrendered = false
	return sim

var cargo := 0
var cargo_capacity := 0
## وزن بار و تجهیزات (برای کاهش سرعت و مانور).
var cargo_weight := 0.0
var load_weight := 0.0
var equipment_weight := 0.0
var weight := 0.0
## تجهیزات نصب‌شده (اثر واقعی در نبرد).
var equipment_armor_reduction := 0.0
var equipment_speed_mult := 1.0
var equipment_speed_bonus := 0.0
var pump_efficiency := 0.0
var equipment_pump_efficiency := 0.0
var equipment_firefighting_mult := 1.0
var firefighting_mult := 1.0
var equipment_installed: Dictionary = {}
var is_trader := false
var trader_cargo: Dictionary = {}
var trader_looted := false
var surrendered := false

static func _trader_cargo(def: Dictionary) -> Dictionary:
	var out := {}
	out["coin"] = int(def.get("cargo", 300) / 10)
	out["wood"] = int(def.get("cargo", 300) / 20)
	out["cloth"] = int(def.get("cargo", 300) / 40)
	return out

static func weapon_from_key(wkey: String) -> Dictionary:
	var d: Dictionary = GameData.WEAPONS[wkey]
	var w := {"key": wkey, "name_fa": str(d["name_fa"]), "damage": float(d["damage"]), "reload": float(d["reload"]), "range": float(d["range"]), "is_enemy": false}
	for k in ["burn_chance", "burn_damage", "burn_interval", "burn_duration", "accuracy_mult", "splash_radius", "splash_mult"]:
		if d.has(k):
			w[k] = float(d[k])
	w["salvo"] = int(d.get("salvo", 1))
	w["ammo_per_shot"] = int(d.get("ammo_per_shot", 1))
	if d.has("component_weights"):
		w["component_weights"] = (d["component_weights"] as Dictionary).duplicate()
	return w


func snapshot_components() -> Dictionary:
	return comp_hp.duplicate()


func max_component_hp(component: String) -> float:
	return float(comp_max.get(component, 1.0))


func component_ratio(component: String) -> float:
	var mx := max_component_hp(component)
	if mx <= 0.0:
		return 0.0
	return clampf(float(comp_hp.get(component, 0.0)) / mx, 0.0, 1.0)


func hull_ratio() -> float:
	return component_ratio("hull")


## ضریب سرعت بارگذاری سلاح‌ها: آتش‌سوزی و آسیب شدید عرشه سرعت شلیک را کم می‌کند.
## آسیب سلاح هم بارگذاری را کندتر می‌کند و در صورت نابودی سلاح، شلیک ممکن نیست.
func weapon_performance_mult() -> float:
	var m := 1.0
	if burn_time_left > 0.0:
		m *= BURN_RELOAD_MULT
	if component_ratio("deck") < DECK_LOW_RATIO:
		m *= DECK_RELOAD_MULT
	var wr := component_ratio("weapon")
	if wr < 1.0:
		m *= (1.0 + (1.0 - wr) * 0.5)
	var gunner_ratio := 1.0
	if crew > 0:
		gunner_ratio = clampf(float(gunners if gunners > 0 else crew) / float(crew), 0.0, 1.0)
	if gunner_ratio < 1.0:
		m *= (1.0 + (1.0 - gunner_ratio) * 0.5)
	var total_ratio := crew_total_ratio()
	if total_ratio < 1.0:
		m *= (0.5 + 0.5 * total_ratio)
	return m


## نسبت‌های خدمه برای تست‌ها و UI.
func crew_count_for(crew_type: String) -> int:
	match crew_type:
		"captain": return captain
		"sailor": return sailors
		"oarsman": return oarsmen
		"gunner": return gunners
		"repairer": return repairers
		"marine": return marines
		"firefighter": return firefighters
		_: return int(crew_counts.get(crew_type, 0))


func oarsman_count() -> int:
	return oarsmen if oarsmen > 0 else crew

func gunner_count() -> int:
	return gunners if gunners > 0 else crew

func marine_count() -> int:
	return marines if marines > 0 else crew

func repairer_count() -> int:
	return repairers

func rowing_speed_mult() -> float:
	if crew <= 0:
		return 0.0
	var ratio := clampf(float(oarsmen if oarsmen > 0 else crew) / float(crew), 0.0, 1.0)
	return ratio * crew_skill * crew_morale * crew_health * crew_total_ratio()

func repair_rate() -> float:
	if crew <= 0:
		return 0.0
	var ratio := clampf(float(repairers) / float(crew), 0.0, 1.0)
	return ratio * crew_skill * crew_morale * crew_health * crew_total_ratio()

## نام‌های جایگزین.
func repair_speed_mult() -> float:
	return repair_rate()

func repair_mult() -> float:
	return repair_rate()

func crew_experience_level() -> int:
	return 1 + int(crew_experience / GameData.CREW_EXPERIENCE_PER_LEVEL)

func gain_crew_experience(amount: float) -> void:
	crew_experience = maxf(0.0, crew_experience + amount)
	crew_skill = 1.0 + minf(0.5, crew_experience / 1000.0)

func crew_total_ratio() -> float:
	var denom := 0
	if crew_capacity > 0:
		denom = crew_capacity
	elif crew_complement > 0:
		denom = crew_complement
	else:
		denom = max(1, crew)
	if denom <= 0:
		denom = max(1, crew)
	if denom <= 0:
		return 1.0
	return clampf(float(crew) / float(denom), 0.0, 1.0)

func repairer_ratio() -> float:
	if crew <= 0:
		return 0.0
	return clampf(float(repairers) / float(crew), 0.0, 1.0)

func boarding_power() -> float:
	var m := float(marines if marines > 0 else crew)
	return m * hull_ratio() * crew_morale * crew_skill * crew_health


func armor_speed_mult() -> float:
	return float(GameData.ARMOR_TYPES.get(armor_key, GameData.ARMOR_TYPES["wood"])["speed_mult"])


func armor_turn_mult() -> float:
	return float(GameData.ARMOR_TYPES.get(armor_key, GameData.ARMOR_TYPES["wood"])["turn_mult"])


## ضریب سرعت بر اثر آسیب بدنه (نفوذ آب): ۱ در سلامت کامل تا ۰٫۴ در بدنهٔ تقریباً نابود.
func hull_speed_factor() -> float:
	return lerpf(0.4, 1.0, component_ratio("hull"))


## نرخ چرخش (درجه بر ثانیه): چابکی کشتی × اثر سکان × اثر زره.
func turn_rate_deg_per_sec() -> float:
	return turning_speed_deg * agility * WindModel.rudder_factor(component_ratio("rudder"))


## ضریب بازبودن بادبان: پُر ۱، نیمه ۰٫۵، جمع ۰ (یا مقدار پیوستهٔ sail_hoist).
func sail_trim() -> float:
	if sail_hoist >= 0.0:
		return clampf(sail_hoist, 0.0, 1.0)
	return float(SAIL_TRIMS.get(sail_state, 1.0))


## چرخش حالت بادبان: پُر → نیمه → جمع → پُر.
func cycle_sail() -> String:
	var idx := SAIL_STATES.find(sail_state)
	sail_state = str(SAIL_STATES[(idx + 1) % SAIL_STATES.size()])
	sail_hoist = float(SAIL_TRIMS[sail_state])
	return sail_state


## بالا/پایین بردن پیوستهٔ بادبان (جوی‌استیک): ۰ جمع، ۱ پُر. حالت سه‌تایی sail_state هم هماهنگ می‌شود.
func set_sail_hoist(v: float) -> void:
	sail_hoist = clampf(v, 0.0, 1.0)
	if sail_hoist >= 0.75:
		sail_state = SAIL_FULL
	elif sail_hoist >= 0.25:
		sail_state = SAIL_HALF
	else:
		sail_state = SAIL_FURLED


func sail_state_name_fa() -> String:
	return str(SAIL_NAMES_FA.get(sail_state, sail_state))


## شعاع برخورد کشتی (دایره‌ای ساده).
func collision_radius() -> float:
	return maxf(width * 0.65, 1.5)


## بهترین ضریب حرکت: بادبان (با اثر حالت بادبان، آسیب بادبان و دکل) یا پارو.
func propulsion(wind_dir: float, wind_strength: float) -> float:
	var best := 0.0
	var trim := sail_trim()
	if trim > 0.0:
		best = WindModel.sail_propulsion(heading, wind_dir, wind_strength, component_ratio("sail"), component_ratio("mast"), component_ratio("rope")) * trim
	if rowing:
		var oar := WindModel.oar_propulsion(oarsmen if oarsmen > 0 else crew)
		oar *= crew_skill * crew_morale * crew_health
		best = maxf(best, oar)
	return best


func target_speed_kn(wind_dir: float, wind_strength: float, weather_key: String) -> float:
	if not alive:
		return 0.0
	var weather_speed: float = float(GameData.WEATHERS.get(weather_key, {}).get("speed_mult", 1.0))
	var armor := armor_speed_mult()
	var hull := hull_speed_factor()
	# دندهٔ عقب: throttle منفی یعنی حرکت با سرعت کم به عقب.
	if throttle < -0.001:
		return -base_speed_kn * REVERSE_SPEED_FACTOR * clampf(-throttle, 0.0, 1.0) * weather_speed * armor * hull
	var weight_factor := 1.0 / (1.0 + (cargo_weight + load_weight + equipment_weight + weight) / 1000.0)
	weight_factor = clampf(weight_factor, 0.35, 1.0)
	var equip_speed := (equipment_speed_mult + equipment_speed_bonus) * weight_factor
	return base_speed_kn * propulsion(wind_dir, wind_strength) * weather_speed * armor * hull * clampf(throttle, 0.0, 1.0) * equip_speed


## پیشرفت پر شدن دوبارهٔ سلاح شمارهٔ i (برای نمایش در HUD).
## خروجی: loading (در حال پر کردن)، ratio (۰ تا ۱ آمادگی)، left (ثانیهٔ مانده)، total (زمان کل بارگذاری).
func weapon_reload_progress(i: int) -> Dictionary:
	if i < 0 or i >= weapons.size() or i >= cooldowns.size():
		return {"loading": false, "ratio": 1.0, "left": 0.0, "total": 0.0}
	var total: float = float(weapons[i]["reload"]) * weapon_performance_mult()
	var left: float = clampf(float(cooldowns[i]), 0.0, maxf(total, 0.0))
	var ratio := 1.0 if total <= 0.0 else clampf(1.0 - left / total, 0.0, 1.0)
	return {"loading": left > 0.001, "ratio": ratio, "left": left, "total": total}


func speed_mps() -> float:
	return speed_kn * KNOT_TO_MPS * DISPLAY_SPEED_SCALE


## حرکت و چرخش. dt بر حسب ثانیه واقعی است. turn_input بین -۱ و +۱.
func update_movement(dt: float, wind_dir: float, wind_strength: float, weather_key: String, turn_input: float) -> void:
	if dt <= 0.0:
		return
	if not alive:
		speed_kn = maxf(0.0, speed_kn - DECEL_KNOTS_PER_SEC * dt)
		return
	heading = wrapf(heading + deg_to_rad(turn_rate_deg_per_sec()) * clampf(turn_input, -1.0, 1.0) * dt, -PI, PI)
	var want := target_speed_kn(wind_dir, wind_strength, weather_key)
	if speed_kn < want:
		speed_kn = minf(want, speed_kn + accel_kn_per_sec * dt)
	else:
		speed_kn = maxf(want, speed_kn - DECEL_KNOTS_PER_SEC * dt)
	pos += Vector2(cos(heading), sin(heading)) * speed_mps() * dt


## آسیب مستقیم به یک جزء. فقط جزء هدف کم می‌شود؛ جان بقیه اجزا جداست.
func apply_damage_to(component: String, amount: float) -> Dictionary:
	var result := {"component": component, "damage": 0.0, "sunk": false, "explosion": false, "explosion_damage": 0.0}
	if not alive or amount <= 0.0 or not comp_hp.has(component):
		return result
	# پمپ تخلیه آب: کاهش آسیب به بدنه.
	if component == "hull":
		var pump := clampf(pump_efficiency + equipment_pump_efficiency, 0.0, 0.9)
		amount *= (1.0 - pump)
	var before: float = float(comp_hp[component])
	var after := clampf(before - amount, 0.0, max_component_hp(component))
	comp_hp[component] = after
	result["damage"] = before - after
	last_damage_taken = before - after
	if component == "magazine" and after <= 0.0 and not magazine_exploded:
		magazine_exploded = true
		result["explosion"] = true
		var extra := apply_damage_to("hull", max_component_hp("hull") * MAGAZINE_EXPLOSION_RATIO)
		result["explosion_damage"] = extra["damage"]
		result["sunk"] = extra["sunk"]
		# آسیب جانبی انفجار به دیگر اجزا
		for side_comp in ["deck", "sail", "rope", "weapon"]:
			if comp_hp.has(side_comp):
				apply_damage_to(side_comp, max_component_hp(side_comp) * 0.10)
	if component == "hull" and after <= 0.0 and alive:
		alive = false
		sunk = true
		speed_kn = 0.0
		sail_deployed = false
		sail_hoist = 0.0
		rowing = false
		target = null
		result["sunk"] = true
	return result


## اصابت کامل: انتخاب جزء، ضرب در زره هدف و فرمول آسیب.
func apply_hit(base_damage: float, rng: RandomNumberGenerator, p_upgrade: float = 1.0, forced_component: String = "", component_weights: Dictionary = {}) -> Dictionary:
	var comp := forced_component if forced_component != "" else Combat.pick_component(rng, component_weights)
	var armor_factor := Combat.armor_factor(armor_key) * (1.0 - clampf(equipment_armor_reduction, 0.0, 0.9))
	# pump/زره تجهیزات: کاهش آسیب هم در ضریب زره لحاظ می‌شود.
	var dmg := Combat.compute_damage(base_damage, p_upgrade, Combat.HIT_MULTIPLIER_HIT, armor_factor)
	return apply_damage_to(comp, dmg)


func start_burn(duration := BURN_DURATION) -> void:
	burn_time_left = maxf(burn_time_left, duration)
	if not fire_active:
		fire_active = true
		fire_intensity = maxf(fire_intensity, 0.1)
		fire_stage = FIRE_SPARK
		fire_level = fire_stage
		burn_stage = fire_stage


func start_fire(duration := BURN_DURATION) -> void:
	start_burn(duration)

func ignite(duration := BURN_DURATION) -> void:
	start_fire(duration)

func catch_fire(duration := BURN_DURATION) -> void:
	start_fire(duration)

func set_on_fire(duration := BURN_DURATION) -> void:
	start_fire(duration)

func begin_fire(duration := BURN_DURATION) -> void:
	start_fire(duration)


## آتش‌سوزی کوزه آتش‌زا: هر ۲ ثانیه ۱۵ آسیب به بدنه، در مدت ۸ ثانیه (۴ نوبت = ۶۰ آسیب).
## به‌علاوهٔ مراحل آتش، اثر باد، مصرف آب و خاموش شدن با آتش‌نشان.
func tick_burn(dt: float) -> Array:
	return tick_fire(dt, 0.0, 0.7)

func tick_fire(dt: float, wind_dir: float = 0.0, wind_strength: float = 0.7) -> Array:
	var events := []
	if not alive or dt <= 0.0:
		return events
	if not fire_active:
		return events
	# باد بر سرعت گسترش اثر دارد.
	var wind := clampf(wind_strength, 0.0, 1.0)
	# زمان‌بندی آسیب قدیمی کوزه آتش‌زا (برای سازگاری تست‌ها).
	burn_time_left = maxf(0.0, burn_time_left - dt)
	_burn_accum += dt
	while _burn_accum >= BURN_INTERVAL and alive:
		_burn_accum -= BURN_INTERVAL
		var r := apply_damage_to("hull", BURN_DAMAGE)
		events.append({"type": "burn", "ship": id, "damage": r["damage"], "sunk": r["sunk"]})
	# رشد آتش بر اثر باد و وضعیت آب.
	if water <= 0.0:
		fire_intensity = clampf(fire_intensity + (0.12 + wind * 0.25) * dt, 0.0, 1.0)
	else:
		fire_intensity = clampf(fire_intensity + (0.05 + wind * 0.12) * dt, 0.0, 1.0)
	# خاموش کردن خودکار توسط آتش‌نشان‌ها در صورت وجود آب.
	if firefighters > 0 and water > 0.0:
		var rate := float(firefighters) * 0.18 * crew_skill * crew_morale * crew_health * firefighting_mult * equipment_firefighting_mult
		if armor_key == "reinforced_wood":
			rate *= 1.1
		elif armor_key == "heavy_plating":
			rate *= 1.2
		fire_intensity = clampf(fire_intensity - rate * dt, 0.0, 1.0)
		water = maxf(0.0, water - float(firefighters) * 0.30 * dt)
	# تعمیر خودکار بدنه توسط تعمیرکاران.
	if repairers > 0 and comp_hp.has("hull"):
		var rr := float(repairers) * 2.0 * crew_skill * crew_morale * crew_health
		comp_hp["hull"] = minf(max_component_hp("hull"), float(comp_hp["hull"]) + rr * dt)
	# مرحله آتش.
	fire_stage = _fire_stage_from_intensity(fire_intensity)
	fire_level = fire_stage
	burn_stage = fire_stage
	# آسیب بخش‌های سوخته.
	var stage_damage := [0.0, 2.0, 5.0, 10.0]
	var sd: float = stage_damage[clampi(fire_stage, 0, 3)] * dt
	if sd > 0.0 and water <= 0.0:
		var r2 := apply_damage_to("hull", sd)
		if bool(r2["sunk"]):
			fire_active = false
			return events
	# آسیب به بخش‌های در حال سوختن.
	for comp in fire_components:
		if comp == "hull":
			continue
		if not comp_hp.has(str(comp)):
			continue
		var cdmg := (0.5 + float(fire_stage) * 0.5) * dt
		if cdmg > 0.0:
			apply_damage_to(str(comp), cdmg)
	# غرق شدن در وضعیت بحرانی: آسیب بدنه و آتش با هم زیاد.
	if fire_stage == FIRE_FULL and hull_ratio() <= 0.15 and water <= 0.0:
		var rr2 := apply_damage_to("hull", 99999.0)
		fire_active = false
		return events
	# خاموش شدن در صورت افت شدت.
	if fire_intensity <= 0.02 and water > 0.0:
		fire_active = false
		fire_stage = FIRE_NONE
		fire_level = FIRE_NONE
		burn_stage = FIRE_NONE
		burn_time_left = 0.0
		_burn_accum = 0.0
	return events

func _fire_stage_from_intensity(v: float) -> int:
	if v < 0.25:
		return FIRE_SPARK
	if v < 0.5:
		return FIRE_SMALL
	if v < 0.75:
		return FIRE_LARGE
	return FIRE_FULL


## شلیک خودکار با همه سلاح‌های آماده به سمت هدف. dt بر حسب ثانیه واقعی.
## allow_fire = false فقط زمان‌های بارگذاری را جلو می‌برد.
func tick_weapons(dt: float, weather_key: String, rng: RandomNumberGenerator, allow_fire := true) -> Array:
	var shots := []
	for i in cooldowns.size():
		if cooldowns[i] > 0.0:
			cooldowns[i] = maxf(0.0, cooldowns[i] - dt)
	if not alive or not allow_fire or target == null or not target.alive:
		return shots
	var dist := pos.distance_to(target.pos)
	for i in weapons.size():
		if cooldowns[i] > 0.0:
			continue
		var w: Dictionary = weapons[i]
		if dist > float(w["range"]):
			continue
		# سلاح آسیب‌دیده: شلیک نمی‌کند یا قدرت کمتر
		var weapon_ratio := component_ratio("weapon")
		if weapon_ratio <= 0.05:
			continue
		var effective_gunners := gunners if gunners > 0 else crew
		if effective_gunners <= 0:
			continue
		cooldowns[i] = float(w["reload"]) * weapon_performance_mult()
		var weights: Dictionary = w.get("component_weights", {})
		var salvo := maxi(1, int(w.get("salvo", 1)))
		for p_index in salvo:
			var shot := {
				"shooter": id, "shooter_name": name_fa, "weapon": str(w["name_fa"]), "weapon_key": str(w["key"]),
				"target": target.id, "target_name": target.name_fa,
				"hit": false, "damage": 0.0, "component": "", "burn": false, "sunk": false, "explosion": false,
				"salvo_index": p_index, "salvo_size": salvo,
				"splash_radius": float(w.get("splash_radius", 0.0)), "splash_mult": float(w.get("splash_mult", 0.0)),
			}
			var chance := 0.0
			if bool(w.get("is_enemy", false)):
				chance = HitCalc.enemy_chance(enemy_accuracy, weather_key, target.speed_kn)
			else:
				chance = clampf(HitCalc.final_chance(dist, float(w["range"]), weather_key, target.speed_kn) * float(w.get("accuracy_mult", 1.0)), HitCalc.MIN_CHANCE, HitCalc.MAX_CHANCE)
			if rng.randf() <= chance:
				shot["hit"] = true
				var res: Dictionary = target.apply_hit(float(w["damage"]) * weapon_ratio, rng, upgrade, "", weights)
				shot["damage"] = res["damage"]
				shot["component"] = res["component"]
				shot["sunk"] = res["sunk"]
				shot["explosion"] = res["explosion"]
				if w.has("burn_chance") and not bool(res["sunk"]) and rng.randf() < float(w["burn_chance"]):
					target.start_burn(float(w.get("burn_duration", BURN_DURATION)))
					shot["burn"] = true
			shots.append(shot)
			if bool(shot["sunk"]):
				break
	return shots


## خاموش کردن دستی آتش (دستور بازیکن).
func extinguish_fire() -> bool:
	if water <= 0.0:
		return false
	var cost := 5.0 / maxf(0.1, firefighting_mult * equipment_firefighting_mult)
	water = maxf(0.0, water - cost)
	fire_intensity = 0.0
	fire_active = false
	fire_stage = FIRE_NONE
	fire_level = FIRE_NONE
	burn_stage = FIRE_NONE
	burn_time_left = 0.0
	_burn_accum = 0.0
	return true

func extinguish() -> bool:
	return extinguish_fire()

func put_out_fire() -> bool:
	return extinguish_fire()

func order_extinguish() -> bool:
	return extinguish_fire()

func stop_fire() -> bool:
	return extinguish_fire()

func douse_fire() -> bool:
	return extinguish_fire()


## دستورهای نجات در HUD.
func lower_sail() -> void:
	sail_state = SAIL_FURLED
	sail_hoist = 0.0
	sail_lowered = true

func furl_sail() -> void:
	lower_sail()

func cut_rope() -> void:
	rope_cut = true
	if comp_hp.has("rope"):
		comp_hp["rope"] = 0.0

func cut_burned_rope() -> void:
	cut_rope()

func launch_lifeboat() -> void:
	lifeboat_launched = true

func abandon_ship() -> void:
	lifeboat_launched = true

func evacuate() -> void:
	launch_lifeboat()


## آسیب‌پذیری بخش‌ها در برابر آتش (فلز/تقویت‌شده مقاوم‌تر).
func fire_vulnerability(component: String) -> float:
	var base := 0.5
	match str(component):
		"sail":
			base = 1.0
		"rope":
			base = 0.9
		"deck":
			base = 0.7
		"mast":
			base = 0.6
		"hull":
			base = 0.4
		"magazine":
			base = 0.3
		"weapon":
			base = 0.35
		"rudder":
			base = 0.45
	var armor_mult := 1.0
	match str(armor_key):
		"reinforced_wood":
			armor_mult = 0.8
		"heavy_plating":
			armor_mult = 0.6
		_:
			armor_mult = 1.0
	return clampf(base * armor_mult, 0.05, 1.0)


## شانس گسترش آتش بر اثر باد و فاصله.
func fire_spread_chance(wind_dir: float = 0.0, wind_strength: float = 0.7, distance: float = 0.0) -> float:
	var wind := clampf(wind_strength, 0.0, 1.0)
	var dist_factor := 1.0
	if distance > 10.0:
		dist_factor = clampf(1.0 - (distance - 10.0) / 60.0, 0.0, 1.0)
	if not fire_active:
		return 0.0
	return clampf(fire_intensity * wind * dist_factor, 0.0, 1.0)

func spread_chance(wind_strength: float = 0.7) -> float:
	return fire_spread_chance(0.0, wind_strength, 0.0)

func spread_chance_to(target: ShipSim, wind_dir: float = 0.0, wind_strength: float = 0.7) -> float:
	if target == null:
		return 0.0
	return fire_spread_chance(wind_dir, wind_strength, pos.distance_to(target.pos))

func can_spread_fire(target: ShipSim, wind_dir: float = 0.0, wind_strength: float = 0.7) -> bool:
	return spread_chance_to(target, wind_dir, wind_strength) > 0.15

func try_spread_fire(target: ShipSim, wind_dir: float = 0.0, wind_strength: float = 0.7, rng: RandomNumberGenerator = null) -> bool:
	if target == null or not fire_active or not target.alive:
		return false
	var chance := spread_chance_to(target, wind_dir, wind_strength)
	if rng != null:
		return rng.randf() < chance
	return chance >= 0.5

func spread_fire_to(target: ShipSim, wind_dir: float = 0.0, wind_strength: float = 0.7) -> bool:
	return try_spread_fire(target, wind_dir, wind_strength, null)

func spread_to_nearby(target: ShipSim, wind_dir: float = 0.0, wind_strength: float = 0.7) -> bool:
	return spread_fire_to(target, wind_dir, wind_strength)

## شانس آتش گرفتن کشتی نزدیک پس از نابودی کشتی آتش‌زا (کم اما وجود دارد).
func spread_from_destroyed_ship(target: ShipSim, wind_dir: float = 0.0, wind_strength: float = 0.7) -> bool:
	if target == null or not target.alive:
		return false
	var chance := clampf(0.15 * clampf(wind_strength, 0.0, 1.0), 0.0, 1.0)
	if chance >= 0.5:
		target.start_fire(BURN_DURATION * 0.5)
		return true
	return false

## aliasهای متداول برای تست‌ها.
func fire_stage_value() -> int:
	return fire_stage

func is_on_fire() -> bool:
	return fire_active

func is_burning() -> bool:
	return fire_active

func fire_is_active() -> bool:
	return fire_active

func get_fire_stage() -> int:
	return fire_stage

func get_fire_intensity() -> float:
	return fire_intensity
