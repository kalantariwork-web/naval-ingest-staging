extends CanvasLayer
## رابط کاربری بندر: انتخاب کشتی و مأموریت، بارگیری غذا و آب، تعمیر، دریافت غنیمت و ذخیره بازی.
## دکمهٔ «؟» آموزش بازی را باز می‌کند و مدل سه‌بعدی کشتی انتخاب‌شده پیش‌نمایش داده می‌شود.

signal voyage_requested(mission_key: String, ship_id: String)
signal save_requested

const SHIP_SCENE := preload("res://scenes/ships/Ship.tscn")

var state: GameState = null
var selected_ship_id := ""
var selected_mission_id := ""
var _report: Dictionary = {}
var _message := ""
var _message_label: Label = null
var _root: Control = null
var _preview_pivot: Node3D = null
var _preview_time := 0.0
var _guide_overlay: Control = null
var _warehouse_row: HBoxContainer = null


func _process(delta: float) -> void:
	if _preview_pivot != null and is_instance_valid(_preview_pivot):
		_preview_time += delta
		_preview_pivot.rotation.y = _preview_time * 0.45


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
	_guide_overlay = null
	_preview_pivot = null
	_warehouse_row = null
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
	var col := UiKit.vbox(6)
	p.add_child(col)
	var row := UiKit.hbox(12)
	col.add_child(row)
	row.add_child(UiKit.label("دریانوردان", 24, UiKit.COL_GOLD))
	var info := "بندر: %s  |  سطح بندر: %d  |  سکه: %d  |  تجربه: %d  |  سفرهای موفق: %d" % [
		state.harbor.name_fa, state.harbor.level, state.harbor.get_amount("coin"),
		int(state.player.get("xp", 0)), int(state.player.get("missions_completed", 0))]
	row.add_child(UiKit.label(info, 16))
	row.add_child(UiKit.spacer(true))
	var help_btn := UiKit.button("؟", 22, Vector2(48, 44))
	help_btn.tooltip_text = "آموزش بازی"
	help_btn.pressed.connect(_open_guide)
	row.add_child(help_btn)
	var save_btn := UiKit.button("ذخیره بازی", 15, Vector2(120, 44))
	save_btn.pressed.connect(func() -> void: save_requested.emit())
	row.add_child(save_btn)
	# ردیف انبار: هر منبع با آیکون خودش و تعداد؛ منابع بدون آیکون (پارچه، غذا، آب) فعلاً با متن.
	var stock_row := UiKit.hbox(8)
	stock_row.name = "WarehouseRow"
	col.add_child(stock_row)
	stock_row.add_child(UiKit.label("انبار", 15, UiKit.COL_GOLD))
	_warehouse_row = ResourceIcons.warehouse_strip(state.harbor.stock, GameData.RESOURCES)
	stock_row.add_child(_warehouse_row)
	return p


## آموزش بازی: در صفحهٔ اول با دکمهٔ «؟» باز می‌شود (آموزش دیگر خودکار در شروع سفر نمی‌آید).
func _open_guide() -> void:
	if _guide_overlay != null:
		return
	_guide_overlay = Control.new()
	_guide_overlay.name = "GuideOverlay"
	_root.add_child(_guide_overlay)
	_guide_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.62)
	_guide_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_guide_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(scroll)
	var panel := UiKit.panel(UiKit.COL_PANEL, UiKit.COL_GOLD, 2)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)
	var v := UiKit.vbox(10)
	panel.add_child(v)
	v.add_child(UiKit.label("آموزش بازی — دریانوردان", 21, UiKit.COL_GOLD))
	v.add_child(UiKit.wrap_label(HelpText.tutorial_text(false), 15, UiKit.COL_TEXT, 640.0))
	var close_btn := UiKit.button("بستن", 19, Vector2(220, 52))
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(_close_guide)
	v.add_child(close_btn)


func _close_guide() -> void:
	if _guide_overlay != null:
		_guide_overlay.queue_free()
		_guide_overlay = null


func is_guide_open() -> bool:
	return _guide_overlay != null


## پیش‌نمایش سه‌بعدی مدل کشتی انتخاب‌شده (مدل واقعی همان کشتی که در دریا دیده می‌شود).
func _build_ship_preview(cls: String) -> Control:
	var holder := UiKit.panel(UiKit.COL_PANEL_LIGHT, UiKit.COL_BORDER, 1)
	holder.custom_minimum_size = Vector2(0, 170)
	var vb := UiKit.vbox(0)
	holder.add_child(vb)
	var vp := SubViewport.new()
	vp.size = Vector2i(520, 170)
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	var container := SubViewportContainer.new()
	container.stretch = true
	container.custom_minimum_size = Vector2(0, 130)
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.add_child(vp)
	vb.add_child(container)
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.10, 0.22, 0.34)
	sm.sky_horizon_color = Color(0.32, 0.46, 0.56)
	sm.ground_horizon_color = Color(0.16, 0.26, 0.34)
	sm.ground_bottom_color = Color(0.06, 0.12, 0.18)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40.0, -35.0, 0.0)
	light.light_energy = 1.25
	vp.add_child(light)
	var sim := ShipSim.create_player(GameData.resolve_ship_class(cls))
	sim.speed_kn = 0.0
	sim.sail_state = ShipSim.SAIL_FULL
	var pivot := Node3D.new()
	pivot.name = "PreviewPivot"
	vp.add_child(pivot)
	var view = SHIP_SCENE.instantiate()
	pivot.add_child(view)
	view.setup(sim)
	_preview_pivot = pivot
	var len := sim.length
	var cam := Camera3D.new()
	cam.fov = 42.0
	cam.near = 0.3
	cam.far = 400.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(len * 0.10, len * 0.40, len * 1.20), Vector3(0.0, sim.mast_h * 0.42, 0.0), Vector3.UP)
	cam.current = true
	var name_row := UiKit.hbox(8)
	vb.add_child(name_row)
	name_row.add_child(UiKit.label("مدل کشتی انتخاب‌شده: %s" % str(GameData.SHIPS[GameData.resolve_ship_class(cls)]["name_fa"]), 14, UiKit.COL_GOLD))
	return holder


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
	var reward_parts := ["سکه +%d" % int(r.get("coin_gained", 0)), "تجربه +%d" % int(r.get("xp_gained", 0))]
	var ls: Dictionary = r.get("loot_stored", {})
	var stock_parts := []
	for res in GameData.RESOURCES:
		if ls.has(res) and int(ls[res]) > 0:
			stock_parts.append("%s %d" % [GameData.resource_name(str(res)), int(ls[res])])
	var reward_line := "پاداش این سفر: " + "، ".join(reward_parts)
	if not stock_parts.is_empty():
		reward_line += "  |  غنیمت ذخیره‌شده در انبار: " + "، ".join(stock_parts)
	v.add_child(UiKit.wrap_label(reward_line, 15, UiKit.COL_GOLD, 600.0))
	var lines := []
	var cons: Dictionary = r.get("consumption", {})
	lines.append("مصرف آذوقه: غذا %d، آب %d" % [int(cons.get("food", 0)), int(cons.get("water", 0))])
	var ret: Dictionary = r.get("supplies_returned", {})
	var sl: Dictionary = r.get("supplies_lost", {})
	lines.append("آذوقه برگشتی به انبار: غذا %d، آب %d  |  آذوقه تلف‌شده: غذا %d، آب %d" % [
		int(ret.get("food", 0)), int(ret.get("water", 0)), int(sl.get("food", 0)), int(sl.get("water", 0))])
	if not ls.is_empty():
		var parts := []
		for k in ls:
			parts.append("%s %d" % [GameData.resource_name(str(k)), int(ls[k])])
		lines.append("غنیمت ذخیره‌شده: " + "، ".join(parts))
	else:
		lines.append("غنیمت ذخیره‌شده: ندارد")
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
	var repair_cost := int(r.get("repair_cost", 0))
	if repair_cost > 0:
		lines.append("تعمیر کشتی در بندر: حدود %d سکه" % repair_cost)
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
	var sel_cls := str(state.ships[selected_ship_id]["class"]) if state.ships.has(selected_ship_id) else "ship_steamboat"
	v.add_child(_build_ship_preview(sel_cls))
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
	var cls: String = GameData.resolve_ship_class(str(ship["class"]))
	var def: Dictionary = GameData.SHIPS[cls]
	var selected := sid == selected_ship_id
	var card := UiKit.panel(UiKit.COL_PANEL_LIGHT if selected else UiKit.COL_PANEL, UiKit.COL_GOLD if selected else UiKit.COL_BORDER, 2 if selected else 1)
	card.name = "ShipCard_%s" % sid
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = "برای انتخاب این کشتی کلیک کن"
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_card_click(ev):
			_select_ship(sid))
	var v := UiKit.vbox(3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var head := UiKit.hbox(8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	# آیکون جدید کشتی (۲۵۶×۲۵۶ PNG در assets/icons/ships/)
	head.add_child(ShipIcons.icon_rect(cls, 78.0))
	var head_col := UiKit.vbox(2)
	head_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_col)
	var title := "%s%s" % [str(def["name_fa"]), "   ✓ انتخاب‌شده" if selected else ""]
	head_col.add_child(UiKit.label(title, 18, UiKit.COL_GOLD if selected else UiKit.COL_TEXT))
	var badges := UiKit.hbox(8)
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_col.add_child(badges)
	badges.add_child(UiKit.label("ردهٔ قدرت: %d از ۵" % int(def.get("rank", 0)), 13, UiKit.COL_DIM))
	if bool(def.get("golden_shield", false)):
		var shield_lbl := UiKit.label("سپر طلایی", 13, UiKit.COL_GOLD)
		shield_lbl.name = "GoldenShieldBadge"
		badges.add_child(shield_lbl)
	head_col.add_child(UiKit.wrap_label("جان: %d  |  آسیب: %s" % [int(round(float(def["hull_hp"]))), GameData.ship_attack_text(cls)], 15, UiKit.COL_TEXT))
	head_col.add_child(UiKit.wrap_label(str(def.get("role_fa", "")), 13, UiKit.COL_DIM))
	var comps: Dictionary = ship["components"]
	var comp_parts := []
	for c in GameData.COMPONENTS:
		comp_parts.append("%s %d/%d" % [GameData.component_name(str(c)), int(round(float(comps.get(c, 0.0)))), int(round(state.max_component_hp(cls, str(c))))])
	v.add_child(UiKit.wrap_label("جان بدنه: %d/%d  |  سرعت پایه: %d گره  |  شتاب: %.2f  |  مانور: %d°/s  |  جرم: %d  |  شعاع برخورد: %d" % [
		int(round(float(comps.get("hull", 0.0)))), int(round(float(def["hull_hp"]))), int(def["speed_kn"]), float(def.get("acceleration", 0.0)),
		int(def.get("turning_speed", 0)), int(def.get("mass", 0)), int(def.get("collision_radius", 0))], 15))
	v.add_child(UiKit.wrap_label("زره: %s (%d٪ کاهش آسیب)  |  خدمه: %d/%d  |  جایگاه سلاح: %d  |  مهمات: %d  |  ظرفیت بار: %d/%d" % [
		str(def.get("armor_name_fa", def.get("armor", ""))), int(round(float(def.get("armor_reduction", 0.0)) * 100.0)),
		int(def["crew"]), int(def.get("crew_capacity", def["crew"])), int(def["weapon_slots"]), int(def["ammo_capacity"]),
		int(def["cargo"]), int(def.get("cargo_capacity", def["cargo"]))], 15))
	v.add_child(UiKit.wrap_label("ظرفیت آذوقه: %d  |  ظرفیت آب: %d  |  مصرف آذوقه/آب: %.1f/%.1f در دقیقه  |  تجهیزات: وزن %d، اثر بر سرعت %d٪" % [
		int(def.get("food_capacity", 0)), int(def.get("water_capacity", 0)),
		float(def.get("food_consumption_per_min", 0.0)), float(def.get("water_consumption_per_min", 0.0)),
		int(def.get("equipment_weight", 0)), int(round(float(def.get("equipment_speed_effect", 0.0)) * 100.0))], 15))
	v.add_child(UiKit.wrap_label("چابکی: %s" % str(def["agility_fa"]), 13, UiKit.COL_DIM))
	var wnames := []
	for wk in def["weapons"]:
		var wd: Dictionary = GameData.WEAPONS[str(wk)]
		wnames.append("%s (%d/%dث/%dم)" % [str(wd["name_fa"]), int(wd["damage"]), int(wd["reload"]), int(wd["range"])])
	if not wnames.is_empty():
		v.add_child(UiKit.wrap_label("سلاح‌ها: " + "، ".join(wnames), 14, UiKit.COL_DIM))
	v.add_child(UiKit.wrap_label("اجزا: " + "، ".join(comp_parts), 14, UiKit.COL_DIM))
	var btns := UiKit.hbox(8)
	btns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(btns)
	var missing := 0.0
	for c in GameData.COMPONENTS:
		missing += maxf(0.0, state.max_component_hp(cls, str(c)) - float(comps.get(c, 0.0)))
	var cost := Rewards.repair_cost(missing)
	var rep_btn := UiKit.button("تعمیر کامل (%d سکه)" % cost if missing > 0.0 else "سالم", 15, Vector2(200, 42))
	rep_btn.disabled = missing <= 0.0
	rep_btn.pressed.connect(func() -> void: _repair_ship(sid))
	btns.add_child(rep_btn)
	return card


## نشان کشتی تجاری بی‌طرف: جدا از دشمن (رنگ دریا و برچسب بی‌طرف، نه رنگ خطر دشمن).
func _build_traders_banner() -> Control:
	var p := UiKit.panel(UiKit.COL_PANEL, UiKit.COL_SEA, 1)
	p.name = "TradersBanner"
	var row := UiKit.hbox(8)
	p.add_child(row)
	for tk in GameData.TRADER_ORDER:
		var td: Dictionary = GameData.TRADER_SHIPS[str(tk)]
		row.add_child(ShipIcons.icon_rect(str(tk), 46.0))
		var col := UiKit.vbox(2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(UiKit.label(str(td.get("name_fa", tk)), 15, UiKit.COL_SEA))
		col.add_child(UiKit.wrap_label("%s  |  جان %d  |  سرعت %d گره  |  ظرفیت بار %d" % [
			str(td.get("badge_fa", "بی‌طرف")), int(td.get("hull_hp", 0)), int(td.get("speed_kn", 0)), int(td.get("cargo", 0))], 13, UiKit.COL_DIM))
	return p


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
	cards.add_child(_build_traders_banner())

	var need := state.planned_supplies(selected_ship_id, selected_mission_id)
	var can_load: bool = state.harbor.can_afford(need)
	var mission: Dictionary = GameData.MISSIONS[selected_mission_id]
	var ship_def: Dictionary = GameData.SHIPS[str(state.ships[selected_ship_id]["class"])]
	var storm_note := " + ۲۵٪ طوفان" if str(mission["weather"]) == "storm" else ""
	v.add_child(UiKit.wrap_label("راهنما: رنگ‌ها و گلوله‌ها را در سفر ببین؛ اگر در برد سلاح باشی خدمه خودکار شلیک می‌کنند و در پایان سفر ریز پاداش‌ها را می‌بینی.", 13, UiKit.COL_DIM))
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
	card.name = "MissionCard_%s" % mk
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = "برای انتخاب این مأموریت کلیک کن"
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_card_click(ev):
			_select_mission(mk))
	var v := UiKit.vbox(3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	v.add_child(UiKit.label("%s%s" % [str(m["name_fa"]), "   ✓ انتخاب‌شده" if selected else ""], 17, UiKit.COL_GOLD if selected else UiKit.COL_TEXT))
	v.add_child(UiKit.wrap_label("هدف: " + str(m.get("goal_fa", "")), 15, UiKit.COL_TEXT))
	v.add_child(UiKit.wrap_label(str(m.get("win_fa", "")), 14, UiKit.COL_GOOD))
	v.add_child(UiKit.wrap_label(str(m.get("lose_fa", "")), 13, UiKit.COL_WARN))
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
	v.add_child(UiKit.wrap_label("غنیمت پیروزی: " + "، ".join(lparts) + "  |  تجربه: %d" % int(m.get("xp", 0)), 14, UiKit.COL_DIM))
	v.add_child(UiKit.wrap_label(str(m["description_fa"]), 13, UiKit.COL_DIM))
	return card


## آیا رویداد کلیک چپ ماوس یا لمس روی کارت است؟ (برای انتخاب با کلیک روی خود کارت)
func _is_card_click(ev: InputEvent) -> bool:
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if ev is InputEventScreenTouch:
		var st: InputEventScreenTouch = ev
		return st.pressed
	return false


func _select_ship(sid: String) -> void:
	if sid == selected_ship_id or not state.ships.has(sid):
		return
	selected_ship_id = sid
	_build()


func _select_mission(mk: String) -> void:
	if mk == selected_mission_id or not GameData.MISSIONS.has(mk):
		return
	selected_mission_id = mk
	_build()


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
