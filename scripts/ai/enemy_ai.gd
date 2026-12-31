class_name EnemyAI
extends RefCounted
## هوش مصنوعی دشمن: حالت‌ها، تعقیب، شلیک، عقب‌نشینی، فرار، حمله از پهلو، تصرف، آتش.

const RETREAT_ENTER_RATIO := 0.20
const RETREAT_EXIT_RATIO := 0.30
const APPROACH_RATIO := 0.75
const CIRCLE_OFFSET_DEG := 35.0
const BOARDING_RANGE := 30.0

const STATE_PATROL := "patrol"
const STATE_IDLE := "idle"
const STATE_DETECT := "detect"
const STATE_APPROACH := "approach"
const STATE_ATTACK := "attack"
const STATE_RETREAT := "retreat"
const STATE_ESCAPE := "escape"
const STATE_PURSUIT := "pursuit"
const STATE_FLANK := "flank"
const STATE_DEFEND := "defend"
const STATE_BOARDING := "boarding"
const STATE_BURNING := "burning"
const STATE_DISABLED := "disabled"
const STATE_SURRENDER := "surrender"

static func role(sim: ShipSim) -> String:
	if sim == null:
		return ""
	return GameData.enemy_role(str(sim.ship_class if sim.ship_class != "" else sim.def_key))

static func _enemy_type(sim: ShipSim) -> String:
	if sim == null:
		return ""
	return str(sim.ship_class if sim.ship_class != "" else sim.def_key)

static func decide(sim: ShipSim, target: ShipSim, _wind_dir: float, wind_strength: float, _weather_key: String, caravan: ShipSim = null) -> Dictionary:
	var out := {
		"state": STATE_IDLE, "turn": 0.0, "sail": false, "row": false,
		"retreating": sim.ai_retreating if sim != null else false,
	}
	if sim == null:
		return out
	if not sim.alive:
		out["state"] = STATE_DISABLED
		return out
	if sim.fire_active:
		out["state"] = STATE_BURNING
	if target == null or not target.alive:
		out["state"] = STATE_IDLE
		out["sail"] = true
		out["row"] = WindModel.is_weak_wind(wind_strength)
		return out
	# ضد گیر افتادن: چند ثانیه دور زدن (در حالت عقب‌نشینی فعال نمی‌شود).
	if float(sim.get("ai_escape_timer")) > 0.0 and not bool(sim.ai_retreating):
		out["state"] = STATE_FLANK
		out["turn"] = float(sim.get("ai_escape_turn"))
		out["sail"] = true
		out["row"] = WindModel.is_weak_wind(wind_strength)
		return out
	var weapon_range := 120.0
	if sim.weapons.size() > 0:
		weapon_range = float(sim.weapons[0]["range"])
	var to_target: Vector2 = target.pos - sim.pos
	var dist: float = to_target.length()
	var hull := sim.hull_ratio()
	var etype := _enemy_type(sim)
	var retreating := sim.ai_retreating
	# شش نقش تازه مرحلهٔ ۶
	if etype in ["chaser", "sniper", "protector", "ambusher", "rammer", "fugitive"]:
		var desired_role := 0.0
		if etype == "ambusher" and dist > 180.0:
			out["state"] = STATE_PATROL
			desired_role = sim.heading
		elif etype == "sniper":
			if dist <= weapon_range * 0.6:
				out["state"] = STATE_RETREAT
				desired_role = atan2(-to_target.y, -to_target.x)
			elif dist <= weapon_range:
				out["state"] = STATE_ATTACK
				desired_role = atan2(to_target.y, to_target.x)
			else:
				out["state"] = STATE_APPROACH
				desired_role = atan2(to_target.y, to_target.x)
		elif etype == "protector":
			var focus := target
			if caravan != null and caravan.alive:
				focus = caravan
			var to_focus: Vector2 = focus.pos - sim.pos
			var dfocus: float = to_focus.length()
			if dfocus <= 90.0:
				out["state"] = STATE_DEFEND
				desired_role = atan2(to_focus.y, to_focus.x) + deg_to_rad(90.0)
			else:
				out["state"] = STATE_APPROACH
				desired_role = atan2(to_focus.y, to_focus.x)
		elif etype == "rammer":
			out["state"] = STATE_APPROACH if dist > weapon_range else STATE_ATTACK
			desired_role = atan2(to_target.y, to_target.x)
		elif etype == "fugitive":
			if hull < RETREAT_ENTER_RATIO or sim.ai_retreating:
				out["state"] = STATE_ESCAPE
				out["retreating"] = true
				desired_role = atan2(-to_target.y, -to_target.x)
			elif dist <= weapon_range:
				out["state"] = STATE_ATTACK
				desired_role = atan2(to_target.y, to_target.x)
			else:
				out["state"] = STATE_PURSUIT
				desired_role = atan2(to_target.y, to_target.x)
		else:
			if dist <= weapon_range:
				out["state"] = STATE_ATTACK
			else:
				out["state"] = STATE_PURSUIT
			desired_role = atan2(to_target.y, to_target.x)
		var diff_role := wrapf(desired_role - sim.heading, -PI, PI)
		out["turn"] = clampf(diff_role / deg_to_rad(20.0), -1.0, 1.0)
		out["sail"] = true
		out["row"] = WindModel.is_weak_wind(wind_strength) or retreating
		return out
	# اگر دشمن کشتی بسیار قوی‌تری ببیند، فرار می‌کند و نزدیک نمی‌شود.
	var _sim_hull := float(sim.comp_max.get("hull", 0.0))
	var _target_hull := float(target.comp_max.get("hull", 0.0)) if target != null else 0.0
	# قاعده فرار: فقط کشتی‌های سبک (قایق تندرو و کشتی آتش‌زا) فرار کامل می‌کنند.
	# بقیه (کماندار، تصرف‌کننده، سنگین، منجنیق، فرمانده) در صورت ضعف، عقب‌نشینی تاکتیکی می‌کنند، نه فرار.
	if _sim_hull > 0.0 and _target_hull > _sim_hull * 2.0 and etype in ["fast_rowboat", "fire_ship"]:
		retreating = true
	# تسلیم در سلامتی بسیار کم (فرمانده تسلیم نمی‌شود).
	if hull < 0.08 and etype != "commander_ship":
		out["state"] = STATE_SURRENDER
		out["retreating"] = true
		out["sail"] = false
		out["row"] = false
		return out
	if retreating:
		if sim.retreat_cooldown > 0.0 or (hull >= RETREAT_EXIT_RATIO and dist > weapon_range * 1.5):
			retreating = false
	elif hull < RETREAT_ENTER_RATIO and sim.retreat_cooldown <= 0.0:
		retreating = true
	out["retreating"] = retreating
	var desired := 0.0
	# حفظ فاصلهٔ ایمن: دشمن‌های عادی از برخورد با بازیکن دوری کنند.
	var min_safe := sim.collision_radius() + (target.collision_radius() if target != null else 0.0) + 18.0
	if dist < min_safe and etype not in ["fire_ship", "boarder_ship"]:
		desired = atan2(-to_target.y, -to_target.x)
		out["state"] = STATE_RETREAT
	elif retreating:
		# سبک‌ها فرار می‌کنند؛ سنگین‌ها عقب‌نشینی تاکتیکی.
		if etype in ["fast_rowboat", "fire_ship"]:
			out["state"] = STATE_ESCAPE
		else:
			out["state"] = STATE_RETREAT
		desired = atan2(-to_target.y, -to_target.x)
	elif sim.fire_active:
		out["state"] = STATE_BURNING
		desired = atan2(-to_target.y, -to_target.x)
	elif dist <= BOARDING_RANGE and etype == "boarder_ship":
		out["state"] = STATE_BOARDING
		desired = atan2(to_target.y, to_target.x)
	elif etype == "fire_ship":
		# پیش‌بینی مسیر برخورد.
		out["state"] = STATE_APPROACH
		desired = atan2(to_target.y, to_target.x)
	elif etype == "heavy_catapult":
		if dist <= weapon_range:
			out["state"] = STATE_ATTACK
			if dist < weapon_range * 0.6:
				desired = atan2(to_target.y, to_target.x) + deg_to_rad(180.0)
			else:
				desired = atan2(to_target.y, to_target.x)
		else:
			out["state"] = STATE_APPROACH
			desired = atan2(to_target.y, to_target.x)
	elif etype in ["heavy_pirate", "commander_ship", "heavy_catapult"]:
		if dist <= weapon_range:
			out["state"] = STATE_ATTACK
			desired = atan2(to_target.y, to_target.x)
		else:
			out["state"] = STATE_PURSUIT
			desired = atan2(to_target.y, to_target.x)
	else:
		if dist <= weapon_range:
			# حمله از پهلو برای سبک‌ها.
			if etype == "fast_rowboat" and dist < weapon_range * APPROACH_RATIO:
				out["state"] = STATE_FLANK
				desired = atan2(to_target.y, to_target.x) + deg_to_rad(CIRCLE_OFFSET_DEG)
			else:
				out["state"] = STATE_ATTACK
				desired = atan2(to_target.y, to_target.x)
		else:
			out["state"] = STATE_PURSUIT
			desired = atan2(to_target.y, to_target.x)
	# تشخیص هدف در فاصلهٔ دور.
	if out["state"] == STATE_IDLE:
		out["state"] = STATE_DETECT if dist <= weapon_range * 2.0 else STATE_PATROL
	var diff := wrapf(desired - sim.heading, -PI, PI)
	out["turn"] = clampf(diff / deg_to_rad(20.0), -1.0, 1.0)
	out["sail"] = true
	out["row"] = WindModel.is_weak_wind(wind_strength) or retreating
	return out