extends NavTestCase
## مرحلهٔ ۲: تست/ابزار بالانس ناوگان. نبرد ساده بین هر جفت کشتی بازیکن.

const TIME_STEP := 0.5
const MAX_TIME := 240.0
const START_DIST := 300.0


func _ship(id: String) -> Dictionary:
	return GameData.SHIPS[id]


func _armor_reduction(armor_key: String) -> float:
	return float(GameData.ARMOR_TYPES.get(armor_key, {}).get("reduction", 0.0))


func _primary_weapon(def: Dictionary) -> Dictionary:
	var ws: Array = def.get("weapons", [])
	if ws.is_empty():
		return {}
	return GameData.WEAPONS[str(ws[0])]


func _effective_speed(def: Dictionary) -> float:
	return float(def.get("speed_kn", 0.0)) * float(def.get("equipment_speed_mult", 1.0))


func _simulate(a_id: String, b_id: String) -> Dictionary:
	var da := _ship(a_id)
	var db := _ship(b_id)
	var hp_a := float(da.get("health_hp", da.get("hull_hp", 1.0)))
	var hp_b := float(db.get("health_hp", db.get("hull_hp", 1.0)))
	var red_a := _armor_reduction(str(da.get("armor", "wood")))
	var red_b := _armor_reduction(str(db.get("armor", "wood")))
	var wa := _primary_weapon(da)
	var wb := _primary_weapon(db)
	var range_a := float(wa.get("range", 0.0)) if not wa.is_empty() else 0.0
	var range_b := float(wb.get("range", 0.0)) if not wb.is_empty() else 0.0
	var reload_a := float(wa.get("reload", 999.0)) if not wa.is_empty() else 999.0
	var reload_b := float(wb.get("reload", 999.0)) if not wb.is_empty() else 999.0
	var dmg_a := float(wa.get("damage", 0.0)) * float(wa.get("salvo", wa.get("salvo_count", 1))) if not wa.is_empty() else 0.0
	var dmg_b := float(wb.get("damage", 0.0)) * float(wb.get("salvo", wb.get("salvo_count", 1))) if not wb.is_empty() else 0.0
	var acc_a := float(wa.get("accuracy", wa.get("accuracy_mult", 1.0))) if not wa.is_empty() else 0.0
	var acc_b := float(wb.get("accuracy", wb.get("accuracy_mult", 1.0))) if not wb.is_empty() else 0.0
	var ram_a := bool(da.has("ram_damage"))
	var ram_b := bool(db.has("ram_damage"))
	var ram_dmg_a := float(da.get("ram_damage", 0.0))
	var ram_dmg_b := float(db.get("ram_damage", 0.0))
	var ram_side_a := float(da.get("ram_side_mult", 0.15))
	var ram_side_b := float(db.get("ram_side_mult", 0.15))
	var speed_a := _effective_speed(da)
	var speed_b := _effective_speed(db)
	var cr_a := float(da.get("collision_radius", 10.0))
	var cr_b := float(db.get("collision_radius", 10.0))

	var dist := START_DIST
	var cd_a := 0.0
	var cd_b := 0.0
	var t := 0.0
	var ram_cd_a := 0.0
	var ram_cd_b := 0.0
	var winner := ""
	while t < MAX_TIME:
		if hp_a <= 0.0 or hp_b <= 0.0:
			break
		# closing
		dist -= (speed_a + speed_b) * 0.514 * TIME_STEP
		if dist < 0.0:
			dist = 0.0
		cd_a = max(0.0, cd_a - TIME_STEP)
		cd_b = max(0.0, cd_b - TIME_STEP)
		ram_cd_a = max(0.0, ram_cd_a - TIME_STEP)
		ram_cd_b = max(0.0, ram_cd_b - TIME_STEP)
		# ram collision
		if dist <= cr_a + cr_b:
			if ram_a and ram_cd_a <= 0.0:
				var d := ram_dmg_a
				hp_b -= d * (1.0 - red_b)
				hp_a -= float(da.get("ram_self_damage", 0.0))
				ram_cd_a = 6.0
				dist = cr_a + cr_b + 20.0
			if ram_b and ram_cd_b <= 0.0:
				var d2 := ram_dmg_b
				hp_a -= d2 * (1.0 - red_a)
				hp_b -= float(db.get("ram_self_damage", 0.0))
				ram_cd_b = 6.0
				dist = cr_a + cr_b + 20.0
		# weapons
		if not wa.is_empty() and cd_a <= 0.0 and dist <= range_a:
			var is_area_a := str(wa.get("damage_type", "")) == "area"
			var dodge_b := 1.0 if (is_area_a or not ram_b) else 0.6
			hp_b -= dmg_a * acc_a * dodge_b * (1.0 - red_b)
			cd_a = reload_a
		if not wb.is_empty() and cd_b <= 0.0 and dist <= range_b:
			var is_area_b := str(wb.get("damage_type", "")) == "area"
			var dodge_a := 1.0 if (is_area_b or not ram_a) else 0.6
			hp_a -= dmg_b * acc_b * dodge_a * (1.0 - red_a)
			cd_b = reload_b
		t += TIME_STEP
	if hp_a <= 0.0 and hp_b <= 0.0:
		winner = "draw"
	elif hp_a <= 0.0:
		winner = b_id
	elif hp_b <= 0.0:
		winner = a_id
	else:
		winner = "timeout"
	var rem: float = hp_a if winner == a_id else (hp_b if winner == b_id else max(hp_a, hp_b))
	return {"a": a_id, "b": b_id, "winner": winner, "time": t, "remaining_hp": rem, "hp_a": hp_a, "hp_b": hp_b}


func execute() -> void:
	var rows: Array = []
	var wins: Dictionary = {}
	for id in GameData.SHIP_ORDER:
		wins[id] = 0
	var draws := 0
	var timeouts := 0
	for i in GameData.SHIP_ORDER.size():
		for j in range(i + 1, GameData.SHIP_ORDER.size()):
			var a_id: String = GameData.SHIP_ORDER[i]
			var b_id: String = GameData.SHIP_ORDER[j]
			var r := _simulate(a_id, b_id)
			rows.append(r)
			if r["winner"] == a_id:
				wins[a_id] += 1
			elif r["winner"] == b_id:
				wins[b_id] += 1
			elif r["winner"] == "draw":
				draws += 1
			else:
				timeouts += 1
	print("===== BALANCE TABLE (Stage 3) =====")
	for r in rows:
		print("%s vs %s -> %s | time=%.1fs | remaining_hp=%.0f (hp_a=%.0f hp_b=%.0f)" % [r["a"], r["b"], r["winner"], r["time"], r["remaining_hp"], r["hp_a"], r["hp_b"]])
	print("Wins:", wins)
	print("Draws:", draws, "Timeouts:", timeouts)
	# assertions: every battle terminates
	for r in rows:
		check(r["time"] < MAX_TIME or r["winner"] != "timeout", "نبرد %s vs %s به پایان رسید" % [r["a"], r["b"]])
	# هیچ کشتی غیر از بخار همه را نبرد (بخار قوی‌ترین است)
	for id in GameData.SHIP_ORDER:
		if id == "ship_steamboat":
			continue
		check(int(wins[id]) < GameData.SHIP_ORDER.size() - 1, "%s همه را نبرد" % id)
	# بخار (قوی‌ترین) اکثر نبردها را می‌برد
	check(int(wins["ship_steamboat"]) >= 3, "بخار اکثر نبردها را می‌برد")
	# نتیجهٔ نردبانی: قوی‌تر از ضعیف‌تر می‌برد
	check(int(wins["ship_steamboat"]) >= int(wins["ship_ballista"]), "بخار ≥ بالستیک")
	check(int(wins["ship_ballista"]) >= int(wins["ship_catapult"]), "بالستیک ≥ منجنیق")
	check(int(wins["ship_catapult"]) >= int(wins["ship_rocketship"]), "منجنیق ≥ راکتی")
