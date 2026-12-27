extends CanvasLayer
## رابط کاربری بندر: انتخاب کشتی و مأموریت، بارگیری غذا و آب، تعمیر، دریافت غنیمت و ذخیره بازی.

signal voyage_requested(mission_key: String, ship_id: String)
signal save_requested

var state: GameState = null
var selected_ship_id := ""
var selected_mission_id := ""
var _report: Dictionary = {}
var _message := ""
var _message_label: Label = null
var _root: Control = null


func setup(p_state: GameState, report: Dictionary = {}) -> void:
	state = p_state
	_report = report
	_message = ""
	selected_mission_id = GameData.MISSION_ORDER[0]
	if not state.ships.has(state.active_ship_id) and state.ships.size() > 0:
		state.active_ship_id = state.ship_ids()[0]
	selected_ship_id = state.active_ship_id
	_build()


func set_message(text: String) -> void:
	_message = text
	if _message_label != null:
		_message_label.text = text
		_message_label.visible = text != ""


func _build() -> void:
	if _root != null:
		_root.queue_free()
		_root = null
	_message_label = null
	_root = Control.new()
	_root.name = "PortUiRoot"
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.08, 0.42)
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var main := UiKit.vbox(8)
	margin.add_child(main)
	main.add_child(_build_header())
	if not _report.is_empty():
		main.add_child(_build_report_banner())
	var body := UiKit.hbox(12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(body)
	body.add_child(_build_ships_panel())
	body.add_child(_build_missions_panel())


func _build_header() -> Control:
	var p := UiKit.panel(UiKit.COL_PANEL, UiKit.COL_BORDER)
	var row := UiKit.hbox(12)
	p.add_child(row)
	row.add_child(UiKit.label("دریانوردان", 24, UiKit.COL_GOLD))
	var info := "بندر: %s  |  سطح بندر: %d  |  سکه: %d  |  تجربه: %d  |  سفرهای موفق: %d" % [
		state.harbor.name_fa, state.harbor.level, state.harbor.get_amount("coin"),
		int(state.player.get("xp", 0)), int(state.player.get("missions_completed", 0))]
	row.add_child(UiKit.label(info, 16))
	row.add_child(UiKit.spacer(true))
	var stock_parts := []
	for r in ["wood", "crystal", "sulfur", "cloth", "food", "water"]:
		stock_parts.append("%s %d" % [GameData.resource_name(str(r)), state.harbor.get_amount(str(r))])
	row.add_child(UiKit.label("انبار — " + "، ".join(stock_parts), 14, UiKit.COL_DIM))
	var save_btn := UiKit.button("ذخیره بازی", 15, Vector2(120, 44))
	save_btn.pressed.connect(func() -> void: save_requested.emit())
	row.add_child(save_btn)
	return p


func _build_report_banner() -> Control:
	var r := _report
	var outcome := str(r.get("outcome", ""))
	var title := ""
	var border := UiKit.COL_WARN
	match outcome:
		"victory":
			title = "گزارش سفر — پیروزی"
			border = UiKit.COL_GOOD
		"sunk":
			title = "گزارش سفر — کشتی غرق شد و در بندر بازیابی شد"
			border = UiKit.COL_BAD
		_:
			title = "گزارش سفر — بازگشت بدون غنیمت"
	var p := UiKit.panel(UiKit.COL_PANEL, border, 2)
	var v := UiKit.vbox(3)
	p.add_child(v)
	v.add_child(UiKit.label(title, 18, border))
	var lines := []
	var cons: Dictionary = r.get("consumption", {})
	lines.append("مصرف آذوقه: غذا %d، آب %d" % [int(cons.get("food", 0)), int(cons.get("water", 0))])
	var ret: Dictionary = r.get("supplies_returned", {})
	var sl: Dictionary = r.get("supplies_lost", {})
	lines.append("آذوقه برگشتی به انبار: غذا %d، آب %d  |  آذوقه تلف‌شده: غذا %d، آب %d" % [
		int(ret.get("food", 0)), int(ret.get("water", 0)), int(sl.get("food", 0)), int(sl.get("water", 0))])
	var ls: Dictionary = r.get("loot_stored", {})
	if ls.is_empty():
		lines.append("غنیمت ذخیره‌شده: ندارد")
	else:
		var parts := []
		for k in ls:
			parts.append("%s %d" % [GameData.resource_name(str(k)), int(ls[k])])
		lines.append("غنیمت ذخیره‌شده در انبار: " + "، ".join(parts))
	var ll: Dictionary = r.get("loot_lost", {})
	if not ll.is_empty():
		var parts2 := []
		for k in ll:
			parts2.append("%s %d" % [GameData.resource_name(str(k)), int(ll[k])])
		lines.append("غنیمت از دست‌رفته (غرق شدن، سقف بار یا سرریز انبار): " + "، ".join(parts2))
	var sh: Dictionary = r.get("shortage", {})
	if not sh.is_empty():
		lines.append("کمبود آذوقه: غذا %d، آب %d — آسیب گرسنگی به بدنه: %d" % [
			int(sh.get("food", 0)), int(sh.get("water", 0)), int(round(float(r.get("starvation_damage", 0.0))))])
	if str(r.get("transaction_id", "")) != "":
		lines.append("شناسه تراکنش غنیمت: %s" % str(r.get("transaction_id", "")))
	v.add_child(UiKit.wrap_label("  |  ".join(lines), 14, UiKit.COL_DIM, 600.0))
	return p


func _build_ships_panel() -> Control:
	var p := UiKit.panel()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = 1.15
	var v := UiKit.vbox(6)
	p.add_child(v)
	v.add_child(UiKit.label("انتخاب کشتی", 19, UiKit.COL_GOLD))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var cards := UiKit.vbox(8)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cards)
	for sid in state.ship_ids():
		cards.add_child(_build_ship_card(str(sid)))
	return p


func _build_ship_card(sid: String) -> Control:
	var ship: Dictionary = state.ships[sid]
	var cls: String = str(ship["class"])
	var def: Dictionary = GameData.SHIPS[cls]
	var selected := sid == selected_ship_id
	var card := UiKit.panel(UiKit.COL_PANEL_LIGHT if selected else UiKit.COL_PANEL, UiKit.COL_GOLD if selected else UiKit.COL_BORDER, 2 if selected else 1)
	var v := UiKit.vbox(3)
	card.add_child(v)
	v.add_child(UiKit.label("%s%s" % [str(def["name_fa"]), "   ✓ انتخاب‌شده" if selected else ""], 18, UiKit.COL_GOLD if selected else UiKit.COL_TEXT))
	var comps: Dictionary = ship["components"]
	var comp_parts := []
	for c in GameData.COMPONENTS:
		comp_parts.append("%s %d/%d" % [GameData.component_name(str(c)), int(round(float(comps.get(c, 0.0)))), int(round(state.max_component_hp(cls, str(c))))])
	v.add_child(UiKit.wrap_label("جان بدنه: %d/%d  |  سرعت پایه: %d گره  |  خدمه: %d  |  جایگاه سلاح: %d  |  ظرفیت بار: %d  |  چابکی: %s" % [
		int(round(float(comps.get("hull", 0.0)))), int(round(float(def["hull_hp"]))), int(def["speed_kn"]), int(def["crew"]),
		int(def["weapon_slots"]), int(def["cargo"]), str(def["agility_fa"])], 15))
	var wnames := []
	for wk in def["weapons"]:
		var wd: Dictionary = GameData.WEAPONS[str(wk)]
		wnames.append("%s (%d/%dث/%dم)" % [str(wd["name_fa"]), int(wd["damage"]), int(wd["reload"]), int(wd["range"])])
	v.add_child(UiKit.wrap_label("سلاح‌ها: " + "، ".join(wnames), 14, UiKit.COL_DIM))
	v.add_child(UiKit.wrap_label("اجزا: " + "، ".join(comp_parts), 14, UiKit.COL_DIM))
	var btns := UiKit.hbox(8)
	v.add_child(btns)
	var sel_btn := UiKit.button("انتخاب‌شده" if selected else "انتخاب", 15, Vector2(120, 42))
	sel_btn.disabled = selected
	sel_btn.pressed.connect(func() -> void:
		selected_ship_id = sid
		_build())
	btns.add_child(sel_btn)
	var missing := 0.0
	for c in GameData.COMPONENTS:
		missing += maxf(0.0, state.max_component_hp(cls, str(c)) - float(comps.get(c, 0.0)))
	var cost := Rewards.repair_cost(missing)
	var rep_btn := UiKit.button("تعمیر کامل (%d سکه)" % cost if missing > 0.0 else "سالم", 15, Vector2(200, 42))
	rep_btn.disabled = missing <= 0.0
	rep_btn.pressed.connect(func() -> void: _repair_ship(sid))
	btns.add_child(rep_btn)
	return card


func _build_missions_panel() -> Control:
	var p := UiKit.panel()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = 1.0
	var v := UiKit.vbox(6)
	p.add_child(v)
	v.add_child(UiKit.label("مأموریت‌ها", 19, UiKit.COL_GOLD))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var cards := UiKit.vbox(8)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cards)
	for mk in GameData.MISSION_ORDER:
		cards.add_child(_build_mission_card(str(mk)))

	var need := state.planned_supplies(selected_ship_id, selected_mission_id)
	var can_load: bool = state.harbor.can_afford(need)
	var mission: Dictionary = GameData.MISSIONS[selected_mission_id]
	var ship_def: Dictionary = GameData.SHIPS[str(state.ships[selected_ship_id]["class"])]
	var storm_note := " + ۲۵٪ طوفان" if str(mission["weather"]) == "storm" else ""
	v.add_child(UiKit.wrap_label("آذوقه لازم این سفر (کشتی %s، خدمه %d، زمان برنامه %d دقیقه%s): غذا %d، آب %d" % [
		str(ship_def["name_fa"]), int(ship_def["crew"]), int(mission["planned_minutes"]), storm_note, int(need["food"]), int(need["water"])], 15))
	if not can_load:
		v.add_child(UiKit.wrap_label("غذا یا آب کافی در انبار بندر نیست.", 14, UiKit.COL_BAD))
	var sail_btn := UiKit.button("بارگیری و حرکت به‌سوی مأموریت", 20, Vector2(0, 62))
	sail_btn.disabled = not can_load
	sail_btn.pressed.connect(_on_sail_pressed)
	v.add_child(sail_btn)
	_message_label = UiKit.wrap_label(_message, 15, UiKit.COL_WARN)
	_message_label.visible = _message != ""
	v.add_child(_message_label)
	return p


func _build_mission_card(mk: String) -> Control:
	var m: Dictionary = GameData.MISSIONS[mk]
	var selected := mk == selected_mission_id
	var card := UiKit.panel(UiKit.COL_PANEL_LIGHT if selected else UiKit.COL_PANEL, UiKit.COL_GOLD if selected else UiKit.COL_BORDER, 2 if selected else 1)
	var v := UiKit.vbox(3)
	card.add_child(v)
	v.add_child(UiKit.label("%s%s" % [str(m["name_fa"]), "   ✓ انتخاب‌شده" if selected else ""], 17, UiKit.COL_GOLD if selected else UiKit.COL_TEXT))
	v.add_child(UiKit.wrap_label("آب‌وهوا: %s  |  مسیر یک‌طرفه: %d متر  |  زمان برنامه: %d دقیقه" % [
		GameData.weather_name(str(m["weather"])), int(m["distance"]), int(m["planned_minutes"])], 14, UiKit.COL_DIM))
	var enames := []
	for ek in m["enemies"]:
		var ed: Dictionary = GameData.ENEMIES[str(ek)]
		enames.append("%s (جان %d، سرعت %d، دقت %d٪)" % [str(ed["name_fa"]), int(ed["hull_hp"]), int(ed["speed_kn"]), int(round(float(ed["accuracy"]) * 100.0))])
	v.add_child(UiKit.wrap_label("دشمنان: " + "، ".join(enames), 14, UiKit.COL_DIM))
	var lparts := []
	for r in m["loot"]:
		lparts.append("%s %d" % [GameData.resource_name(str(r)), int(m["loot"][r])])
	v.add_child(UiKit.wrap_label("غنیمت پیروزی: " + "، ".join(lparts), 14, UiKit.COL_DIM))
	v.add_child(UiKit.wrap_label(str(m["description_fa"]), 13, UiKit.COL_DIM))
	var btn := UiKit.button("مأموریت انتخاب‌شده" if selected else "انتخاب مأموریت", 15, Vector2(170, 40))
	btn.disabled = selected
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.pressed.connect(func() -> void:
		selected_mission_id = mk
		_build())
	v.add_child(btn)
	return card


func _on_sail_pressed() -> void:
	voyage_requested.emit(selected_mission_id, selected_ship_id)


func _repair_ship(sid: String) -> void:
	var res := state.repair_ship(sid)
	if int(res["cost"]) > 0:
		_message = "تعمیر شد: %d HP با هزینه %d سکه.%s" % [int(round(float(res["repaired"]))), int(res["cost"]), "" if bool(res["fully_repaired"]) else " سکه کافی برای تعمیر کامل نبود."]
	elif bool(res["fully_repaired"]):
		_message = "کشتی سالم است."
	else:
		_message = "سکه کافی برای تعمیر نیست."
	if SaveManager.save_state(state):
		_message += " (بازی ذخیره شد)"
	_build()
