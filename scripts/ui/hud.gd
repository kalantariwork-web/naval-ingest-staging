extends "res://scripts/ui/hud_base.gd"

func _process(_delta: float) -> void:
	if session == null or _root == null:
		return
	var turn := 0.0
	var throttle := 1.0
	if not is_modal_open():
		if _joystick != null:
			turn = float(_joystick.value)
			var ay := float((_joystick.axis as Vector2).y)
			if ay < -0.12:
				if session.player != null and session.player.alive:
					session.player.set_sail_hoist(clampf(-(ay + 0.12) / 0.88, 0.0, 1.0))
				throttle = 1.0
			elif ay > 0.12:
				throttle = -clampf((ay - 0.12) / 0.88, 0.0, 1.0)
			else:
				throttle = 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			turn = -1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			turn = 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			if session.player != null and session.player.alive:
				session.player.set_sail_hoist(1.0)
			throttle = 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			throttle = -1.0
	else:
		throttle = 0.0 if session.paused else 1.0
	session.player_turn_input = turn
	if session.player != null and session.player.alive:
		session.player.throttle = throttle
	_refresh()
	_layout()
func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	if is_modal_open():
		if k.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
			if _modal_kind == "result":
				if sea != null:
					sea.confirm_voyage_end()
			else:
				_close_modal()
		return
	match k.physical_keycode:
		KEY_S:
			_toggle_sail()
		KEY_R:
			_toggle_row()
		KEY_T, KEY_TAB:
			_next_target()
		KEY_H:
			_open_help()
		KEY_C:
			_reset_camera()
		KEY_ENTER, KEY_KP_ENTER:
			if session != null and session.finished and sea != null:
				sea.confirm_voyage_end()

func _refresh() -> void:
	var sim: ShipSim = session.player
	_lbl_ship.text = "%s" % sim.name_fa
	_bar_hull.set_ratio(sim.hull_ratio())
	_bar_hull.set_fill_color(UiKit.ratio_color(sim.hull_ratio()))
	_lbl_hull.text = "%d / %d" % [int(round(float(sim.comp_hp.get("hull", 0.0)))), int(round(sim.max_component_hp("hull")))]
	for c in COMPACT_ORDER:
		var r := sim.component_ratio(str(c))
		var bar: UiBar = _comp_bars[c]
		bar.set_ratio(r)
		bar.set_fill_color(UiKit.ratio_color(r))
		var lbl: Label = _comp_labels[c]
		lbl.text = "%d / %d" % [int(round(float(sim.comp_hp.get(str(c), 0.0)))), int(round(sim.max_component_hp(str(c))))]
	var sail_pct := int(round(sim.sail_trim() * 100.0))
	if sim.speed_kn < -0.05:
		_lbl_speed.text = "سرعت: %.1f گره (عقب)  |  بادبان: %d٪  |  چرخش: %d درجه/ثانیه" % [absf(sim.speed_kn), sail_pct, int(round(sim.turn_rate_deg_per_sec()))]
	else:
		_lbl_speed.text = "سرعت: %.1f گره  |  بادبان: %d٪  |  چرخش: %d درجه/ثانیه" % [sim.speed_kn, sail_pct, int(round(sim.turn_rate_deg_per_sec()))]
	_lbl_clock.text = "زمان سفر: %.1f دقیقه" % (session.elapsed_game_seconds / 60.0)
	var left := session.estimated_supplies_left()
	_lbl_supplies.text = "آذوقه باقی‌مانده: غذا %d از %d  |  آب %d از %d" % [
		int(left["food"]), int(session.supplies_loaded.get("food", 0)),
		int(left["water"]), int(session.supplies_loaded.get("water", 0))]
	var cap := int(GameData.SHIPS.get(sim.ship_class, {}).get("crew_capacity", sim.crew))
	var loss_total := 0
	for k in sim.crew_casualties:
		loss_total += int(sim.crew_casualties[k])
	_lbl_crew.text = "خدمه: %d/%d  |  پاروزن %d  توپچی %d  سرباز %d  |  تلفات %d" % [
		sim.crew, cap, sim.oarsmen, sim.gunners, sim.marines, loss_total]
	var mission: Dictionary = session.mission
	_lbl_mission.text = "مأموریت: %s" % str(mission.get("name_fa", ""))
	_lbl_goal.text = "هدف: %s" % session.mission_goal_text()
	var phase_text := ""
	match session.phase:
		"outbound":
			phase_text = "حرکت به سوی منطقه نبرد"
		"combat":
			phase_text = "نبرد با دشمنان"
		"returning":
			phase_text = "بازگشت به بندر"
	if session.finished:
		phase_text = "سفر پایان یافت"
	_lbl_phase.text = "مرحله: %s" % phase_text
	if session.phase == "returning" and session.combat_won:
		_lbl_enemies.text = "همه دشمنان غرق شدند — به بندر برگرد"
	elif session.phase == "returning":
		_lbl_enemies.text = "بدون پیروزی — به بندر برگرد"
	else:
		_lbl_enemies.text = "دشمنان باقی‌مانده: %d از %d" % [session.enemies_remaining(), session.enemies_total()]
	_lbl_port_dist.text = "فاصله تا بندر: %d متر" % int(round(session.player.pos.distance_to(session.route_origin)))
	var wind_name := WindModel.wind_name_fa(sim.heading, session.weather.wind_dir, session.weather.wind_strength)
	var wind_factor := WindModel.wind_factor(sim.heading, session.weather.wind_dir, session.weather.wind_strength)
	_lbl_weather.text = "آب‌وهوا: %s  |  باد: %s %d٪" % [
		GameData.weather_name(session.weather.weather_key), wind_name, int(round(wind_factor * 100.0))]
	var wwarn := ""
	if session.weather != null and session.weather.has_method("warning"):
		wwarn = str(session.weather.warning())
	_lbl_weather_warning.text = wwarn
	var nav: Dictionary = session.nav_destination()
	var view_angle: float = sim.heading
	if sea != null and sea.has_method("cam_forward_angle"):
		view_angle = float(sea.cam_forward_angle())
	_lbl_nav_arrow.rotation = session.nav_arrow_rotation(view_angle)
	var nav_reached := bool(nav.get("reached", false))
	_lbl_nav_dest.text = "مقصد: %s" % str(nav.get("name_fa", ""))
	if nav_reached:
		_lbl_nav_dist.text = "رسیدی ✓"
		_lbl_nav_arrow.add_theme_color_override("font_color", UiKit.COL_GOOD)
	else:
		_lbl_nav_dist.text = "فاصله: %d متر" % int(round(float(nav.get("distance", 0.0))))
		_lbl_nav_arrow.add_theme_color_override("font_color", UiKit.COL_GOLD)
	var t: ShipSim = sim.target
	var max_range: float = session.player_max_range()
	if t != null and t.alive:
		var dist := sim.pos.distance_to(t.pos)
		_lbl_target.text = "%s" % t.name_fa
		_bar_target.visible = true
		_bar_target.set_ratio(t.hull_ratio())
		_bar_target.set_fill_color(UiKit.ratio_color(t.hull_ratio()))
		_lbl_target_range.text = "جان دشمن: %d / %d  |  فاصله: %d متر  |  برد سلاح‌ها: %d متر" % [
			int(round(float(t.comp_hp.get("hull", 0.0)))), int(round(t.max_component_hp("hull"))), int(round(dist)), int(round(max_range))]
		if dist <= max_range:
			var best_chance := 0.0
			var best_key := ""
			for w in sim.weapons:
				var c := HitCalc.final_chance(dist, float(w["range"]), session.weather.weather_key, t.speed_kn)
				if c > best_chance:
					best_chance = c
					best_key = str(w["name_fa"])
			_lbl_target_status.text = "در برد — خدمه خودکار شلیک می‌کنند (شانس اصابت %s: %d٪)" % [best_key, int(round(best_chance * 100.0))]
			_lbl_target_status.add_theme_color_override("font_color", UiKit.COL_GOOD)
		else:
			_lbl_target_status.text = "خارج از برد — به دشمن نزدیک‌تر شو (با جوی‌استیک بچرخ و جلو برو)"
			_lbl_target_status.add_theme_color_override("font_color", UiKit.COL_WARN)
		var extra := ""
		if t.burn_time_left > 0.0:
			extra += "  |  در آتش"
		if t.ai_state == "retreat":
			extra += "  |  در حال عقب‌نشینی"
		if t.ai_state == "chase":
			extra += "  |  در حال نزدیک شدن"
		_lbl_target_info.text = "سرعت دشمن: %.1f گره%s" % [t.speed_kn, extra]
	else:
		_bar_target.visible = false
		if session.phase == "combat":
			_lbl_target.text = "دشمنی باقی نمانده"
			_lbl_target_range.text = ""
			_lbl_target_status.text = "همه دشمنان غرق شدند — به بندر برگرد"
			_lbl_target_status.add_theme_color_override("font_color", UiKit.COL_GOOD)
			_lbl_target_info.text = ""
		elif session.phase == "outbound":
			_lbl_target.text = "هنوز هدفی انتخاب نشده"
			_lbl_target_range.text = "به سوی پرچم قرمز انتهای مسیر برو تا دشمن پیدا شود."
			_lbl_target_status.text = "چرخش با جوی‌استیک (A/D) — بادبان با دکمه بادبان"
			_lbl_target_status.add_theme_color_override("font_color", UiKit.COL_DIM)
			_lbl_target_info.text = ""
		else:
			_lbl_target.text = "در حال بازگشت به بندر"
			_lbl_target_range.text = "به سوی اسکله بندر برو"
			_lbl_target_status.text = ""
			_lbl_target_info.text = ""
	var aimed: ShipSim = null
	if sea != null and sea.has_method("aim_dir_2d") and not session.finished:
		aimed = session.aim_target(Vector2(sea.aim_dir_2d()))
	if aimed != null:
		_set_reticle_locked(true)
		_set_reticle_color(UiKit.COL_GOLD)
		var ad := sim.pos.distance_to(aimed.pos)
		var in_range := ad <= max_range
		_lbl_reticle.text = "هدف: %s  |  %d متر  |  %s" % [aimed.name_fa, int(round(ad)), "در برد" if in_range else "خارج از برد"]
		_lbl_reticle.add_theme_color_override("font_color", UiKit.COL_GOLD if in_range else UiKit.COL_WARN)
	elif session.phase == "combat":
		_set_reticle_locked(false)
		_set_reticle_color(Color(0.96, 0.96, 0.92, 0.92))
		_lbl_reticle.text = "نشانگر را روی کشتی دشمن ببر"
		_lbl_reticle.add_theme_color_override("font_color", UiKit.COL_DIM)
	else:
		_set_reticle_locked(false)
		_set_reticle_color(Color(0.96, 0.96, 0.92, 0.92))
		_lbl_reticle.text = ""
	_reticle.visible = not is_modal_open() and not session.finished
	_lbl_reticle.visible = _reticle.visible
	var anchor := Vector2(-1000.0, -1000.0)
	if sea != null and sea.has_method("ship_anchor_screen"):
		anchor = sea.ship_anchor_screen()
	var arrows_on: bool = _reticle.visible and anchor.x > -500.0
	_dock_arrow.visible = arrows_on
	if _dock_arrow.visible:
		_dock_arrow.position = anchor + Vector2(-34.0, -24.0) - _dock_arrow.size * 0.5
		_dock_arrow.rotation = session.arrow_rotation_to(session.route_origin, view_angle)
	var enemy_mark: ShipSim = null
	if t != null and t.alive:
		enemy_mark = t
	else:
		enemy_mark = session.nearest_alive_enemy()
	_enemy_arrow.visible = arrows_on and enemy_mark != null
	if _enemy_arrow.visible:
		_enemy_arrow.position = anchor + Vector2(34.0, -24.0) - _enemy_arrow.size * 0.5
		_enemy_arrow.rotation = session.arrow_rotation_to(enemy_mark.pos, view_angle)
	_btn_sail.text = "بادبان: %s (%d٪)" % [sim.sail_state_name_fa(), sail_pct]
	_btn_row.text = "پارو: %s" % ("روشن" if sim.rowing else "خاموش")
	_btn_sail.disabled = not sim.alive or is_modal_open()
	_btn_row.disabled = not sim.alive or is_modal_open()
	_btn_target.disabled = not sim.alive or is_modal_open()
	if _btn_cam_lock != null:
		_btn_cam_lock.disabled = not sim.alive or is_modal_open()
		_btn_cam_lock.text = "قفل دوربین: %s" % ("روشن" if (sea != null and sea.has_method("camera_lock_enabled") and sea.camera_lock_enabled()) else "خاموش")
	_btn_cam.disabled = is_modal_open()
	_btn_help.disabled = is_modal_open()
	_btn_exit.disabled = is_modal_open()
	var board_target: ShipSim = sim.target
	if board_target == null or not board_target.alive:
		board_target = session.nearest_alive_enemy()
	if board_target != null:
		_btn_board.visible = true
		var bdist := sim.pos.distance_to(board_target.pos)
		var can := session.can_board(sim, board_target)
		_btn_board.disabled = not can or is_modal_open() or not sim.alive
		if bdist > session.boarding_range_value():
			_btn_board.text = "تصرف (فاصله زیاد)"
		elif int(sim.marines if sim.marines > 0 else sim.crew) <= 0:
			_btn_board.text = "تصرف (سرباز کم)"
		else:
			_btn_board.text = "تصرف"
	else:
		_btn_board.visible = false
	# دکمهٔ بالن جنگی
	if _btn_balloon != null:
		var bprog: Dictionary = session.balloon_reload_progress()
		var ammo: int = int(bprog.get("ammo", 0))
		if bool(bprog.get("loading", false)):
			_btn_balloon.text = " بالن — %.1f ث" % float(bprog.get("left", 0.0))
			_btn_balloon.disabled = true
		else:
			_btn_balloon.text = " بالن (%d مهمات)" % ammo
			_btn_balloon.disabled = ammo <= 0 or not session.player.alive or is_modal_open() or session.player.target == null or not session.player.target.alive

	for i in _reload_rows.size():
		var prog: Dictionary = sim.weapon_reload_progress(i)
		var rbar: UiBar = _reload_rows[i]["bar"]
		var rst: Label = _reload_rows[i]["label"]
		rbar.set_ratio(float(prog["ratio"]))
		if bool(prog["loading"]):
			rbar.set_fill_color(UiKit.COL_WARN)
			rst.text = "در حال پر کردن — %.1f ثانیه" % float(prog["left"])
			rst.add_theme_color_override("font_color", UiKit.COL_WARN)
		else:
			rbar.set_fill_color(UiKit.COL_GOOD)
			rst.text = "آماده"
			rst.add_theme_color_override("font_color", UiKit.COL_GOOD)
	if session.log_lines.is_empty():
		_last_log_text = ""
		_log_label.text = "گزارش نبرد اینجا نمایش داده می‌شود."
	else:
		var log_text := "\n".join(session.log_lines)
		if log_text != _last_log_text:
			_last_log_text = log_text
			_log_label.text = log_text
	if session.finished and _overlay == null and not session.result.is_empty():
		_show_result()

func _on_board_pressed() -> void:
	var sim := session.player
	var t: ShipSim = sim.target
	if t == null or not t.alive:
		t = session.nearest_alive_enemy()
	if t == null:
		return
	var res := session.start_boarding(sim, t)
	if not bool(res.get("ok", false)):
		session.log_lines.append("تصرف: " + str(res.get("reason", "")))
		return
	session.log_lines.append("قلاب وصل شد؛ سربازان در حال عبور...")
	var res2 := session.resolve_boarding(sim, t)
	if bool(res2.get("captured", false)):
		session.log_lines.append("کشتی تصرف شد و به ناوگان اضافه شد.")
	else:
		session.log_lines.append("مدافع پیروز شد؛ مهاجم عقب نشست.")
	var has_grapple := int(session.player.equipment_installed.get("grapple_hooks", 0)) > 0
	if has_grapple and sea != null and sea.has_method("start_boarding_visual"):
		sea.start_boarding_visual(sim, t, bool(res2.get("captured", false)))


func _on_balloon_pressed() -> void:
	var sim := session.player
	var t: ShipSim = sim.target
	if t == null or not t.alive:
		t = session.nearest_alive_enemy()
	if t == null:
		return
	var res := session.start_balloon_attack(t)
	if not bool(res.get("ok", false)):
		session.log_lines.append("بالن: " + str(res.get("reason", "")))
		return
	session.log_lines.append("بالن جنگی به سوی «%s» اعزام شد." % t.name_fa)
	if sea != null and sea.has_method("start_balloon_visual"):
		sea.start_balloon_visual(str(res.get("id", "")))

func _show_result() -> void:
	if _overlay != null:
		return
	if _modal != null:
		_close_modal(false)
	var r: Dictionary = session.result
	var settle: Dictionary = {}
	if sea != null and sea.get("settlement") is Dictionary:
		settle = sea.settlement
	_overlay = Control.new()
	_overlay.name = "ResultOverlay"
	_root.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.74)
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outcome := str(r.get("outcome", ""))
	var title := ""
	var border := UiKit.COL_GOLD
	match outcome:
		"victory":
			title = "پیروزی — همه دشمنان غرق شدند"
			border = UiKit.COL_GOOD
		"sunk":
			title = "کشتی غرق شد"
			border = UiKit.COL_BAD
		_:
			title = "بازگشت به بندر بدون پیروزی"
			border = UiKit.COL_WARN
	var panel := UiKit.panel(UiKit.COL_PANEL, border, 2)
	panel.custom_minimum_size.x = 660.0
	panel.custom_minimum_size.y = 520.0
	center.add_child(panel)
	var v := UiKit.vbox(8)
	panel.add_child(v)
	v.add_child(UiKit.wrap_label(title, 23, border, 620.0))
	var sunk_names := []
	for k in r.get("enemies_sunk", []):
		sunk_names.append(str(GameData.ENEMIES.get(str(k), {}).get("name_fa", str(k))))
	var lines := []
	lines.append("زمان سفر: %.1f دقیقه (زمان بازی)  |  دشمنان غرق‌شده: %s" % [
		float(r.get("elapsed_minutes", 0.0)), "، ".join(sunk_names) if sunk_names.size() > 0 else "هیچ"])
	if int(r.get("player_shots", 0)) > 0:
		lines.append("شلیک تو: %d اصابت از %d شلیک (%d٪)" % [
			int(r.get("player_hits", 0)), int(r.get("player_shots", 0)),
			int(round(100.0 * float(r.get("player_hits", 0)) / maxf(1.0, float(r.get("player_shots", 0)))))])
	if int(r.get("collisions", 0)) > 0:
		lines.append("برخورد با موانع: %d بار" % int(r.get("collisions", 0)))
	v.add_child(UiKit.wrap_label("\n".join(lines), 15, UiKit.COL_TEXT, 620.0))
	var reward_lines := []
	if not settle.is_empty():
		reward_lines.append("پاداش این سفر:")
		reward_lines.append("  • سکه به دست آمده: +%d  |  تجربه: +%d" % [int(settle.get("coin_gained", 0)), int(settle.get("xp_gained", 0))])
		var stored: Dictionary = settle.get("loot_stored", {})
		var stored_text := _fmt_resources(stored)
		reward_lines.append("  • غنیمت ذخیره‌شده در انبار: %s" % (stored_text if stored_text != "" else "ندارد"))
		var lost: Dictionary = settle.get("loot_lost", {})
		var lost_text := _fmt_resources(lost)
		if lost_text != "":
			reward_lines.append("  • غنیمت از دست رفته: %s" % lost_text)
		var cons: Dictionary = settle.get("consumption", {})
		var ret: Dictionary = settle.get("supplies_returned", {})
		reward_lines.append("  • مصرف آذوقه: غذا %d، آب %d  |  برگشتی به انبار: غذا %d، آب %d" % [
			int(cons.get("food", 0)), int(cons.get("water", 0)), int(ret.get("food", 0)), int(ret.get("water", 0))])
		var shortage: Dictionary = settle.get("shortage", {})
		if not shortage.is_empty():
			reward_lines.append("  • کمبود آذوقه: غذا %d، آب %d — آسیب گرسنگی به بدنه: %d" % [
				int(shortage.get("food", 0)), int(shortage.get("water", 0)), int(round(float(settle.get("starvation_damage", 0.0))))])
		if outcome != "victory":
			reward_lines.append("  • برای دریافت غنیمت باید همه دشمنان را غرق کنی و به بندر برگردی.")
		var repair_cost := int(settle.get("repair_cost", 0))
		if repair_cost > 0:
			reward_lines.append("  • تعمیر کشتی در بندر: حدود %d سکه" % repair_cost)
		else:
			reward_lines.append("  • کشتی سالم است؛ تعمیر لازم ندارد.")
	else:
		reward_lines.append("پاداش‌ها پس از بازگشت به بندر به حساب تو و انبار اضافه می‌شوند.")
	var reward_panel := UiKit.panel(UiKit.COL_PANEL_LIGHT, UiKit.COL_GOLD, 1)
	var rv := UiKit.vbox(2)
	reward_panel.add_child(rv)
	rv.add_child(UiKit.wrap_label("\n".join(reward_lines), 15, UiKit.COL_TEXT, 600.0))
	v.add_child(reward_panel)
	if outcome == "sunk":
		v.add_child(UiKit.wrap_label("کشتی آسیب‌دیده در بندر با ۱۵٪ جان بازیابی می‌شود؛ تجهیزات دائمی حفظ می‌شوند و ۵۰٪ محموله و غنیمت سفر از بین می‌رود.", 14, UiKit.COL_WARN, 620.0))
	elif outcome == "victory":
		v.add_child(UiKit.wrap_label("غنیمت و تجربه همین حالا به حساب و انبار اضافه شد. در بندر می‌توانی کشتی را تعمیر کنی و بازی را ذخیره کنی.", 14, UiKit.COL_DIM, 620.0))
	var btn := UiKit.button("بازگشت به بندر", 20, Vector2(0, 58))
	btn.pressed.connect(func() -> void:
		if sea != null:
			sea.confirm_voyage_end())
	v.add_child(btn)