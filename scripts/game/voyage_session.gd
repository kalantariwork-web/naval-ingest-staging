class_name VoyageSession
extends RefCounted
## یک سفر کامل: حرکت از بندر، نبرد با دشمنان در منطقه نبرد، بازگشت به بندر.
## ثانیه واقعی: حرکت، بارگذاری سلاح‌ها و آتش‌سوزی.
## ثانیه بازی (واقعی × TIME_SCALE): ساعت سفر، تغییر باد و آب‌وهوا و محاسبه مصرف.

## هنگام پایان سفر (پیروزی، غرق شدن یا بازگشت) با نتیجه سفر صدا زده می‌شود.
signal voyage_finished(result: Dictionary)
## هنگام هر شلیک (اصابت یا خطا) با اطلاعات کامل شلیک؛ صحنه دریایی با آن تیر/گلوله را نمایش می‌دهد.
signal shot_fired(info: Dictionary)

const TIME_SCALE := 6.0
const ENGAGE_RADIUS := 300.0
const ENEMY_DETECT_RADIUS := 420.0
const FLEE_RADIUS := 650.0
const FLEE_ENEMY_DISTANCE := 500.0
const ARRIVE_RADIUS := 45.0
const ENEMY_SPAWN_OFFSETS := [Vector2(0.0, 35.0), Vector2(-35.0, -45.0), Vector2(40.0, -60.0)]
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
	obstacles = WorldLayout.obstacles(turnaround)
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
	_add_log("سفر آغاز شد: %s" % str(mission["name_fa"]))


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
	for i in ships.size():
		for j in range(i + 1, ships.size()):
			var a: ShipSim = ships[i]
			var b: ShipSim = ships[j]
			var delta := b.pos - a.pos
			var d := delta.length()
			var min_d := a.collision_radius() + b.collision_radius()
			if d >= min_d:
				continue
			var n := delta / d if d > 0.001 else Vector2(1.0, 0.0)
			var push := (min_d - d) * 0.5
			a.pos -= n * push
			b.pos += n * push
			# سرعت نزدیک‌شدن دو کشتی در راستای خط برخورد
			var va := Vector2(cos(a.heading), sin(a.heading)) * a.speed_kn
			var vb := Vector2(cos(b.heading), sin(b.heading)) * b.speed_kn
			var closing := absf((va - vb).dot(n))
			if closing > ShipSim.COLLISION_MIN_KNOTS:
				var keep := ShipSim.COLLISION_SPEED_KEEP + 0.35
				a.speed_kn *= keep
				b.speed_kn *= keep
			if closing > ShipSim.COLLISION_MIN_KNOTS and a.collision_cooldown <= 0.0 and b.collision_cooldown <= 0.0:
				var dmg := clampf(closing * ShipSim.COLLISION_DAMAGE_PER_KNOT, ShipSim.COLLISION_DAMAGE_MIN, ShipSim.COLLISION_DAMAGE_MAX)
				# دژکوب: نوک کشتی اگر مستقیم از جلو بزند آسیب کامل می‌زند؛ از پهلو یا ناموفق خیلی کمتر.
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
	weather.update(game_dt)
	if weather.weather_key == "storm":
		storm_experienced = true

	if player.alive:
		player.update_movement(dt_real, weather.wind_dir, weather.wind_strength, weather.weather_key, _edge_adjusted_turn(player, player_turn_input))
		_resolve_collisions(player, dt_real)
		_keep_in_map(player)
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
			e.retreat_cooldown = maxf(0.0, e.retreat_cooldown - dt_real)
			var was_retreat := e.ai_state == "retreat"
			# هدف دشمن کشتی بازیکن است؛ بدون این خط دشمن هیچ‌وقت شلیک نمی‌کرد.
			e.target = player if player.alive else null
			var d := EnemyAI.decide(e, player, weather.wind_dir, weather.wind_strength, weather.weather_key)
			e.ai_state = str(d["state"])
			e.ai_retreating = bool(d["retreating"])
			e.sail_deployed = bool(d["sail"])
			e.rowing = bool(d["row"])
			e.update_movement(dt_real, weather.wind_dir, weather.wind_strength, weather.weather_key, float(d["turn"]))
			_resolve_collisions(e, dt_real)
			if e.alive:
				if e.ai_state == "retreat":
					if not was_retreat:
						_add_log("«%s» در حال عقب‌نشینی است!" % e.name_fa)
					e.retreat_elapsed += dt_real
					if e.retreat_elapsed >= RETREAT_MAX_SECONDS:
						e.ai_retreating = false
						e.retreat_elapsed = 0.0
						e.retreat_cooldown = RETREAT_COOLDOWN_SECONDS
						e.ai_state = "fire" if e.pos.distance_to(player.pos) <= float(e.weapons[0]["range"]) else "chase"
						_add_log("«%s» نتوانست فرار کند و دوباره به نبرد برگشت." % e.name_fa)
				else:
					e.retreat_elapsed = 0.0
			_tick_burns(e, dt_real)
			_tick_weapons(e, dt_real)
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
	var events := sim.tick_burn(dt_real)
	for ev in events:
		if bool(ev["sunk"]):
			_add_log("آتش، «%s» را غرق کرد!" % sim.name_fa)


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
	for e in enemies:
		if e.sunk:
			sunk_enemies.append(e.def_key)
		elif e.alive:
			remaining_enemies.append(e.def_key)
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
		"enemies_remaining": remaining_enemies,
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
