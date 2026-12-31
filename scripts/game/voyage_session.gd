class_name VoyageSession
extends RefCounted
## یک سفر کامل: حرکت از بندر، نبرد با دشمنان در منطقه نبرد، بازگشت به بندر.
## ثانیه واقعی: حرکت، بارگذاری سلاح‌ها و آتش‌سوزی.
## ثانیه بازی (واقعی × TIME_SCALE): ساعت سفر، تغییر باد و آب‌وهوا و محاسبه مصرف.

## هنگام پایان سفر (پیروزی، غرق شدن یا بازگشت) با نتیجه سفر صدا زده می‌شود.
signal voyage_finished(result: Dictionary)
## هنگام هر شلیک (اصابت یا خطا) با اطلاعات کامل شلیک؛ صحنه دریایی با آن تیر/گلوله را نمایش می‌دهد.
signal shot_fired(info: Dictionary)
## حمله هوایی با بالن: شروع شد (برای نمایش سه‌بعدی).
signal balloon_attack_started(info: Dictionary)
signal ram_collision(info: Dictionary)
signal fire_ship_contact(info: Dictionary)

const TIME_SCALE := 6.0
const ENGAGE_RADIUS := 300.0
const ENEMY_DETECT_RADIUS := 420.0
const FLEE_RADIUS := 650.0
const FLEE_ENEMY_DISTANCE := 500.0
const ARRIVE_RADIUS := 45.0
const ENEMY_SPAWN_OFFSETS := [Vector2(0.0, 35.0), Vector2(-35.0, -45.0), Vector2(40.0, -60.0)]
const BOARDING_RANGE := 30.0
const BOARDING_DISTANCE := 12.0
const BOARDING_DEFENDER_ADVANTAGE := 1.25
const MAX_LOG_LINES := 3
# عقب‌نشینی دشمن موقت است؛ پس از این مدت دوباره می‌جنگد تا مأموریت قفل نشود.
const RETREAT_MAX_SECONDS := 10.0
const RETREAT_COOLDOWN_SECONDS := 25.0
const PORT_NAME_FA := "بندر"
## فاصله‌ای که در آن نشانهٔ مقصد مأموریت «رسیدی» می‌نویسد (متر).
const NAV_REACHED_RADIUS := 60.0
## بیشینهٔ چرخش کمکی نزدیک لبهٔ نقشه (بقیهٔ فرمان در اختیار بازیکن می‌ماند).
const MAP_EDGE_STEER_MAX := 0.75

var mission_key := ""
var mission: Dictionary = {}
var player: ShipSim = null
var enemies: Array[ShipSim] = []
var traders: Array[ShipSim] = []
var state: GameState = null
var mission_level: int = 1
var player_class: String = "merchant"
var waves: Array = []
var wave_index: int = 0
var current_wave: int = 0
var current_wave_index: int = 0
var wave_count: int = 1
var total_waves: int = 1
var waves_total: int = 1
var wave_break_left: float = 0.0
var between_waves: bool = false
var wave_transition_left: float = 0.0
var objective_type: String = "sink_all"
var environment: String = "clear"
var objective_met: bool = false
var objective_failed: bool = false
var objective_reached: bool = false
var between_wave_repair_available: bool = false
var obstacles: Array = []
var weather: WeatherModel = null
var rng: RandomNumberGenerator = null
var route_origin := Vector2.ZERO
var turnaround := Vector2.ZERO
var phase := "outbound"
var elapsed_game_seconds := 0.0
var storm_experienced := false
var rowing_game_seconds := 0.0
var combat_won := false
var finished := false
var paused := false
var outcome := ""
var result: Dictionary = {}
var player_turn_input := 0.0
var log_lines: Array[String] = []
var shots_fired_total := 0
var player_shots := 0
var player_hits := 0
var enemy_shots := 0
var enemy_hits := 0
var collisions_total := 0
var supplies_loaded := {"food": 0, "water": 0}
var boardings: Array = []
var player_boarded := false
var trader_loot: Array = []
# حمله هوایی با بالن
var balloon_level := GameData.BALLOON_DEFAULT_LEVEL
var balloon_ammo := 0
var balloon_reload_left := 0.0
var balloon_attacks: Array = []
var _balloon_real_elapsed := 0.0
var _balloon_seq := 0


## seed_value >= 0 برای تست‌های تکرارپذیر.
func start(p_mission_key: String, p_state: GameState, ship_id: String, seed_value: int = -1) -> void:
	state = p_state
	mission_key = p_mission_key
	mission = GameData.MISSIONS[mission_key]
	mission_level = int(mission.get("level", 1))
	rng = RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var ship: Dictionary = state.ships[ship_id]
	player_class = str(ship.get("class", "merchant"))
	player = ShipSim.create_player(str(ship["class"]), ship["components"], ship_id, float(ship.get("upgrade", 1.0)), ship.get("crew", {}))
	player.crew_experience = float(ship.get("crew_experience", 0.0))
	player.crew_health = float(ship.get("crew_health", 1.0))
	player.team = 0
	player.pos = route_origin
	player.heading = 0.0
	# تجهیزات نصب‌شده روی کشتی: اثر واقعی در نبرد و وزن.
	var eq: Dictionary = ship.get("equipment", {})
	if eq is Dictionary:
		for item in eq:
			var level: int = int(eq[item])
			var def: Dictionary = GameData.equipment_def(str(item))
			player.equipment_weight += float(def.get("weight", 0)) * float(level)
			var effect := str(def.get("effect", ""))
			var per := float(def.get("effect_per_level", 0.0))
			match effect:
				"armor":
					player.equipment_armor_reduction += per * float(level)
				"speed":
					player.equipment_speed_bonus += per * float(level)
				"pump":
					player.pump_efficiency += per * float(level)
					player.equipment_pump_efficiency += per * float(level)
				"fire":
					player.firefighting_mult *= (1.0 + per * float(level))
					player.equipment_firefighting_mult *= (1.0 + per * float(level))
		player.equipment_installed = (eq as Dictionary).duplicate()
	# وزن آذوقه بارگیری‌شده
	player.cargo_weight = float(int(supplies_loaded.get("food", 0)) + int(supplies_loaded.get("water", 0))) * 2.0
	supplies_loaded = {
		"food": int((ship.get("load", {}) as Dictionary).get("food", 0)),
		"water": int((ship.get("load", {}) as Dictionary).get("water", 0)),
	}
	environment = GameData.mission_environment(mission_key)
	turnaround = Vector2(float(mission["distance"]), 0.0)
	obstacles = WorldLayout.obstacles(turnaround)
	if environment == "strait":
		var wall_step := 35.0
		var wall_len := float(mission.get("distance", 400.0))
		var i := 0
		while float(i) * wall_step <= wall_len:
			var z := float(i) * wall_step
			obstacles.append({"pos": Vector2(-70.0, z), "radius": 18.0, "kind": "strait_wall", "name_fa": "صخره تنگه", "height": 8.0})
			obstacles.append({"pos": Vector2(70.0, z), "radius": 18.0, "kind": "strait_wall", "name_fa": "صخره تنگه", "height": 8.0})
			i += 1
	weather = WeatherModel.new(str(mission["weather"]), deg_to_rad(float(mission["wind_dir_deg"])), rng)
	waves = GameData.mission_waves(mission_key)
	if waves.is_empty():
		waves = [mission.get("enemies", []).duplicate()]
	wave_count = waves.size()
	total_waves = wave_count
	waves_total = wave_count
	wave_index = 0
	current_wave = 0
	current_wave_index = 0
	objective_type = GameData.mission_objective_type(mission_key)
	_enemies_spawn_wave(0)
	traders.clear()
	for tkey in mission.get("traders", []):
		var t := ShipSim.create_trader(str(tkey), "", mission_key, mission_level, rng.randi())
		t.pos = Vector2(0.0, 80.0 + 40.0 * float(traders.size()))
		t.heading = 0.0
		traders.append(t)
	phase = "outbound"
	finished = false
	paused = false
	outcome = ""
	result = {}
	elapsed_game_seconds = 0.0
	rowing_game_seconds = 0.0
	combat_won = false
	log_lines.clear()
	shots_fired_total = 0
	player_shots = 0
	player_hits = 0
	enemy_shots = 0
	enemy_hits = 0
	collisions_total = 0
	storm_experienced = weather.weather_key == "storm"
	wave_break_left = 0.0
	between_waves = false
	wave_transition_left = 0.0
	trader_loot.clear()
	balloon_level = GameData.BALLOON_DEFAULT_LEVEL
	balloon_ammo = int(GameData.balloon_def(balloon_level).get("ammo", 2))
	balloon_reload_left = 0.0
	balloon_attacks.clear()
	_balloon_real_elapsed = 0.0
	_balloon_seq = 0
	_add_log("سفر آغاز شد: %s" % str(mission["name_fa"]))


func _enemies_spawn_wave(idx: int) -> void:
	wave_index = idx
	current_wave = idx
	current_wave_index = idx
	enemies.clear()
	var wave_enemies: Array = []
	if idx >= 0 and idx < waves.size():
		wave_enemies = waves[idx]
	elif mission.has("enemies"):
		wave_enemies = mission["enemies"]
	var i := 0
	for ekey in wave_enemies:
		var e := ShipSim.create_enemy(str(ekey), "", mission_level, player_class)
		e.pos = turnaround + ENEMY_SPAWN_OFFSETS[i % ENEMY_SPAWN_OFFSETS.size()]
		e.heading = PI
		enemies.append(e)
		i += 1

func spawn_wave(idx: int) -> void:
	_enemies_spawn_wave(idx)

func advance_wave() -> void:
	if current_wave + 1 < wave_count:
		_enemies_spawn_wave(current_wave + 1)

func next_wave() -> void:
	advance_wave()

func repair_cost(component: String = "hull", amount: float = 10.0) -> Dictionary:
	var rate := 2.0
	match component:
		"sail", "mast", "rudder":
			rate = 3.0
		"weapon", "deck":
			rate = 4.0
		"magazine":
			rate = 5.0
	return {"coin": int(ceil(amount * rate)), "component": component, "amount": amount}

func repair_between_waves(component: String = "hull", amount: float = 10.0) -> Dictionary:
	if not between_waves:
		return {"ok": false, "reason": "بین موج‌ها نیست"}
	if player == null:
		return {"ok": false, "reason": "کشتی نامعتبر"}
	var cost := repair_cost(component, amount)
	var money_cost := {"coin": int(cost.get("coin", 0))}
	if state != null and state.harbor != null:
		if not state.harbor.can_afford(money_cost):
			return {"ok": false, "reason": "سکه کافی نیست", "cost": cost}
		state.harbor.spend(money_cost)
	var mx := player.max_component_hp(component)
	var before: float = float(player.comp_hp.get(component, 0.0))
	player.comp_hp[component] = clampf(float(before) + amount, 0.0, mx)
	return {"ok": true, "reason": "", "component": component, "before": before, "after": player.comp_hp[component], "cost": cost}

func repair_ship(component: String = "hull", amount: float = 10.0) -> Dictionary:
	return repair_between_waves(component, amount)

func reload_weapons() -> Dictionary:
	if player == null:
		return {"ok": false, "reason": "کشتی نامعتبر"}
	for w in player.weapons:
		w["ammo"] = int(w.get("max_ammo", w.get("ammo", 0)))
		w["cooldown"] = 0.0
	return {"ok": true, "reason": "", "reloaded": true}

func resupply_between_waves(food: int = 0, water: int = 0) -> Dictionary:
	if not between_waves:
		return {"ok": false, "reason": "بین موج‌ها نیست"}
	supplies_loaded["food"] = int(supplies_loaded.get("food", 0)) + food
	supplies_loaded["water"] = int(supplies_loaded.get("water", 0)) + water
	player.cargo_weight = float(int(supplies_loaded.get("food", 0)) + int(supplies_loaded.get("water", 0))) * 2.0
	return {"ok": true, "reason": "", "food": supplies_loaded["food"], "water": supplies_loaded["water"]}

func between_waves_repair(component: String = "hull", amount: float = 10.0) -> Dictionary:
	return repair_between_waves(component, amount)

func to_dict() -> Dictionary:
	var enemies_out := []
	for e in enemies:
		enemies_out.append({
			"def_key": e.def_key,
			"pos": e.pos,
			"heading": e.heading,
			"comp_hp": e.comp_hp.duplicate(),
			"alive": e.alive,
			"crew_health": e.crew_health,
			"crew_experience": e.crew_experience,
		})
	var traders_out := []
	for t in traders:
		traders_out.append({
			"def_key": t.def_key,
			"pos": t.pos,
			"heading": t.heading,
			"comp_hp": t.comp_hp.duplicate(),
			"alive": t.alive,
		})
	return {
		"mission_key": mission_key,
		"phase": phase,
		"current_wave": current_wave,
		"wave_count": wave_count,
		"environment": environment,
		"elapsed_game_seconds": elapsed_game_seconds,
		"rowing_game_seconds": rowing_game_seconds,
		"storm_experienced": storm_experienced,
		"waves": waves.duplicate(true),
		"wave_index": wave_index,
		"weather": weather.to_dict() if weather != null else {},
		"between_waves": between_waves,
		"wave_break_left": wave_break_left,
		"supplies_loaded": supplies_loaded.duplicate(),
		"objective_type": objective_type,
		"objective_met": objective_met,
		"objective_failed": objective_failed,
		"objective_reached": objective_reached,
		"combat_won": combat_won,
		"player": {
			"pos": player.pos,
			"heading": player.heading,
			"comp_hp": player.comp_hp.duplicate(),
			"weapons": player.weapons.duplicate(true),
			"crew_health": player.crew_health,
			"crew_experience": player.crew_experience,
		},
		"enemies": enemies_out,
		"traders": traders_out,
	}

func from_dict(d: Dictionary, p_state: GameState, ship_id: String) -> void:
	state = p_state
	mission_key = str(d.get("mission_key", ""))
	if not GameData.MISSIONS.has(mission_key):
		return
	mission = GameData.MISSIONS[mission_key]
	var _r := RandomNumberGenerator.new()
	_r.randomize()
	weather = WeatherModel.new(str(mission.get("weather", "clear")), deg_to_rad(float(mission.get("wind_dir_deg", 0.0))), _r)
	var wd: Dictionary = d.get("weather", {})
	if wd is Dictionary and not (wd as Dictionary).is_empty():
		weather.from_dict(wd as Dictionary)
	waves = (d.get("waves", GameData.mission_waves(mission_key)) as Array).duplicate(true)
	if waves.is_empty():
		waves = GameData.mission_waves(mission_key)
	wave_index = int(d.get("wave_index", current_wave))
	current_wave_index = wave_index
	var ship: Dictionary = p_state.ships[ship_id]
	player = ShipSim.create_player(str(ship["class"]), ship["components"], ship_id, float(ship.get("upgrade", 1.0)), ship.get("crew", {}))
	var pd: Dictionary = d.get("player", {})
	player.pos = pd.get("pos", Vector2.ZERO)
	player.heading = float(pd.get("heading", 0.0))
	var php: Dictionary = pd.get("comp_hp", {})
	for c in php:
		player.comp_hp[c] = float(php[c])
	player.weapons = (pd.get("weapons", []) as Array).duplicate(true)
	player.crew_health = float(pd.get("crew_health", 1.0))
	player.crew_experience = float(pd.get("crew_experience", 0.0))
	phase = str(d.get("phase", "outbound"))
	current_wave = int(d.get("current_wave", 0))
	wave_count = int(d.get("wave_count", 1))
	total_waves = wave_count
	environment = str(d.get("environment", GameData.mission_environment(mission_key)))
	turnaround = Vector2(float(mission["distance"]), 0.0)
	obstacles = WorldLayout.obstacles(turnaround)
	elapsed_game_seconds = float(d.get("elapsed_game_seconds", 0.0))
	rowing_game_seconds = float(d.get("rowing_game_seconds", 0.0))
	storm_experienced = bool(d.get("storm_experienced", false))
	between_waves = bool(d.get("between_waves", false))
	wave_break_left = float(d.get("wave_break_left", 0.0))
	wave_transition_left = wave_break_left
	supplies_loaded = (d.get("supplies_loaded", {}) as Dictionary).duplicate()
	objective_type = str(d.get("objective_type", GameData.mission_objective_type(mission_key)))
	objective_met = bool(d.get("objective_met", false))
	objective_failed = bool(d.get("objective_failed", false))
	objective_reached = bool(d.get("objective_reached", false))
	combat_won = bool(d.get("combat_won", false))
	enemies.clear()
	for ed in d.get("enemies", []):
		if not (ed is Dictionary):
			continue
		var e := ShipSim.create_enemy(str(ed["def_key"]))
		e.pos = ed.get("pos", Vector2.ZERO)
		e.heading = float(ed.get("heading", 0.0))
		var ehp: Dictionary = ed.get("comp_hp", {})
		for c in ehp:
			e.comp_hp[c] = float(ehp[c])
		e.alive = bool(ed.get("alive", true))
		e.crew_health = float(ed.get("crew_health", 1.0))
		e.crew_experience = float(ed.get("crew_experience", 0.0))
		enemies.append(e)
	traders.clear()
	for td in d.get("traders", []):
		if not (td is Dictionary):
			continue
		var t := ShipSim.create_trader(str(td["def_key"]))
		t.pos = td.get("pos", Vector2.ZERO)
		t.heading = float(td.get("heading", 0.0))
		var thp: Dictionary = td.get("comp_hp", {})
		for c in thp:
			t.comp_hp[c] = float(thp[c])
		t.alive = bool(td.get("alive", true))
		traders.append(t)

func alive_enemies() -> Array:
	var out := []
	for e in enemies:
		if e.alive:
			out.append(e)
	return out


func enemies_remaining() -> int:
	return alive_enemies().size()


func enemies_total() -> int:
	return enemies.size()


func mission_goal_text() -> String:
	return str(mission.get("goal_fa", ""))


func mission_win_text() -> String:
	return str(mission.get("win_fa", ""))


func mission_lose_text() -> String:
	return str(mission.get("lose_fa", ""))


## مقصد فعلی سفر برای نشانهٔ راهنما: در رفت از دادهٔ مأموریت (منطقه نبرد) و در بازگشت بندر.
## خروجی: kind (mission/port)، pos، name_fa، distance (متر) و reached (نزدیک/رسیده).
func nav_destination() -> Dictionary:
	if phase == "returning":
		var d_port := player.pos.distance_to(route_origin)
		return {
			"kind": "port", "pos": route_origin, "name_fa": PORT_NAME_FA,
			"distance": d_port, "reached": d_port <= ARRIVE_RADIUS,
		}
	var d_zone := player.pos.distance_to(turnaround)
	var dest_name := str(mission.get("dest_fa", mission.get("name_fa", "")))
	return {
		"kind": "mission", "pos": turnaround, "name_fa": dest_name,
		"distance": d_zone, "reached": d_zone <= NAV_REACHED_RADIUS,
	}


## چرخش عقربه روی صفحه به سمت یک نقطهٔ دنیا (رادیان؛ صفر یعنی رو به بالای صفحه).
## view_angle جهت جلوی دید دوربین روی صفحهٔ آب است (زاویهٔ محور XZ).
func arrow_rotation_to(world_pos: Vector2, view_angle: float) -> float:
	if player == null:
		return 0.0
	var to: Vector2 = world_pos - player.pos
	if to.length() < 0.01:
		return 0.0
	var fx := cos(view_angle)
	var fz := sin(view_angle)
	var screen_x := to.x * (-fz) + to.y * fx
	var screen_up := to.x * fx + to.y * fz
	return atan2(screen_x, screen_up)


## چرخش عقربهٔ نشانهٔ مقصد روی صفحه (رادیان؛ صفر یعنی رو به بالای صفحه).
## screen_forward_angle جهت جلوی دید دوربین/کشتی روی صفحهٔ آب است (زاویهٔ محور XZ).
func nav_arrow_rotation(screen_forward_angle: float) -> float:
	if player == null:
		return 0.0
	var nav := nav_destination()
	return arrow_rotation_to(nav["pos"], screen_forward_angle)


## آمادگی بالن جنگی.
func balloon_ready() -> bool:
	return balloon_ammo > 0 and balloon_reload_left <= 0.0

func balloon_reload_progress() -> Dictionary:
	var def: Dictionary = GameData.balloon_def(balloon_level)
	var total: float = float(def.get("reload", 18.0))
	var left: float = clampf(balloon_reload_left, 0.0, total)
	var ratio := 1.0 if total <= 0.0 else clampf(1.0 - left / total, 0.0, 1.0)
	return {"loading": left > 0.001, "ratio": ratio, "left": left, "total": total, "ammo": balloon_ammo}

func start_balloon_attack(target) -> Dictionary:
	var t := _sim_from_arg(target)
	if t == null or not t.alive:
		return {"ok": false, "reason": "هدف نامعتبر"}
	if balloon_ammo <= 0:
		return {"ok": false, "reason": "مهمات بالن تمام شده"}
	if balloon_reload_left > 0.0:
		return {"ok": false, "reason": "بالن در حال بارگذاری"}
	balloon_ammo -= 1
	var def: Dictionary = GameData.balloon_def(balloon_level)
	balloon_reload_left = float(def.get("reload", 18.0))
	_balloon_seq += 1
	var attack := {
		"id": "balloon_%d" % _balloon_seq,
		"target_id": t.id,
		"target_name": t.name_fa,
		"level": balloon_level,
		"def": def,
		"state": "approach",
		"start_real": _balloon_real_elapsed,
		"center": null,
		"bombs": [],
		"bombs_dropped": 0,
		"bombs_impacted": 0,
		"next_bomb_real": 0.0,
	}
	balloon_attacks.append(attack)
	# هشدار به هدف: تشویق به مانور.
	if t.ai_retreating == false:
		t.ai_retreating = true
		t.retreat_elapsed = 0.0
	_add_log("هشدار: حمله هوایی به «%s» — بالن در راه است." % t.name_fa)
	balloon_attack_started.emit({"id": attack["id"], "target": t.id, "target_name": t.name_fa, "delay": float(def.get("delay", 4.0))})
	return {"ok": true, "reason": "", "id": attack["id"]}

func _all_ships() -> Array:
	var out := []
	if player != null:
		out.append(player)
	for e in enemies:
		out.append(e)
	for t in traders:
		out.append(t)
	return out

func _apply_balloon_bomb(center: Vector2, def: Dictionary) -> void:
	var radius: float = float(def.get("radius", 40.0))
	var base: float = float(def.get("base_damage", 35.0))
	var sub_mult: float = float(def.get("subsystem_mult", 0.3))
	var crew_loss: int = int(def.get("crew_loss", 1))
	for ship in _all_ships():
		if ship == null or not ship.alive:
			continue
		var d: float = ship.pos.distance_to(center)
		if d > radius:
			continue
		var falloff: float = pow(clampf(1.0 - d / radius, 0.0, 1.0), 1.2)
		var dmg: float = base * falloff
		if dmg <= 0.0:
			continue
		var r: Dictionary = ship.apply_damage_to("hull", dmg)
		for comp in ["sail", "mast", "deck", "weapon", "rope", "magazine"]:
			if ship.comp_hp.has(comp):
				ship.apply_damage_to(str(comp), dmg * sub_mult * falloff)
		# آسیب خدمه
		var loss := crew_loss
		if loss > 0:
			ship.crew = maxi(0, ship.crew - loss)
			ship.oarsmen = maxi(0, ship.oarsmen - loss)
			ship.gunners = maxi(0, ship.gunners - loss)
			ship.marines = maxi(0, ship.marines - loss)
		if bool(r.get("sunk", false)):
			_add_log("«%s» بر اثر بمباران هوایی غرق شد!" % ship.name_fa)

func nearest_alive_enemy() -> ShipSim:
	var best: ShipSim = null
	var best_d := INF
	for e in enemies:
		if not e.alive:
			continue
		var d := player.pos.distance_to(e.pos)
		if d < best_d:
			best_d = d
			best = e
	return best


func nearest_alive_enemy_distance() -> float:
	var e := nearest_alive_enemy()
	return INF if e == null else player.pos.distance_to(e.pos)


## برآورد مصرف تا این لحظه از سفر (برای نمایش در HUD).
func estimated_consumption() -> Dictionary:
	var minutes := elapsed_game_seconds / 60.0
	var long_row := Consumption.is_long_rowing(rowing_game_seconds / 60.0)
	return Consumption.calc(player.crew, minutes, storm_experienced, long_row)


## برآورد آذوقه باقی‌مانده کشتی (برای نمایش در HUD).
func estimated_supplies_left() -> Dictionary:
	var used := estimated_consumption()
	return {
		"food": max(0, int(supplies_loaded.get("food", 0)) - int(used["food"])),
		"water": max(0, int(supplies_loaded.get("water", 0)) - int(used["water"])),
	}


## انتخاب هدف نزدیک‌ترین دشمن زنده.
func select_nearest_target() -> void:
	player.target = nearest_alive_enemy()


## چرخش هدف بین دشمنان زنده (بر اساس فاصله).
func select_next_target() -> void:
	var alive := alive_enemies()
	if alive.is_empty():
		player.target = null
		return
	alive.sort_custom(func(a: ShipSim, b: ShipSim) -> bool:
		return player.pos.distance_squared_to(a.pos) < player.pos.distance_squared_to(b.pos))
	var idx := alive.find(player.target)
	player.target = alive[(idx + 1) % alive.size()]


## دشمن زنده‌ای که نزدیک خط نشانه‌گیری است را برمی‌گرداند (نشانه‌گیری با نشانگر وسط دید).
## look_dir جهت افقی دید دوربین (بردار یکه در صفحه XZ). خروجی null یعنی نشانگر روی دشمنی نیست.
func aim_target(look_dir: Vector2, max_angle_rad := 0.20, max_dist := 520.0) -> ShipSim:
	if player == null or not player.alive:
		return null
	var dir := look_dir.normalized()
	if dir.length_squared() < 0.5:
		return null
	var best: ShipSim = null
	var best_angle := max_angle_rad
	for e in enemies:
		if not e.alive:
			continue
		var to := e.pos - player.pos
		var d := to.length()
		if d < 1.0 or d > max_dist:
			continue
		var fwd := to.dot(dir)
		if fwd <= 0.0:
			continue
		var lateral := absf(to.x * dir.y - to.y * dir.x)
		var ang := atan2(lateral, fwd)
		if ang <= best_angle:
			best_angle = ang
			best = e
	return best


## هدف نشانه‌گیری را تنظیم می‌کند (اگر نشانگر روی دشمن زنده باشد).
func set_aim_target(t: ShipSim) -> void:
	if t != null and t.alive:
		player.target = t


## برخورد کشتی‌ها با هم: هر دو از هم جدا می‌شوند، سرعتشان کم می‌شود و در صورت برخورد جدی
## هر دو کشتی به بدنه آسیب می‌بینند.
func _resolve_ship_collisions() -> void:
	var ships := []
	if player != null and player.alive:
		ships.append(player)
	for e in enemies:
		if e.alive:
			ships.append(e)
	for t in traders:
		if t.alive:
			ships.append(t)
	# جمع‌آوری جفت‌های برخوردکرده
	var pairs := []
	for i in ships.size():
		for j in range(i + 1, ships.size()):
			var a: ShipSim = ships[i]
			var b: ShipSim = ships[j]
			var delta := b.pos - a.pos
			var d := delta.length()
			var min_d := a.collision_radius() + b.collision_radius()
			if d < min_d:
				pairs.append({"a": a, "b": b, "delta": delta, "d": d, "min_d": min_d})
	# جداسازی پایدار در چند گام (بدون لرزش)
	for _pass in 3:
		for p in pairs:
			var a: ShipSim = p["a"]
			var b: ShipSim = p["b"]
			var delta := b.pos - a.pos
			var d := delta.length()
			var min_d := float(p["min_d"])
			if d >= min_d:
				continue
			var n := delta / d if d > 0.001 else Vector2(1.0, 0.0)
			var overlap := min_d - d
			var push := overlap * 0.5
			a.pos -= n * push
			b.pos += n * push
	# ارزیابی آسیب یک‌بار برای هر جفت
	for p in pairs:
		var a: ShipSim = p["a"]
		var b: ShipSim = p["b"]
		if not a.alive or not b.alive:
			continue
		var delta := b.pos - a.pos
		var d := delta.length()
		var min_d := float(p["min_d"])
		if d > min_d + 0.5:
			continue
		var n := delta / d if d > 0.001 else Vector2(1.0, 0.0)
		var va := Vector2(cos(a.heading), sin(a.heading)) * a.speed_kn
		var vb := Vector2(cos(b.heading), sin(b.heading)) * b.speed_kn
		var closing := absf((va - vb).dot(n))
		if closing > ShipSim.COLLISION_MIN_KNOTS:
			var keep := ShipSim.COLLISION_SPEED_KEEP + 0.35
			a.speed_kn *= keep
			b.speed_kn *= keep
		if closing > ShipSim.COLLISION_MIN_KNOTS and a.collision_cooldown <= 0.0 and b.collision_cooldown <= 0.0:
			var dmg := clampf(closing * ShipSim.COLLISION_DAMAGE_PER_KNOT, ShipSim.COLLISION_DAMAGE_MIN, ShipSim.COLLISION_DAMAGE_MAX)
			var ram_a := _ram_collision_damage(a, n)
			var ram_b := _ram_collision_damage(b, -n)
			var dmg_to_a := maxf(dmg, float(ram_b["damage"]))
			var dmg_to_b := maxf(dmg, float(ram_a["damage"]))
			if float(ram_a["damage"]) > 0.0:
				dmg_to_a = maxf(dmg_to_a, a.ram_self_damage * (1.0 if bool(ram_a["front"]) else 0.5))
			if float(ram_b["damage"]) > 0.0:
				dmg_to_b = maxf(dmg_to_b, b.ram_self_damage * (1.0 if bool(ram_b["front"]) else 0.5))
			var ra := a.apply_damage_to("hull", dmg_to_a)
			var rb := b.apply_damage_to("hull", dmg_to_b)
			a.collision_cooldown = ShipSim.COLLISION_COOLDOWN
			b.collision_cooldown = ShipSim.COLLISION_COOLDOWN
			collisions_total += 1
			if float(ram_a["damage"]) > dmg:
				_add_log("دژکوب «%s» به «%s» کوبید: %d آسیب%s" % [a.name_fa, b.name_fa, int(round(float(ram_a["damage"]))), " (مستقیم از جلو)" if bool(ram_a["front"]) else " (از پهلو)"])
			elif float(ram_b["damage"]) > dmg:
				_add_log("دژکوب «%s» به «%s» کوبید: %d آسیب%s" % [b.name_fa, a.name_fa, int(round(float(ram_b["damage"]))), " (مستقیم از جلو)" if bool(ram_b["front"]) else " (از پهلو)"])
			else:
				_add_log("برخورد «%s» و «%s»: هر دو %d آسیب به بدنه" % [a.name_fa, b.name_fa, int(round(dmg))])
			if float(ram_a["damage"]) > dmg or float(ram_b["damage"]) > dmg:
				var rammer := a if float(ram_a["damage"]) >= float(ram_b["damage"]) else b
				var rammed := b if rammer == a else a
				ram_collision.emit({"attacker": rammer.id, "defender": rammed.id, "pos": (rammer.pos + rammed.pos) * 0.5})
			for fs in [a, b]:
				var other := b if fs == a else a
				if fs.def_key == "fire_ship" and other.alive:
					other.start_fire(float(GameData.FIRE_SHIP_SPEC.get("burn_duration", 8.0)))
					fs.alive = false
					fs.sunk = true
					fs.speed_kn = 0.0
					_add_log("کشتی آتش‌زا «%s» به «%s» برخورد کرد و آتش گرفت." % [fs.name_fa, other.name_fa])
					fire_ship_contact.emit({"fire_ship": fs.id, "target": other.id, "pos": other.pos})
			if bool(ra["sunk"]):
				_add_log("«%s» غرق شد!" % a.name_fa)
			if bool(rb["sunk"]):
				_add_log("«%s» غرق شد!" % b.name_fa)


## آسیب دژکوب هنگام برخورد: اگر کشتی دژکوب باشد و هدف در زاویهٔ جلوی نوک باشد آسیب کامل،
## وگرنه (پهلو یا برخورد ناموفق) فقط ضریب کوچکی از آن.
func _ram_collision_damage(attacker: ShipSim, dir_to_target: Vector2) -> Dictionary:
	if attacker == null or attacker.ram_damage <= 0.0 or dir_to_target.length_squared() < 0.0001:
		return {"damage": 0.0, "front": false}
	var bearing := atan2(dir_to_target.y, dir_to_target.x)
	var diff := absf(wrapf(bearing - attacker.heading, -PI, PI))
	var front: bool = diff <= attacker.ram_front_angle
	return {"damage": attacker.ram_damage if front else attacker.ram_damage * attacker.ram_side_mult, "front": front}


func _ship_by_id(sim_id: String) -> ShipSim:
	if sim_id == "":
		return null
	if player != null and player.id == sim_id:
		return player
	for e in enemies:
		if e.id == sim_id:
			return e
	return null


func _sim_from_arg(arg) -> ShipSim:
	if arg is ShipSim:
		return arg
	if arg is String:
		return _ship_by_id(str(arg))
	return null


func boarding_range_value() -> float:
	return BOARDING_RANGE


func can_board(attacker, defender) -> bool:
	var a := _sim_from_arg(attacker)
	var d := _sim_from_arg(defender)
	if a == null or d == null or not a.alive or not d.alive:
		return false
	return a.pos.distance_to(d.pos) <= BOARDING_RANGE


func keep_boarding_distance(attacker, defender) -> void:
	var a := _sim_from_arg(attacker)
	var d := _sim_from_arg(defender)
	if a == null or d == null:
		return
	_control_boarding_distance(a, d)


func _control_boarding_distance(a: ShipSim, d: ShipSim) -> void:
	var delta := d.pos - a.pos
	var dist := delta.length()
	if dist < 0.001:
		delta = Vector2(1.0, 0.0)
		dist = 1.0
	var n := delta / dist
	var mid := (a.pos + d.pos) * 0.5
	a.pos = mid - n * (BOARDING_DISTANCE * 0.5)
	d.pos = mid + n * (BOARDING_DISTANCE * 0.5)


func start_boarding(attacker, defender) -> Dictionary:
	var a := _sim_from_arg(attacker)
	var d := _sim_from_arg(defender)
	if a == null or d == null:
		return {"ok": false, "reason": "کشتی نامعتبر"}
	if not a.alive or not d.alive:
		return {"ok": false, "reason": "کشتی نابودشده"}
	if not can_board(a, d):
		return {"ok": false, "reason": "خارج از برد تصرف"}
	_control_boarding_distance(a, d)
	var rec := {"attacker": a.id, "defender": d.id, "active": true}
	boardings.append(rec)
	return {"ok": true, "reason": "", "started": true, "distance": a.pos.distance_to(d.pos)}


func resolve_boarding(attacker, defender) -> Dictionary:
	var a := _sim_from_arg(attacker)
	var d := _sim_from_arg(defender)
	if a == null or d == null or not a.alive or not d.alive:
		return {"ok": false, "reason": "کشتی نامعتبر"}
	_control_boarding_distance(a, d)
	var a_marines := a.marines if a.marines > 0 else a.crew
	var d_marines := d.marines if d.marines > 0 else d.crew
	var a_power := float(a_marines) * a.hull_ratio() * a.crew_morale * a.crew_skill * a.crew_health
	var d_power := float(d_marines) * d.hull_ratio() * d.crew_morale * d.crew_skill * d.crew_health * BOARDING_DEFENDER_ADVANTAGE
	var attacker_wins := a_power > d_power
	var a_loss := int(round(float(a_marines) * (0.25 if attacker_wins else 0.65)))
	var d_loss := int(round(float(d_marines) * (0.55 if attacker_wins else 0.20)))
	a.marines = max(0, a.marines - a_loss)
	d.marines = max(0, d.marines - d_loss)
	a.crew = max(0, a.crew - a_loss)
	d.crew = max(0, d.crew - d_loss)
	if a.crew_counts.has("marine"):
		a.crew_counts["marine"] = a.marines
	if d.crew_counts.has("marine"):
		d.crew_counts["marine"] = d.marines
	a.crew_casualties["marine"] = int(a.crew_casualties.get("marine", 0)) + a_loss
	d.crew_casualties["marine"] = int(d.crew_casualties.get("marine", 0)) + d_loss
	if a_loss > 0:
		a.crew_health = maxf(0.0, a.crew_health - 0.05 * float(a_loss) / float(max(1, a.marines + a_loss)))
	if d_loss > 0:
		d.crew_health = maxf(0.0, d.crew_health - 0.05 * float(d_loss) / float(max(1, d.marines + d_loss)))
	var captured := false
	if attacker_wins:
		d.captured = true
		d.captured_by = a.id
		d.alive = true
		d.sunk = false
		d.team = a.team
		d.is_player = (a.team == 0)
		captured = true
	else:
		a.ai_retreating = true
	return {
		"ok": true, "reason": "",
		"outcome": "attacker_win" if attacker_wins else "defender_win",
		"attacker_wins": attacker_wins,
		"defender_wins": not attacker_wins,
		"captured": captured,
		"ship_captured": captured,
		"captured_ship_survives": captured,
		"attacker_casualties": a_loss,
		"defender_casualties": d_loss,
		"attacker_power": a_power,
		"defender_power": d_power,
		"distance": a.pos.distance_to(d.pos),
	}


func board(attacker, defender) -> Dictionary:
	return start_boarding(attacker, defender)

func attempt_boarding(attacker, defender) -> Dictionary:
	return start_boarding(attacker, defender)

func grapple(attacker, defender) -> Dictionary:
	return start_boarding(attacker, defender)

func board_ship(attacker, defender) -> Dictionary:
	return start_boarding(attacker, defender)

func boarding(attacker, defender) -> Dictionary:
	return resolve_boarding(attacker, defender)

func resolve_grapple(attacker, defender) -> Dictionary:
	return resolve_boarding(attacker, defender)

func grapple_ships(attacker, defender) -> Dictionary:
	return resolve_boarding(attacker, defender)

func boarding_range() -> float:
	return BOARDING_RANGE


func boarding_distance() -> float:
	return BOARDING_DISTANCE


func can_start_boarding(attacker, defender) -> bool:
	return can_board(attacker, defender)


func enemy_board_player(enemy) -> Dictionary:
	return enemy_boards_player(enemy)


func is_player_boarded() -> bool:
	return player_boarded


func enemy_boards_player(enemy) -> Dictionary:
	var res := resolve_boarding(enemy, player)
	if bool(res.get("attacker_wins", false)):
		player_boarded = true
		if player != null:
			player.captured = true
	return res


## آسیب محدوده‌ای منجنیق به کشتی‌های دیگر نزدیک نقطهٔ اصابت.


## آسیب محدوده‌ای منجنیق به کشتی‌های دیگر نزدیک نقطهٔ اصابت.
func _apply_splash(s: Dictionary) -> void:
	var radius := float(s.get("splash_radius", 0.0))
	var base := float(s.get("damage", 0.0)) * float(s.get("splash_mult", 0.0))
	if radius <= 0.0 or base <= 0.0:
		return
	var target_sim := _ship_by_id(str(s.get("target", "")))
	var center: Vector2 = target_sim.pos if target_sim != null else Vector2(s.get("to", Vector2.ZERO))
	var others: Array[ShipSim] = []
	if player != null:
		others.append(player)
	for e in enemies:
		others.append(e)
	for other in others:
		if other == null or other == target_sim or not other.alive:
			continue
		if other.id == str(s.get("shooter", "")):
			continue
		if other.pos.distance_to(center) > radius:
			continue
		var res := other.apply_damage_to("hull", base)
		_add_log("آسیب محدوده‌ای منجنیق به «%s»: %d" % [other.name_fa, int(round(float(res["damage"])))])
		if bool(res["sunk"]):
			_add_log("«%s» غرق شد!" % other.name_fa)


## نزدیک لبهٔ نقشه: فرمان چرخش کمکی به سمت داخل نقشه (کشتی آرام منحرف می‌شود و دور می‌زند).
## خروجی: فرمان نهایی چرخش بین -۱ تا +۱.
func _edge_adjusted_turn(sim: ShipSim, turn_input: float) -> float:
	if sim == null or not sim.alive or player == null:
		return turn_input
	var b := WorldLayout.map_bounds(turnaround)
	var warn := WorldLayout.MAP_EDGE_WARN
	var inward := Vector2.ZERO
	var d_left := sim.pos.x - b.position.x
	var d_right := (b.position.x + b.size.x) - sim.pos.x
	var d_top := sim.pos.y - b.position.y
	var d_bottom := (b.position.y + b.size.y) - sim.pos.y
	if d_left < warn:
		inward.x += 1.0 - clampf(d_left / warn, 0.0, 1.0)
	if d_right < warn:
		inward.x -= 1.0 - clampf(d_right / warn, 0.0, 1.0)
	if d_top < warn:
		inward.y += 1.0 - clampf(d_top / warn, 0.0, 1.0)
	if d_bottom < warn:
		inward.y -= 1.0 - clampf(d_bottom / warn, 0.0, 1.0)
	if inward.length_squared() < 0.0001:
		return turn_input
	var target := atan2(inward.y, inward.x)
	var diff := wrapf(target - sim.heading, -PI, PI)
	var strength := clampf(inward.length(), 0.0, 1.0)
	var steer := clampf(diff * 1.8, -1.0, 1.0) * strength * MAP_EDGE_STEER_MAX
	return clampf(turn_input + steer, -1.0, 1.0)


## کشتی بازیکن هرگز از مرز نقشه بیرون نمی‌رود (نگه داشتن روی لبه).
func _keep_in_map(sim: ShipSim) -> void:
	if sim == null:
		return
	var b := WorldLayout.map_bounds(turnaround)
	var margin := 2.0
	sim.pos.x = clampf(sim.pos.x, b.position.x + margin, b.position.x + b.size.x - margin)
	sim.pos.y = clampf(sim.pos.y, b.position.y + margin, b.position.y + b.size.y - margin)


## خروج بازیکن از سفر (دکمهٔ خروج در HUD): سفر ناتمام رها می‌شود و طبق قواعد «بازگشت بدون پیروزی» حساب می‌شود.
func abandon_voyage() -> void:
	if finished:
		return
	_finish("retreat")


## بهترین برد سلاح بازیکن (برای نمایش «در برد / خارج از برد»).
func player_max_range() -> float:
	var r := 0.0
	for w in player.weapons:
		r = maxf(r, float(w["range"]))
	return r


## به‌روزرسانی سفر با زمان واقعی (ثانیه).
func update(dt_real: float) -> void:
	if finished or paused or dt_real <= 0.0:
		return
	var game_dt := dt_real * TIME_SCALE
	elapsed_game_seconds += game_dt
	_balloon_real_elapsed += dt_real
	balloon_reload_left = maxf(0.0, balloon_reload_left - dt_real)
	weather.update(game_dt)
	_update_balloon_attacks(dt_real)
	if weather.weather_key == "storm":
		storm_experienced = true
	if phase == "between_waves":
		wave_break_left = maxf(0.0, wave_break_left - game_dt)
		wave_transition_left = wave_break_left
		if wave_break_left <= 0.0:
			between_waves = false
			advance_wave()
			phase = "combat"
			_add_log("موج %d آغاز شد." % (current_wave + 1))
			if player.target == null or not player.target.alive:
				select_nearest_target()

	if player.alive:
		player.update_movement(dt_real, weather.wind_dir, weather.wind_strength, weather.weather_key, _edge_adjusted_turn(player, player_turn_input))
		_resolve_collisions(player, dt_real)
		_keep_in_map(player)
		if player.rowing:
			rowing_game_seconds += game_dt
		# آذوقهٔ صفر: کاهش ملایم جان، مستقل از آسیب جنگی.
		var left := estimated_supplies_left()
		if int(left.get("food", 0)) <= 0 or int(left.get("water", 0)) <= 0:
			var hull_max := player.max_component_hp("hull")
			var damage := hull_max * 0.001 * (game_dt / 60.0)
			if damage > 0.0:
				player.apply_damage_to("hull", damage)
			player.crew_health = maxf(0.0, player.crew_health - GameData.CREW_STARVATION_DAMAGE_PER_MINUTE * (game_dt / 60.0))
		_tick_burns(player, dt_real)
		_tick_weapons(player, dt_real)
		_check_phase()
	if finished:
		return

	if phase == "combat":
		for e in enemies:
			if not e.alive:
				continue
			e.retreat_cooldown = maxf(0.0, e.retreat_cooldown - dt_real)
			# ضد گیر افتادن: اگر جابه‌جایی کم بود، چند ثانیه دور بزن.
			if e.ai_last_pos == Vector2.ZERO:
				e.ai_last_pos = e.pos
			var moved := e.pos.distance_to(e.ai_last_pos)
			if not e.ai_retreating and moved < 0.6:
				e.ai_stuck_timer += dt_real
			else:
				e.ai_stuck_timer = 0.0
			e.ai_last_pos = e.pos
			if e.ai_stuck_timer > 1.5 and e.ai_escape_timer <= 0.0:
				e.ai_escape_timer = 2.5
				e.ai_escape_turn = 1.0 if (int(e.id.hash()) % 2 == 0) else -1.0
				e.ai_stuck_timer = 0.0
			e.ai_escape_timer = maxf(0.0, e.ai_escape_timer - dt_real)
			var was_retreat := e.ai_state in ["retreat", "escape"]
			# هدف دشمن کشتی بازیکن است؛ بدون این خط دشمن هیچ‌وقت شلیک نمی‌کرد.
			e.target = player if player.alive else null
			var caravan_target: ShipSim = null
			for t in traders:
				if t.alive:
					if caravan_target == null or t.pos.distance_to(e.pos) < caravan_target.pos.distance_to(e.pos):
						caravan_target = t
			var d := EnemyAI.decide(e, player, weather.wind_dir, weather.wind_strength, weather.weather_key, caravan_target)
			e.ai_state = str(d["state"])
			e.ai_retreating = bool(d["retreating"])
			e.sail_deployed = bool(d["sail"])
			e.rowing = bool(d["row"])
			e.update_movement(dt_real, weather.wind_dir, weather.wind_strength, weather.weather_key, float(d["turn"]))
			_resolve_collisions(e, dt_real)
			if e.alive:
				if e.ai_state in ["retreat", "escape"]:
					if not was_retreat:
						_add_log("«%s» در حال عقب‌نشینی است!" % e.name_fa)
					e.retreat_elapsed += dt_real
					if e.retreat_elapsed >= RETREAT_MAX_SECONDS:
						e.ai_retreating = false
						e.retreat_elapsed = 0.0
						e.retreat_cooldown = RETREAT_COOLDOWN_SECONDS
						e.ai_state = "attack" if e.pos.distance_to(player.pos) <= float(e.weapons[0]["range"]) else "pursuit"
						_add_log("«%s» نتوانست فرار کند و دوباره به نبرد برگشت." % e.name_fa)
				else:
					e.retreat_elapsed = 0.0
			_tick_burns(e, dt_real)
			_tick_weapons(e, dt_real)
	# هماهنگی فرمانده: اگر فرمانده زنده است، دیگران عقب‌نشینی نمی‌کنند.
	var commander_alive := false
	for e in enemies:
		if e.alive and e.def_key == "commander_ship":
			commander_alive = true
	if commander_alive:
		for e in enemies:
			if e.alive and e.def_key != "commander_ship":
				e.ai_retreating = false
				e.retreat_cooldown = 0.0
	_update_traders(dt_real)
	_tick_fire_spread(dt_real)
	_resolve_ship_collisions()
	_check_phase()


## آیا نقطه داده‌شده بیرون همه موانع است؟
func pos_free(p: Vector2, margin := 0.0) -> bool:
	for obs in obstacles:
		if p.distance_to(obs["pos"]) < float(obs["radius"]) + margin:
			return false
	return true


## برخورد کشتی با اجسام روی آب و خشکی: کشتی از داخل مانع رد نمی‌شود،
## به لبه مانع رانده می‌شود، سرعتش کم می‌شود و در صورت برخورد آسیب می‌بیند.
func _resolve_collisions(sim: ShipSim, dt_real: float) -> void:
	sim.collision_cooldown = maxf(0.0, sim.collision_cooldown - dt_real)
	if not sim.alive or obstacles.is_empty():
		return
	var ship_r := sim.collision_radius()
	for obs in obstacles:
		var op: Vector2 = obs["pos"]
		var orad: float = float(obs["radius"])
		var delta := sim.pos - op
		var d := delta.length()
		var min_d := ship_r + orad
		if d >= min_d:
			continue
		var n := delta / d if d > 0.001 else Vector2(-cos(sim.heading), -sin(sim.heading))
		sim.pos = op + n * min_d
		var move_dir := Vector2(cos(sim.heading), sin(sim.heading))
		var into := clampf(-move_dir.dot(n), 0.0, 1.0)
		var impact_kn := sim.speed_kn * into
		if into > ShipSim.COLLISION_SLIDE_DOT:
			sim.speed_kn *= ShipSim.COLLISION_SPEED_KEEP
		if impact_kn > ShipSim.COLLISION_MIN_KNOTS and sim.collision_cooldown <= 0.0:
			var dmg := clampf(impact_kn * ShipSim.COLLISION_DAMAGE_PER_KNOT, ShipSim.COLLISION_DAMAGE_MIN, ShipSim.COLLISION_DAMAGE_MAX)
			var res := sim.apply_damage_to("hull", dmg)
			sim.collision_cooldown = ShipSim.COLLISION_COOLDOWN
			collisions_total += 1
			_add_log("برخورد «%s» با %s: %d آسیب به بدنه" % [sim.name_fa, str(obs["name_fa"]), int(round(float(res["damage"])))])
			if bool(res["sunk"]):
				_add_log("«%s» غرق شد!" % sim.name_fa)


func _tick_burns(sim: ShipSim, dt_real: float) -> void:
	var events := sim.tick_fire(dt_real, weather.wind_dir, weather.wind_strength)
	for ev in events:
		if bool(ev.get("sunk", false)):
			_add_log("آتش، «%s» را غرق کرد!" % sim.name_fa)


func _update_traders(dt_real: float) -> void:
	for t in traders:
		if not t.alive:
			continue
		if t.hull_ratio() < 0.3:
			t.surrendered = true
		if t.surrendered:
			t.speed_kn = 0.0
			t.sail_deployed = false
			continue
		var target_pos := turnaround
		if phase == "returning":
			target_pos = route_origin
		var flee := false
		var nearest_hostile: ShipSim = null
		var best_d := 260.0
		for h in [player]:
			if h != null and h.alive and h.team != t.team:
				var d := t.pos.distance_to(h.pos)
				if d < best_d:
					best_d = d
					nearest_hostile = h
		for e in enemies:
			if e.alive and e.team != t.team:
				var d := t.pos.distance_to(e.pos)
				if d < best_d:
					best_d = d
					nearest_hostile = e
		if nearest_hostile != null:
			flee = true
		var desired := 0.0
		if flee:
			desired = atan2(t.pos.y - nearest_hostile.pos.y, t.pos.x - nearest_hostile.pos.x)
		else:
			desired = atan2(target_pos.y - t.pos.y, target_pos.x - t.pos.x)
		var diff := wrapf(desired - t.heading, -PI, PI)
		t.sail_deployed = true
		t.rowing = WindModel.is_weak_wind(weather.wind_strength)
		t.update_movement(dt_real, weather.wind_dir, weather.wind_strength, weather.weather_key, clampf(diff / deg_to_rad(20.0), -1.0, 1.0))
		_keep_in_map(t)


func _tick_fire_spread(dt_real: float) -> void:
	if weather == null:
		return
	var ships: Array[ShipSim] = []
	if player != null and player.alive:
		ships.append(player)
	for e in enemies:
		if e.alive:
			ships.append(e)
	for src in ships:
		if not src.fire_active:
			continue
		for dst in ships:
			if dst == src or not dst.alive or dst.fire_active:
				continue
			var dist := src.pos.distance_to(dst.pos)
			if dist > 70.0:
				continue
			var chance := src.spread_chance_to(dst, weather.wind_dir, weather.wind_strength)
			if rng.randf() < chance * clampf(dt_real, 0.0, 1.0):
				dst.start_fire()
				_add_log("آتش از «%s» به «%s» سرایت کرد." % [src.name_fa, dst.name_fa])


func _tick_weapons(sim: ShipSim, dt_real: float) -> void:
	var allow_fire := true
	if not sim.is_player:
		allow_fire = phase == "combat" and sim.ai_state != "idle"
	var tgt: ShipSim = sim.target
	var from_pos := sim.pos
	var to_pos := tgt.pos if tgt != null else sim.pos
	var shots := sim.tick_weapons(dt_real, weather.weather_key, rng, allow_fire)
	for s in shots:
		s["from"] = from_pos
		s["to"] = to_pos
		s["is_player"] = sim.is_player
		var hit_flag := bool(s["hit"])
		if sim.is_player:
			player_shots += 1
			if hit_flag:
				player_hits += 1
		else:
			enemy_shots += 1
			if hit_flag:
				enemy_hits += 1
		shots_fired_total += 1
		_add_shot_log(s)
		if hit_flag:
			_apply_splash(s)
		shot_fired.emit(s)


func _add_shot_log(s: Dictionary) -> void:
	var who: String = "%s با %s" % [str(s["shooter_name"]), str(s["weapon"])]
	if bool(s["hit"]):
		var line: String = "%s به «%s» اصابت کرد: %d آسیب به %s" % [who, str(s["target_name"]), int(round(float(s["damage"]))), GameData.component_name(str(s["component"]))]
		if bool(s["explosion"]):
			line += " — انفجار انبار مهمات!"
		if bool(s["burn"]):
			line += " — آتش گرفت!"
		_add_log(line)
	else:
		_add_log("%s شلیک کرد و خطا رفت" % who)
	if bool(s["sunk"]) and bool(s["hit"]):
		_add_log("«%s» غرق شد!" % str(s["target_name"]))


## افزودن پیام به گزارش نبرد؛ فقط آخرین چند خط نگه داشته می‌شود و پیام‌های تکراری پشت‌سرهم جمع می‌شوند.
func _add_log(line: String) -> void:
	if log_lines.size() > 0:
		var last: String = log_lines[log_lines.size() - 1]
		var base := last
		var count := 1
		var idx := last.rfind(" (×")
		if idx > 0 and last.ends_with(")"):
			base = last.substr(0, idx)
			var num_text := last.substr(idx + 3, last.length() - idx - 4)
			if num_text.is_valid_int():
				count = int(num_text)
		if base == line:
			log_lines[log_lines.size() - 1] = "%s (×%d)" % [base, count + 1]
			return
	log_lines.append(line)
	while log_lines.size() > MAX_LOG_LINES:
		log_lines.pop_front()


func _update_balloon_attacks(_dt: float) -> void:
	var to_remove := []
	for attack in balloon_attacks:
		if str(attack.get("state", "")) == "done":
			to_remove.append(attack)
			continue
		var def: Dictionary = attack.get("def", {})
		var delay: float = float(def.get("delay", 4.0))
		var nowr: float = _balloon_real_elapsed
		var start_real: float = float(attack.get("start_real", 0.0))
		if str(attack.get("state", "")) == "approach":
			if nowr - start_real >= delay:
				var target := _ship_by_id(str(attack.get("target_id", "")))
				if target == null or not target.alive:
					attack["state"] = "done"
					continue
				attack["center"] = target.pos
				attack["state"] = "bombing"
				attack["next_bomb_real"] = nowr
				_add_log("بالن رسید؛ بمباران «%s» آغاز شد." % str(attack.get("target_name", "")))
		if str(attack.get("state", "")) == "bombing":
			var center: Vector2 = attack.get("center", Vector2.ZERO)
			var bomb_count: int = int(def.get("bomb_count", 3))
			var interval: float = float(def.get("bomb_interval", 0.4))
			var fall_time: float = float(def.get("bomb_fall_time", 1.0))
			var radius: float = float(def.get("radius", 40.0))
			# رهاسازی بمب‌ها با فاصله زمانی کوتاه
			while int(attack.get("bombs_dropped", 0)) < bomb_count and nowr >= float(attack.get("next_bomb_real", nowr)):
				var ang := rng.randf() * TAU
				var rr := sqrt(rng.randf()) * radius * 0.75
				var off := Vector2(cos(ang) * rr, sin(ang) * rr)
				var bomb := {"impact_time": nowr + fall_time, "offset": off, "impacted": false}
				(attack["bombs"] as Array).append(bomb)
				attack["bombs_dropped"] = int(attack["bombs_dropped"]) + 1
				attack["next_bomb_real"] = float(attack["next_bomb_real"]) + interval
			# اصابت بمب‌ها
			var impacted := 0
			for bomb in (attack["bombs"] as Array):
				if bool(bomb.get("impacted", false)):
					impacted += 1
					continue
				if nowr >= float(bomb.get("impact_time", nowr)):
					bomb["impacted"] = true
					impacted += 1
					_apply_balloon_bomb(center + (bomb.get("offset", Vector2.ZERO) as Vector2), def)
			attack["bombs_impacted"] = impacted
			if int(attack.get("bombs_dropped", 0)) >= bomb_count and impacted >= (attack["bombs"] as Array).size() and (attack["bombs"] as Array).size() > 0:
				attack["state"] = "done"
				_add_log("بمباران «%s» پایان یافت." % str(attack.get("target_name", "")))
	for attack in to_remove:
		balloon_attacks.erase(attack)

func _check_phase() -> void:
	if finished:
		return
	if not player.alive:
		_finish("sunk")
		return
	if player.pos.distance_to(turnaround) <= NAV_REACHED_RADIUS:
		objective_reached = true
	if objective_type in ["reach_point", "break_blockade"] and objective_reached:
		objective_met = true
		if alive_enemies().is_empty():
			combat_won = true
			phase = "returning"
			player.target = null
			_add_log("به نقطهٔ هدف رسیدید. به بندر بازگردید.")
			return
	match phase:
		"outbound":
			var dist_turn := player.pos.distance_to(turnaround)
			# اگر همه دشمنان موج فعلی از بین رفتند و موج بعدی هست، فرصت بین موج‌ها.
			if alive_enemies().is_empty() and current_wave + 1 < wave_count:
				if phase != "between_waves":
					phase = "between_waves"
					between_waves = true
					between_wave_repair_available = true
					wave_break_left = 8.0
					wave_transition_left = wave_break_left
					_add_log("موج %d تمام شد. فرصت تعمیر و بارگیری." % (current_wave + 1))
				return
			var detect_radius := ENEMY_DETECT_RADIUS
			if state != null and state.harbor != null:
				detect_radius = int(round(float(detect_radius) * float(GameData.building_effect("lookout", state.harbor.building_level("lookout")).get("detection_mult", 1.0))))
			if dist_turn <= ENGAGE_RADIUS or nearest_alive_enemy_distance() <= float(detect_radius):
				phase = "combat"
				_add_log("دشمن مشاهده شد! خدمه آماده شلیک شدند.")
				if player.target == null or not player.target.alive:
					select_nearest_target()
		"combat":
			if player.target == null or not player.target.alive:
				select_nearest_target()
			for t in traders:
				if not t.alive and objective_type in ["escort", "rescue_ship"]:
					objective_failed = true
			if alive_enemies().is_empty():
				if current_wave + 1 < wave_count:
					if phase != "between_waves":
						phase = "between_waves"
						between_waves = true
						between_wave_repair_available = true
						wave_break_left = 8.0
						wave_transition_left = wave_break_left
						_add_log("موج %d تمام شد. فرصت تعمیر و بارگیری." % (current_wave + 1))
					return
				# ارزیابی هدف مأموریت
				var traders_alive := true
				for t in traders:
					if not t.alive:
						traders_alive = false
				match objective_type:
					"escort", "rescue_ship":
						objective_met = traders_alive
					"break_blockade", "sink_all":
						objective_met = true
					"reach_point":
						objective_met = objective_reached
					"escape_with_cargo":
						objective_met = true
					_:
						objective_met = true
				if not objective_met:
					objective_failed = true
					combat_won = false
				else:
					combat_won = true
				phase = "returning"
				player.target = null
				_add_log("همه دشمنان از بین رفتند. به بندر بازگردید.")
			elif player.pos.distance_to(turnaround) > FLEE_RADIUS:
				# بازیکن از منطقه نبرد دور شد: مأموریت بدون پیروزی تمام می‌شود.
				combat_won = false
				phase = "returning"
				player.target = null
				_add_log("از میدان نبرد دور شدید. به بندر بازگردید.")
		"returning":
			if player.pos.distance_to(route_origin) <= ARRIVE_RADIUS:
				_finish("victory" if combat_won else "retreat")


func _finish(p_outcome: String) -> void:
	if finished:
		return
	finished = true
	outcome = p_outcome
	var sunk_enemies := []
	var remaining_enemies := []
	var captured_ships := []
	trader_loot.clear()
	if state != null:
		if p_outcome == "victory" and player != null:
			state.apply_crew_experience(player.id, 100.0)
		for t in traders:
			if t.surrendered or t.captured:
				if not state.is_trader_looted(str(t.def_key)):
					var r := state.loot_trader("", t)
					if bool(r.get("looted", false)):
						trader_loot.append({"trader": str(t.def_key), "cargo": r.get("cargo", {}).duplicate()})
	for e in enemies:
		if e.sunk:
			sunk_enemies.append(e.def_key)
		elif e.captured:
			captured_ships.append(e.id)
		elif e.alive:
			remaining_enemies.append(e.def_key)
	result = {
		"mission_id": mission_key,
		"objective_type": objective_type,
		"objective_met": objective_met,
		"objective_failed": objective_failed,
		"objective_reached": objective_reached,
		"outcome": outcome,
		"combat_won": combat_won,
		"elapsed_seconds_game": elapsed_game_seconds,
		"elapsed_minutes": elapsed_game_seconds / 60.0,
		"storm": storm_experienced,
		"long_rowing": Consumption.is_long_rowing(rowing_game_seconds / 60.0),
		"rowing_minutes": rowing_game_seconds / 60.0,
		"enemies_sunk": sunk_enemies,
		"enemies_remaining": remaining_enemies,
		"captured_ships": captured_ships,
		"captured_ship_count": captured_ships.size(),
		"trader_loot": trader_loot.duplicate(true),
		"end_components": player.snapshot_components(),
		"weather_final": weather.weather_key,
		"shots_fired": shots_fired_total,
		"player_shots": player_shots,
		"player_hits": player_hits,
		"enemy_shots": enemy_shots,
		"enemy_hits": enemy_hits,
		"collisions": collisions_total,
	}
	voyage_finished.emit(result)
