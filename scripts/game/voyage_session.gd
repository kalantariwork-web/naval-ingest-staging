class_name VoyageSession
extends RefCounted
## یک سفر کامل: حرکت از بندر، نبرد با دشمنان در منطقه نبرد، بازگشت به بندر.
## ثانیه واقعی: حرکت، بارگذاری سلاح‌ها و آتش‌سوزی.
## ثانیه بازی (واقعی × TIME_SCALE): ساعت سفر، تغییر باد و آب‌وهوا و محاسبه مصرف.

const TIME_SCALE := 6.0
const ENGAGE_RADIUS := 300.0
const ENEMY_DETECT_RADIUS := 420.0
const FLEE_RADIUS := 650.0
const FLEE_ENEMY_DISTANCE := 500.0
const ARRIVE_RADIUS := 45.0
const ENEMY_SPAWN_OFFSETS := [Vector2(0.0, 35.0), Vector2(-35.0, -45.0), Vector2(40.0, -60.0)]
const MAX_LOG_LINES := 8

var mission_key := ""
var mission: Dictionary = {}
var player: ShipSim = null
var enemies: Array[ShipSim] = []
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
var outcome := ""
var result: Dictionary = {}
var player_turn_input := 0.0
var log_lines: Array[String] = []
var shots_fired_total := 0
var supplies_loaded := {"food": 0, "water": 0}


## seed_value >= 0 برای تست‌های تکرارپذیر.
func start(p_mission_key: String, state: GameState, ship_id: String, seed_value: int = -1) -> void:
	mission_key = p_mission_key
	mission = GameData.MISSIONS[mission_key]
	rng = RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var ship: Dictionary = state.ships[ship_id]
	player = ShipSim.create_player(str(ship["class"]), ship["components"], ship_id, float(ship.get("upgrade", 1.0)))
	player.team = 0
	player.pos = route_origin
	player.heading = 0.0
	supplies_loaded = {
		"food": int((ship.get("load", {}) as Dictionary).get("food", 0)),
		"water": int((ship.get("load", {}) as Dictionary).get("water", 0)),
	}
	turnaround = Vector2(float(mission["distance"]), 0.0)
	weather = WeatherModel.new(str(mission["weather"]), deg_to_rad(float(mission["wind_dir_deg"])), rng)
	enemies.clear()
	var i := 0
	for ekey in mission["enemies"]:
		var e := ShipSim.create_enemy(str(ekey))
		e.pos = turnaround + ENEMY_SPAWN_OFFSETS[i % ENEMY_SPAWN_OFFSETS.size()]
		e.heading = PI
		enemies.append(e)
		i += 1
	phase = "outbound"
	finished = false
	outcome = ""
	result = {}
	elapsed_game_seconds = 0.0
	rowing_game_seconds = 0.0
	combat_won = false
	storm_experienced = weather.weather_key == "storm"
	_add_log("سفر آغاز شد: %s" % str(mission["name_fa"]))


func alive_enemies() -> Array:
	var out := []
	for e in enemies:
		if e.alive:
			out.append(e)
	return out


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


## به‌روزرسانی سفر با زمان واقعی (ثانیه).
func update(dt_real: float) -> void:
	if finished or dt_real <= 0.0:
		return
	var game_dt := dt_real * TIME_SCALE
	elapsed_game_seconds += game_dt
	weather.update(game_dt)
	if weather.weather_key == "storm":
		storm_experienced = true

	if player.alive:
		player.update_movement(dt_real, weather.wind_dir, weather.wind_strength, weather.weather_key, player_turn_input)
		if player.rowing:
			rowing_game_seconds += game_dt
		_tick_burns(player, dt_real)
		_tick_weapons(player, dt_real)
	_check_phase()
	if finished:
		return

	if phase == "combat":
		for e in enemies:
			if not e.alive:
				continue
			var d := EnemyAI.decide(e, player, weather.wind_dir, weather.wind_strength, weather.weather_key)
			e.ai_state = str(d["state"])
			e.ai_retreating = bool(d["retreating"])
			e.sail_deployed = bool(d["sail"])
			e.rowing = bool(d["row"])
			e.update_movement(dt_real, weather.wind_dir, weather.wind_strength, weather.weather_key, float(d["turn"]))
			_tick_burns(e, dt_real)
			_tick_weapons(e, dt_real)
		_check_phase()


func _tick_burns(sim: ShipSim, dt_real: float) -> void:
	var events := sim.tick_burn(dt_real)
	for ev in events:
		if bool(ev["sunk"]):
			_add_log("آتش، «%s» را غرق کرد!" % sim.name_fa)


func _tick_weapons(sim: ShipSim, dt_real: float) -> void:
	var allow_fire := true
	if not sim.is_player:
		allow_fire = phase == "combat" and sim.ai_state != "idle"
	var shots := sim.tick_weapons(dt_real, weather.weather_key, rng, allow_fire)
	for s in shots:
		shots_fired_total += 1
		_add_shot_log(s)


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


func _add_log(line: String) -> void:
	log_lines.append(line)
	while log_lines.size() > MAX_LOG_LINES:
		log_lines.pop_front()


func _check_phase() -> void:
	if finished:
		return
	if not player.alive:
		_finish("sunk")
		return
	match phase:
		"outbound":
			var dist_turn := player.pos.distance_to(turnaround)
			if dist_turn <= ENGAGE_RADIUS or nearest_alive_enemy_distance() <= ENEMY_DETECT_RADIUS:
				phase = "combat"
				_add_log("دشمن مشاهده شد! خدمه آماده شلیک شدند.")
				if player.target == null or not player.target.alive:
					select_nearest_target()
		"combat":
			if player.target == null or not player.target.alive:
				select_nearest_target()
			if alive_enemies().is_empty():
				combat_won = true
				phase = "returning"
				player.target = null
				_add_log("همه دشمنان از بین رفتند. به بندر بازگردید.")
			elif player.pos.distance_to(turnaround) > FLEE_RADIUS and nearest_alive_enemy_distance() > FLEE_ENEMY_DISTANCE:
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
	for e in enemies:
		if e.sunk:
			sunk_enemies.append(e.def_key)
	result = {
		"mission_id": mission_key,
		"outcome": outcome,
		"combat_won": combat_won,
		"elapsed_seconds_game": elapsed_game_seconds,
		"elapsed_minutes": elapsed_game_seconds / 60.0,
		"storm": storm_experienced,
		"long_rowing": Consumption.is_long_rowing(rowing_game_seconds / 60.0),
		"rowing_minutes": rowing_game_seconds / 60.0,
		"enemies_sunk": sunk_enemies,
		"end_components": player.snapshot_components(),
		"weather_final": weather.weather_key,
		"shots_fired": shots_fired_total,
	}
