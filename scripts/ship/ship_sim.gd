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
var enemy_accuracy := 0.0
var ai_state := "idle"
var ai_retreating := false
var last_damage_taken := 0.0
var collision_cooldown := 0.0
var retreat_elapsed := 0.0
var retreat_cooldown := 0.0
# پارامترهای نمایشی (بدنه سه‌بعدی)
var length := 16.0
var width := 4.6
var mast_h := 12.0
var colors: Dictionary = {}


static func create_player(p_ship_class: String, saved_components: Dictionary = {}, p_id: String = "", p_upgrade: float = 1.0) -> ShipSim:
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


static func create_enemy(enemy_key: String, p_id: String = "") -> ShipSim:
	var sim := ShipSim.new()
	var def: Dictionary = GameData.ENEMIES[enemy_key]
	sim.is_player = false
	sim.team = 1
	sim.ship_class = enemy_key
	sim.def_key = enemy_key
	sim.name_fa = str(def["name_fa"])
	sim.id = p_id if p_id != "" else Ids.new_id("ship")
	sim.base_speed_kn = float(def["speed_kn"])
	sim.agility = float(def["agility"])
	sim.accel_kn_per_sec = float(def.get("acceleration", 0.8)) * 3.0
	sim.mass = float(def.get("mass", 40.0))
	sim.turning_speed_deg = float(def.get("turning_speed", 10.0))
	sim.crew = int(def.get("crew", 6))
	sim.enemy_accuracy = float(def["accuracy"])
	sim.length = float(def.get("length", 12.0))
	sim.width = float(def.get("width", 3.4))
	sim.mast_h = float(def.get("mast_h", 7.0))
	sim.colors = def.get("colors", {})
	var hull: float = float(def["hull_hp"])
	sim.comp_max = {"hull": hull, "sail": hull * 0.45, "mast": hull * 0.35, "rudder": hull * 0.25, "deck": hull * 0.45, "magazine": hull * 0.30, "rope": hull * 0.20, "weapon": hull * 0.25}
	sim.comp_hp = sim.comp_max.duplicate()
	sim.weapons.append({
		"key": "enemy_weapon", "name_fa": str(def["weapon_name_fa"]),
		"damage": float(def["damage"]), "reload": float(def["reload"]), "range": float(def["range"]),
		"is_enemy": true,
	})
	sim.cooldowns.resize(1)
	sim.cooldowns.fill(0.0)
	return sim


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
	return m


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
		best = maxf(best, WindModel.oar_propulsion(crew))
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
	return base_speed_kn * propulsion(wind_dir, wind_strength) * weather_speed * armor * hull * clampf(throttle, 0.0, 1.0)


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
	var dmg := Combat.compute_damage(base_damage, p_upgrade, Combat.HIT_MULTIPLIER_HIT, Combat.armor_factor(armor_key))
	return apply_damage_to(comp, dmg)


func start_burn(duration := BURN_DURATION) -> void:
	burn_time_left = maxf(burn_time_left, duration)


## آتش‌سوزی کوزه آتش‌زا: هر ۲ ثانیه ۱۵ آسیب به بدنه، در مدت ۸ ثانیه (۴ نوبت = ۶۰ آسیب).
func tick_burn(dt: float) -> Array:
	var events := []
	if not alive or burn_time_left <= 0.0:
		return events
	burn_time_left -= dt
	_burn_accum += dt
	while _burn_accum >= BURN_INTERVAL and alive:
		_burn_accum -= BURN_INTERVAL
		var r := apply_damage_to("hull", BURN_DAMAGE)
		events.append({"type": "burn", "ship": id, "damage": r["damage"], "sunk": r["sunk"]})
	if burn_time_left <= 0.0:
		burn_time_left = 0.0
		_burn_accum = 0.0
	return events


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
