extends CanvasLayer
## رابط کاربری سفر: وضعیت کشتی و اجزا، باد و آب‌وهوا، هدف، جوی‌استیک، دکمه‌های بادبان و پارو،
## گزارش نبرد و صفحه نتیجه سفر.

const JOYSTICK_SCRIPT := preload("res://scripts/ui/virtual_joystick.gd")
const COMPACT_ORDER := ["sail", "mast", "rudder", "deck", "magazine"]

var session: VoyageSession = null
var sea = null
var _root: Control = null
var _joystick: Control = null
var _top_left: PanelContainer = null
var _top_right: PanelContainer = null
var _log_panel: PanelContainer = null
var _log_label: Label = null
var _buttons_panel: PanelContainer = null
var _overlay: Control = null

var _lbl_ship: Label = null
var _lbl_hull: Label = null
var _bar_hull: UiBar = null
var _comp_bars := {}
var _comp_labels := {}
var _lbl_speed: Label = null
var _lbl_clock: Label = null
var _lbl_supplies: Label = null
var _lbl_mission: Label = null
var _lbl_phase: Label = null
var _lbl_weather: Label = null
var _lbl_wind: Label = null
var _lbl_target: Label = null
var _bar_target: UiBar = null
var _lbl_target_info: Label = null
var _btn_sail: Button = null
var _btn_row: Button = null
var _btn_target: Button = null
var _last_log_text := ""


func setup(p_session: VoyageSession, p_sea) -> void:
	session = p_session
	sea = p_sea
	_build()


func _build() -> void:
	_root = Control.new()
	_root.name = "HudRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.resized.connect(_layout)

	# --- بالا چپ: وضعیت کشتی
	_top_left = UiKit.panel()
	_top_left.custom_minimum_size.x = 430.0
	_top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_left)
	var tl := UiKit.vbox(3)
	_top_left.add_child(tl)
	_lbl_ship = UiKit.label("", 18, UiKit.COL_GOLD)
	tl.add_child(_lbl_ship)
	var hrow := UiKit.hbox(8)
	hrow.add_child(UiKit.label("بدنه", 15, UiKit.COL_DIM))
	_bar_hull = UiBar.new(UiKit.COL_GOOD, 16.0)
	hrow.add_child(_bar_hull)
	_lbl_hull = UiKit.label("", 15)
	_lbl_hull.custom_minimum_size.x = 118
	hrow.add_child(_lbl_hull)
	tl.add_child(hrow)
	for c in COMPACT_ORDER:
		var row := UiKit.hbox(8)
		var name_lbl := UiKit.label(GameData.component_name(str(c)), 14, UiKit.COL_DIM)
		name_lbl.custom_minimum_size.x = 86
		row.add_child(name_lbl)
		var bar := UiBar.new(UiKit.COL_SEA, 10.0)
		row.add_child(bar)
		var val := UiKit.label("", 13, UiKit.COL_DIM)
		val.custom_minimum_size.x = 118
		row.add_child(val)
		_comp_bars[c] = bar
		_comp_labels[c] = val
		tl.add_child(row)
	_lbl_speed = UiKit.label("", 15)
	tl.add_child(_lbl_speed)
	_lbl_clock = UiKit.label("", 15)
	tl.add_child(_lbl_clock)
	_lbl_supplies = UiKit.label("", 15)
	tl.add_child(_lbl_supplies)

	# --- بالا راست: مأموریت، باد، هدف
	_top_right = UiKit.panel()
	_top_right.custom_minimum_size.x = 380.0
	_top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_right)
	var tr := UiKit.vbox(3)
	_top_right.add_child(tr)
	_lbl_mission = UiKit.label("", 17, UiKit.COL_GOLD)
	tr.add_child(_lbl_mission)
	_lbl_phase = UiKit.label("", 15)
	tr.add_child(_lbl_phase)
	_lbl_weather = UiKit.label("", 15)
	tr.add_child(_lbl_weather)
	_lbl_wind = UiKit.label("", 15, UiKit.COL_SEA)
	tr.add_child(_lbl_wind)
	tr.add_child(UiKit.label("هدف (شلیک خودکار خدمه):", 14, UiKit.COL_DIM))
	_lbl_target = UiKit.label("", 16)
	tr.add_child(_lbl_target)
	_bar_target = UiBar.new(UiKit.COL_BAD, 12.0)
	tr.add_child(_bar_target)
	_lbl_target_info = UiKit.label("", 14, UiKit.COL_DIM)
	tr.add_child(_lbl_target_info)

	# --- پایین چپ: جوی‌استیک
	_joystick = JOYSTICK_SCRIPT.new()
	_joystick.name = "Joystick"
	_root.add_child(_joystick)
	_joystick.position = Vector2(18, 600)

	# --- پایین راست: دکمه‌ها
	_buttons_panel = UiKit.panel(UiKit.COL_PANEL, UiKit.COL_BORDER)
	_root.add_child(_buttons_panel)
	var bv := UiKit.vbox(8)
	_buttons_panel.add_child(bv)
	_btn_sail = UiKit.button("بادبان", 19, Vector2(240, 62))
	_btn_sail.pressed.connect(_toggle_sail)
	bv.add_child(_btn_sail)
	_btn_row = UiKit.button("پارو", 19, Vector2(240, 62))
	_btn_row.pressed.connect(_toggle_row)
	bv.add_child(_btn_row)
	_btn_target = UiKit.button("هدف بعدی", 19, Vector2(240, 62))
	_btn_target.pressed.connect(_next_target)
	bv.add_child(_btn_target)

	# --- پایین وسط: گزارش نبرد
	_log_panel = UiKit.panel(UiKit.COL_PANEL, UiKit.COL_BORDER)
	_log_panel.custom_minimum_size.x = 500.0
	_log_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_log_panel)
	_log_label = UiKit.label("", 13, UiKit.COL_DIM)
	_log_panel.add_child(_log_label)

	_layout()


func _layout() -> void:
	if _root == null:
		return
	var vp := _root.size
	for p in [_top_left, _top_right, _buttons_panel, _log_panel]:
		if p != null:
			p.size = p.get_combined_minimum_size()
	if _top_left != null:
		_top_left.position = Vector2(14.0, 14.0)
	if _top_right != null:
		_top_right.position = Vector2(vp.x - _top_right.size.x - 14.0, 14.0)
	if _buttons_panel != null:
		_buttons_panel.position = Vector2(vp.x - _buttons_panel.size.x - 18.0, vp.y - _buttons_panel.size.y - 18.0)
	if _joystick != null:
		_joystick.position = Vector2(18.0, vp.y - _joystick.size.y - 18.0)
	if _log_panel != null:
		_log_panel.position = Vector2(vp.x * 0.5 - _log_panel.size.x * 0.5, vp.y - _log_panel.size.y - 14.0)


func _process(_delta: float) -> void:
	if session == null or _root == null:
		return
	var turn := 0.0
	if _joystick != null:
		turn = float(_joystick.value)
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		turn = -1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		turn = 1.0
	session.player_turn_input = turn
	_refresh()
	_layout()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	match k.physical_keycode:
		KEY_S:
			_toggle_sail()
		KEY_R:
			_toggle_row()
		KEY_T, KEY_TAB, KEY_SPACE:
			_next_target()
		KEY_ENTER, KEY_KP_ENTER:
			if session != null and session.finished and sea != null:
				sea.confirm_voyage_end()


func _toggle_sail() -> void:
	if session == null or not session.player.alive:
		return
	session.player.sail_deployed = not session.player.sail_deployed


func _toggle_row() -> void:
	if session == null or not session.player.alive:
		return
	session.player.rowing = not session.player.rowing


func _next_target() -> void:
	if session == null or not session.player.alive:
		return
	session.select_next_target()


func _refresh() -> void:
	var sim: ShipSim = session.player
	_lbl_ship.text = "%s — %s" % [sim.name_fa, GameData.component_name("hull")]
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
	_lbl_speed.text = "سرعت: %.1f گره  |  چرخش: %d درجه/ثانیه" % [sim.speed_kn, int(round(sim.turn_rate_deg_per_sec()))]
	var minutes := session.elapsed_game_seconds / 60.0
	_lbl_clock.text = "زمان سفر: %.1f دقیقه" % minutes
	var used := session.estimated_consumption()
	var left := session.estimated_supplies_left()
	_lbl_supplies.text = "آذوقه بارگیری‌شده: غذا %d، آب %d  |  مصرف تاکنون: %d / %d  |  باقی‌مانده: %d / %d" % [
		int(session.supplies_loaded.get("food", 0)), int(session.supplies_loaded.get("water", 0)),
		int(used["food"]), int(used["water"]), int(left["food"]), int(left["water"])]

	var mission: Dictionary = session.mission
	_lbl_mission.text = "مأموریت: %s  |  فاصله از بندر: %d متر" % [str(mission.get("name_fa", "")), int(session.player.pos.distance_to(session.route_origin))]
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
	_lbl_phase.text = "مرحله: " + phase_text
	var weather_key := session.weather.weather_key
	var wind_name := WindModel.wind_name_fa(sim.heading, session.weather.wind_dir, session.weather.wind_strength)
	var wind_factor := WindModel.wind_factor(sim.heading, session.weather.wind_dir, session.weather.wind_strength)
	_lbl_weather.text = "آب‌وهوا: %s  |  قدرت باد: %d٪" % [GameData.weather_name(weather_key), int(round(session.weather.wind_strength * 100.0))]
	_lbl_wind.text = "باد نسبت به کشتی: %s — ضریب سرعت بادبان: %d٪" % [wind_name, int(round(wind_factor * 100.0))]

	var t: ShipSim = sim.target
	if t != null and t.alive:
		_lbl_target.text = "%s (%s)" % [t.name_fa, GameData.component_name("hull")]
		_bar_target.visible = true
		_bar_target.set_ratio(t.hull_ratio())
		var extra := ""
		if t.burn_time_left > 0.0:
			extra += "  |  در آتش"
		if t.ai_state == "retreat":
			extra += "  |  در حال عقب‌نشینی"
		_lbl_target_info.text = "جان: %d / %d  |  فاصله: %d متر  |  سرعت: %.1f گره%s" % [int(round(float(t.comp_hp.get("hull", 0.0)))), int(round(t.max_component_hp("hull"))), int(round(sim.pos.distance_to(t.pos))), t.speed_kn, extra]
	else:
		_bar_target.visible = false
		_lbl_target.text = "هدفی انتخاب نشده" if session.phase != "combat" else "دشمنی باقی نمانده"
		_lbl_target_info.text = "دکمه «هدف بعدی» را بزنید." if session.phase == "combat" else ""

	_btn_sail.text = "بادبان: %s" % ("باز" if sim.sail_deployed else "بسته")
	_btn_row.text = "پارو: %s" % ("روشن" if sim.rowing else "خاموش")
	_btn_sail.disabled = not sim.alive
	_btn_row.disabled = not sim.alive

	var log_text := "\n".join(session.log_lines)
	if log_text != _last_log_text:
		_last_log_text = log_text
		_log_label.text = log_text if log_text != "" else "گزارش نبرد اینجا نمایش داده می‌شود."
	if session.finished and _overlay == null:
		_show_result()


func _show_result() -> void:
	var r: Dictionary = session.result
	_overlay = Control.new()
	_overlay.name = "ResultOverlay"
	_root.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.72)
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
			title = "پیروزی — همه دشمنان از بین رفتند"
			border = UiKit.COL_GOOD
		"sunk":
			title = "کشتی غرق شد"
			border = UiKit.COL_BAD
		_:
			title = "بازگشت به بندر بدون غنیمت"
			border = UiKit.COL_WARN
	var panel := UiKit.panel(UiKit.COL_PANEL, border, 2)
	panel.custom_minimum_size.x = 600.0
	center.add_child(panel)
	var v := UiKit.vbox(10)
	panel.add_child(v)
	v.add_child(UiKit.wrap_label(title, 22, border, 520.0))
	var sunk_names := []
	for k in r.get("enemies_sunk", []):
		sunk_names.append(str(GameData.ENEMIES.get(str(k), {}).get("name_fa", str(k))))
	var lines := []
	lines.append("زمان سفر: %.1f دقیقه (زمان بازی)" % float(r.get("elapsed_minutes", 0.0)))
	lines.append("دشمنان غرق‌شده: %s" % ("، ".join(sunk_names) if sunk_names.size() > 0 else "هیچ"))
	lines.append("آب‌وهوای پایان سفر: %s" % GameData.weather_name(str(r.get("weather_final", "clear"))))
	var used := Consumption.calc(session.player.crew, float(r.get("elapsed_minutes", 0.0)), bool(r.get("storm", false)), bool(r.get("long_rowing", false)))
	lines.append("مصرف آذوقه (با احتساب طوفان/پاروزدن طولانی): غذا %d، آب %d" % [int(used["food"]), int(used["water"])])
	if outcome == "sunk":
		lines.append("کشتی آسیب‌دیده در بندر بازیابی می‌شود؛ تجهیزات دائمی حفظ می‌شوند و ۵۰٪ محموله سفر از بین رفت.")
	else:
		lines.append("برای دریافت غنیمت، بررسی مصرف و تعمیر به بندر برگردید.")
	v.add_child(UiKit.wrap_label("\n".join(lines), 16, UiKit.COL_TEXT, 520.0))
	var btn := UiKit.button("بازگشت به بندر", 20, Vector2(0, 60))
	btn.pressed.connect(func() -> void:
		if sea != null:
			sea.confirm_voyage_end())
	v.add_child(btn)
