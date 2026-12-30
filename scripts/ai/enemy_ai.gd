class_name EnemyAI
extends RefCounted
## هوش مصنوعی پایه دشمن: تعقیب، شلیک در برد، عقب‌نشینی.

const RETREAT_ENTER_RATIO := 0.20
const RETREAT_EXIT_RATIO := 0.30
const APPROACH_RATIO := 0.75
const CIRCLE_OFFSET_DEG := 35.0


## تصمیم یک قدم AI. خروجی: state ("chase" / "fire" / "retreat" / "idle")، turn (-۱ تا +۱)، sail، row.
static func decide(sim: ShipSim, target: ShipSim, _wind_dir: float, wind_strength: float, _weather_key: String) -> Dictionary:
	var out := {"state": "idle", "turn": 0.0, "sail": false, "row": false, "retreating": sim.ai_retreating if sim != null else false}
	if sim == null or not sim.alive or target == null or not target.alive:
		return out
	var weapon_range := 120.0
	if sim.weapons.size() > 0:
		weapon_range = float(sim.weapons[0]["range"])
	var to_target: Vector2 = target.pos - sim.pos
	var dist: float = to_target.length()
	var hull := sim.hull_ratio()
	var retreating := sim.ai_retreating
	if retreating:
		if hull >= RETREAT_EXIT_RATIO and dist > weapon_range * 1.5:
			retreating = false
	elif hull < RETREAT_ENTER_RATIO and sim.retreat_cooldown <= 0.0:
		retreating = true
	out["retreating"] = retreating
	var desired := 0.0
	if retreating:
		out["state"] = "retreat"
		desired = atan2(-to_target.y, -to_target.x)
	elif dist <= weapon_range:
		out["state"] = "fire"
		if dist > weapon_range * APPROACH_RATIO:
			desired = atan2(to_target.y, to_target.x)
		else:
			desired = atan2(to_target.y, to_target.x) + deg_to_rad(CIRCLE_OFFSET_DEG)
	else:
		out["state"] = "chase"
		desired = atan2(to_target.y, to_target.x)
	var diff := wrapf(desired - sim.heading, -PI, PI)
	out["turn"] = clampf(diff / deg_to_rad(20.0), -1.0, 1.0)
	out["sail"] = true
	out["row"] = WindModel.is_weak_wind(wind_strength) or retreating
	return out
