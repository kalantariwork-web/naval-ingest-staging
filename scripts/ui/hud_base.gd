extends CanvasLayer
const JOYSTICK_SCRIPT := preload("res://scripts/ui/virtual_joystick.gd")
const COMPACT_ORDER := ["sail", "mast", "rudder", "deck", "magazine"]
const PANEL_MARGIN := 12.0
class Reticle extends Control:
	var color := Color(0.96, 0.96, 0.92, 0.92)
	var locked := false
	func _draw() -> void:
		var c := size * 0.5
		draw_arc(c, 17.0, 0.0, TAU, 32, Color(0.0, 0.0, 0.0, 0.55), 4.0, true)
		draw_arc(c, 17.0, 0.0, TAU, 32, color, 2.0, true)
		if locked:
			draw_arc(c, 25.0, 0.0, TAU, 32, Color(0.0, 0.0, 0.0, 0.45), 4.0, true)
			draw_arc(c, 25.0, 0.0, TAU, 32, color, 2.0, true)
		for d in [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]:
			draw_line(c + d * 9.0, c + d * 28.0, Color(0.0, 0.0, 0.0, 0.55), 4.0, true)
			draw_line(c + d * 9.0, c + d * 28.0, color, 2.0, true)
		draw_circle(c, 2.4, color)
class ShipArrow extends Control:
	var color := Color(0.35, 0.88, 0.45)
	func _init(p_color := Color(0.35, 0.88, 0.45)) -> void:
		color = p_color
		custom_minimum_size = Vector2(30, 30)
		size = Vector2(30, 30)
		pivot_offset = Vector2(15, 15)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var outer := PackedVector2Array([c + Vector2(0.0, -14.0), c + Vector2(12.0, 10.0), c + Vector2(0.0, 5.0), c + Vector2(-12.0, 10.0)])
		var inner := PackedVector2Array([c + Vector2(0.0, -10.5), c + Vector2(8.5, 7.5), c + Vector2(0.0, 3.5), c + Vector2(-8.5, 7.5)])
		draw_colored_polygon(outer, Color(0.03, 0.05, 0.07, 0.80))
		draw_colored_polygon(inner, color)
func _set_reticle_color(c: Color) -> void:
	if _reticle != null and _reticle.color != c:
		_reticle.color = c
		_reticle.queue_redraw()
func _set_reticle_locked(v: bool) -> void:
	if _reticle != null and _reticle.locked != v:
		_reticle.locked = v
		_reticle.queue_redraw()
var session: VoyageSession = null
var sea = null
var _root: Control = null
var _joystick: Control = null
var _ship_panel: PanelContainer = null
var _mission_panel: PanelContainer = null
var _target_panel: PanelContainer = null
var _log_panel: PanelContainer = null
var _log_label: Label = null
var _buttons_panel: PanelContainer = null
var _modal: Control = null
var _modal_kind := ""
var _overlay: Control = null
var _lbl_ship: Label = null
var _lbl_hull: Label = null
var _bar_hull: UiBar = null
var _comp_bars := {}
var _comp_labels := {}
var _lbl_speed: Label = null
var _lbl_clock: Label = null
var _lbl_supplies: Label = null
var _lbl_crew: Label = null
var _lbl_mission: Label = null
var _lbl_goal: Label = null
var _lbl_phase: Label = null
var _lbl_enemies: Label = null
var _lbl_port_dist: Label = null
var _lbl_weather: Label = null
var _lbl_weather_warning: Label = null
var _lbl_target: Label = null
var _bar_target: UiBar = null
var _lbl_target_range: Label = null
var _lbl_target_status: Label = null
var _lbl_target_info: Label = null
var _btn_sail: Button = null
var _btn_row: Button = null
var _btn_target: Button = null
var _btn_cam_lock: Button = null
var _btn_cam: Button = null
var _btn_help: Button = null
var _btn_exit: Button = null
var _gfx_btn: Button = null
var _audio_btn: Button = null
var _btn_board: Button = null
var _btn_balloon: Button = null
var _reload_panel: PanelContainer = null
var _reload_rows := []
var _dock_arrow: ShipArrow = null
var _enemy_arrow: ShipArrow = null
var _lbl_nav_arrow: Label = null
var _lbl_nav_dest: Label = null
var _lbl_nav_dist: Label = null
var _reticle: Reticle = null
var _lbl_reticle: Label = null
var _last_log_text := ""
func setup(p_session: VoyageSession, p_sea) -> void:
	session = p_session
	sea = p_sea
	_build()
func dismiss_tutorial() -> void:
	if _modal_kind == "tutorial" or _modal_kind == "help":
		_close_modal()
func is_modal_open() -> bool:
	return _modal != null
func _build() -> void:
	_root = Control.new()
	_root.name = "HudRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area()
	_root.resized.connect(_layout)
	if get_viewport() != null:
		get_viewport().size_changed.connect(_apply_safe_area)
	_gfx_btn = Button.new()
	_gfx_btn.text = "⚙"
	_gfx_btn.custom_minimum_size = Vector2(48, 48)
	_gfx_btn.pressed.connect(_open_graphics_settings)
	_root.add_child(_gfx_btn)
	_audio_btn = Button.new()
	_audio_btn.text = "♪"
	_audio_btn.custom_minimum_size = Vector2(48, 48)
	_audio_btn.pressed.connect(_open_audio_settings)
	_root.add_child(_audio_btn)
	var _settings_btn := Button.new()
	_settings_btn.text = "≡"
	_settings_btn.custom_minimum_size = Vector2(48, 48)
	_settings_btn.pressed.connect(_open_settings)
	_root.add_child(_settings_btn)
	_ship_panel = UiKit.panel()
	_ship_panel.custom_minimum_size.x = 340.0
	_ship_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ship_panel)
	var sl := UiKit.vbox(3)
	_ship_panel.add_child(sl)
	_lbl_ship = UiKit.label("", 17, UiKit.COL_GOLD)
	sl.add_child(_lbl_ship)
	var hrow := UiKit.hbox(8)
	var shield_icon := TextureRect.new()
	shield_icon.texture = load("res://assets/ui/shield-icon1.png")
	shield_icon.custom_minimum_size = Vector2(40, 40)
	shield_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shield_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shield_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hrow.add_child(shield_icon)
	hrow.add_child(UiKit.label("بدنه", 14, UiKit.COL_TEXT))
	_bar_hull = UiBar.new(UiKit.COL_GOOD, 15.0)
	hrow.add_child(_bar_hull)
	_lbl_hull = UiKit.label("", 13, UiKit.COL_TEXT)
	_lbl_hull.custom_minimum_size.x = 92
	hrow.add_child(_lbl_hull)
	sl.add_child(hrow)
	for c in COMPACT_ORDER:
		var row := UiKit.hbox(8)
		var name_lbl := UiKit.label(GameData.component_name(str(c)), 12, UiKit.COL_DIM)
		name_lbl.custom_minimum_size.x = 72
		row.add_child(name_lbl)
		var bar := UiBar.new(UiKit.COL_SEA, 8.0)
		row.add_child(bar)
		var val := UiKit.label("", 12, UiKit.COL_DIM)
		val.custom_minimum_size.x = 92
		row.add_child(val)
		_comp_bars[c] = bar
		_comp_labels[c] = val
		sl.add_child(row)
	_lbl_speed = UiKit.label("", 13, UiKit.COL_TEXT)
	sl.add_child(_lbl_speed)
	_lbl_clock = UiKit.label("", 13, UiKit.COL_DIM)
	sl.add_child(_lbl_clock)
	_lbl_supplies = UiKit.label("", 13, UiKit.COL_DIM)
	sl.add_child(_lbl_supplies)
	_lbl_crew = UiKit.label("", 13, UiKit.COL_DIM)
	sl.add_child(_lbl_crew)
	_mission_panel = UiKit.panel()
	_mission_panel.custom_minimum_size.x = 352.0
	_mission_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_mission_panel)
	var mv := UiKit.vbox(3)
	_mission_panel.add_child(mv)
	_lbl_mission = UiKit.label("", 17, UiKit.COL_GOLD)
	mv.add_child(_lbl_mission)
	_lbl_goal = UiKit.wrap_label("", 14, UiKit.COL_TEXT, 320.0)
	mv.add_child(_lbl_goal)
	_lbl_phase = UiKit.label("", 14, UiKit.COL_TEXT)
	mv.add_child(_lbl_phase)
	_lbl_enemies = UiKit.label("", 14, UiKit.COL_WARN)
	mv.add_child(_lbl_enemies)
	_lbl_port_dist = UiKit.label("", 13, UiKit.COL_DIM)
	mv.add_child(_lbl_port_dist)
	_lbl_weather = UiKit.label("", 13, UiKit.COL_SEA)
	mv.add_child(_lbl_weather)
	_lbl_weather_warning = UiKit.label("", 13, UiKit.COL_WARN)
	mv.add_child(_lbl_weather_warning)
	var nav_row := UiKit.hbox(6)
	mv.add_child(nav_row)
	_lbl_nav_arrow = UiKit.label("▲", 24, UiKit.COL_GOLD)
	_lbl_nav_arrow.custom_minimum_size = Vector2(36, 36)
	_lbl_nav_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_nav_arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_nav_arrow.pivot_offset = Vector2(18, 18)
	nav_row.add_child(_lbl_nav_arrow)
	var nav_col := UiKit.vbox(0)
	nav_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_row.add_child(nav_col)
	_lbl_nav_dest = UiKit.label("", 14, UiKit.COL_GOLD)
	nav_col.add_child(_lbl_nav_dest)
	_lbl_nav_dist = UiKit.wrap_label("", 13, UiKit.COL_TEXT, 270.0)
	nav_col.add_child(_lbl_nav_dist)
	_target_panel = UiKit.panel()
	_target_panel.custom_minimum_size.x = 330.0
	_target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_target_panel)
	var tv := UiKit.vbox(3)
	_target_panel.add_child(tv)
	tv.add_child(UiKit.label("هدف شلیک (خدمه خودکار شلیک می‌کنند)", 13, UiKit.COL_GOLD))
	_lbl_target = UiKit.label("", 16, UiKit.COL_TEXT)
	tv.add_child(_lbl_target)
	_bar_target = UiBar.new(UiKit.COL_BAD, 11.0)
	tv.add_child(_bar_target)
	_lbl_target_range = UiKit.label("", 13, UiKit.COL_DIM)
	tv.add_child(_lbl_target_range)
	_lbl_target_status = UiKit.label("", 13, UiKit.COL_GOOD)
	tv.add_child(_lbl_target_status)
	_lbl_target_info = UiKit.label("", 12, UiKit.COL_DIM)
	tv.add_child(_lbl_target_info)
	_joystick = JOYSTICK_SCRIPT.new()
	_joystick.name = "Joystick"
	_root.add_child(_joystick)
	_reticle = Reticle.new()
	_reticle.name = "Reticle"
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.size = Vector2(90, 90)
	_root.add_child(_reticle)
	_lbl_reticle = UiKit.label("", 14, UiKit.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_reticle.custom_minimum_size.x = 260.0
	_lbl_reticle.size = Vector2(260, 22)
	_root.add_child(_lbl_reticle)
	_dock_arrow = ShipArrow.new(Color(0.35, 0.88, 0.45))
	_dock_arrow.name = "DockArrow"
	_root.add_child(_dock_arrow)
	_enemy_arrow = ShipArrow.new(Color(0.96, 0.32, 0.28))
	_enemy_arrow.name = "EnemyArrow"
	_root.add_child(_enemy_arrow)
	_buttons_panel = UiKit.panel(UiKit.COL_PANEL, UiKit.COL_BORDER)
	_root.add_child(_buttons_panel)
	var bv := UiKit.vbox(8)
	_buttons_panel.add_child(bv)
	_btn_sail = UiKit.button("بادبان", 18, Vector2(200, 54))
	_btn_sail.pressed.connect(_toggle_sail)
	bv.add_child(_btn_sail)
	_btn_row = UiKit.button("پارو", 18, Vector2(200, 54))
	_btn_row.pressed.connect(_toggle_row)
	bv.add_child(_btn_row)
	_btn_target = UiKit.button("هدف بعدی", 18, Vector2(200, 54))
	_btn_target.pressed.connect(_next_target)
	bv.add_child(_btn_target)
	_btn_cam_lock = UiKit.button("قفل دوربین", 16, Vector2(200, 44))
	_btn_cam_lock.name = "CameraLockButton"
	_btn_cam_lock.pressed.connect(_toggle_camera_lock)
	bv.add_child(_btn_cam_lock)
	_btn_board = UiKit.button("تصرف", 18, Vector2(200, 54))
	_btn_board.name = "BoardButton"
	_btn_board.pressed.connect(_on_board_pressed)
	bv.add_child(_btn_board)
	_btn_balloon = UiKit.button(" بالن بمباران", 18, Vector2(200, 54))
	_btn_balloon.name = "BalloonButton"
	_btn_balloon.pressed.connect(_on_balloon_pressed)
	bv.add_child(_btn_balloon)
	var _btn_ext = UiKit.button("خاموش کن", 16, Vector2(200, 44))
	_btn_ext.pressed.connect(func() -> void:
		if session != null and session.player != null:
			if session.player.extinguish_fire():
				session.log_lines.append("دستور خاموش کردن آتش اجرا شد.")
			else:
				session.log_lines.append("آب کافی برای خاموش کردن نیست.")
	)
	bv.add_child(_btn_ext)
	var _btn_furl = UiKit.button("بادبان پایین", 16, Vector2(200, 44))
	_btn_furl.pressed.connect(func() -> void:
		if session != null and session.player != null:
			session.player.lower_sail()
			session.log_lines.append("بادبان پایین آورده شد.")
	)
	bv.add_child(_btn_furl)
	var _btn_cut = UiKit.button("طناب قطع", 16, Vector2(200, 44))
	_btn_cut.pressed.connect(func() -> void:
		if session != null and session.player != null:
			session.player.cut_rope()
			session.log_lines.append("طناب سوخته قطع شد.")
	)
	bv.add_child(_btn_cut)
	var _btn_boat = UiKit.button("قایق نجات", 16, Vector2(200, 44))
	_btn_boat.pressed.connect(func() -> void:
		if session != null and session.player != null:
			session.player.launch_lifeboat()
			session.log_lines.append("قایق نجات آماده شد.")
	)
	bv.add_child(_btn_boat)
	_btn_cam = UiKit.button("دوربین: پشت کشتی", 16, Vector2(200, 44))
	_btn_cam.pressed.connect(_reset_camera)
	bv.add_child(_btn_cam)
	_btn_exit = UiKit.button("خروج از سفر", 16, Vector2(200, 44))
	_btn_exit.pressed.connect(_open_exit_confirm)
	bv.add_child(_btn_exit)
	_btn_help = UiKit.button("؟", 20, Vector2(44, 40))
	_btn_help.name = "HelpSmallButton"
	_btn_help.tooltip_text = "راهنمای بازی"
	_btn_help.pressed.connect(_open_help)
	_root.add_child(_btn_help)
	_reload_panel = UiKit.panel(UiKit.COL_PANEL, UiKit.COL_BORDER)
	_reload_panel.name = "ReloadPanel"
	_reload_panel.custom_minimum_size.x = 310.0
	_reload_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_reload_panel)
	var rlv := UiKit.vbox(3)
	_reload_panel.add_child(rlv)
	rlv.add_child(UiKit.label("پر کردن دوبارهٔ توپ‌ها", 12, UiKit.COL_GOLD))
	_reload_rows.clear()
	var weapon_count := session.player.weapons.size() if session != null and session.player != null else 0
	for i in weapon_count:
		var wrow := UiKit.hbox(6)
		var wname := UiKit.label(str(session.player.weapons[i]["name_fa"]), 12, UiKit.COL_DIM)
		wname.custom_minimum_size.x = 78
		wrow.add_child(wname)
		var rbar := UiBar.new(UiKit.COL_GOOD, 8.0)
		wrow.add_child(rbar)
		var rst := UiKit.label("آماده", 12, UiKit.COL_GOOD)
		rst.custom_minimum_size.x = 150
		wrow.add_child(rst)
		rlv.add_child(wrow)
		_reload_rows.append({"bar": rbar, "label": rst})
	_log_panel = UiKit.panel(UiKit.COL_PANEL, UiKit.COL_BORDER)
	_log_panel.custom_minimum_size.x = 430.0
	_log_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_log_panel)
	var lv := UiKit.vbox(0)
	_log_panel.add_child(lv)
	lv.add_child(UiKit.label("گزارش نبرد", 12, UiKit.COL_GOLD))
	_log_label = UiKit.wrap_label("", 12, UiKit.COL_DIM, 400.0)
	lv.add_child(_log_label)
	_layout()
func _layout() -> void:
	if _root == null:
		return
	var vp := _root.size
	for p in [_ship_panel, _mission_panel, _target_panel, _buttons_panel, _log_panel, _reload_panel]:
		if p != null:
			p.size = p.get_combined_minimum_size()
	if _ship_panel != null:
		_ship_panel.position = Vector2(PANEL_MARGIN, PANEL_MARGIN)
	if _mission_panel != null:
		_mission_panel.position = Vector2(vp.x - _mission_panel.size.x - PANEL_MARGIN, PANEL_MARGIN)
	if _target_panel != null:
		_target_panel.position = Vector2(vp.x * 0.5 - _target_panel.size.x * 0.5, PANEL_MARGIN)
	if _buttons_panel != null:
		_buttons_panel.position = Vector2(vp.x - _buttons_panel.size.x - PANEL_MARGIN, vp.y - _buttons_panel.size.y - PANEL_MARGIN)
	if _reload_panel != null and _buttons_panel != null:
		_reload_panel.position = Vector2(vp.x - _reload_panel.size.x - PANEL_MARGIN, _buttons_panel.position.y - _reload_panel.size.y - 8.0)
	if _btn_help != null and _mission_panel != null:
		_btn_help.position = Vector2(vp.x - _btn_help.size.x - PANEL_MARGIN, _mission_panel.position.y + _mission_panel.size.y + 8.0)
	if _gfx_btn != null:
		_gfx_btn.position = Vector2(PANEL_MARGIN, vp.y - _gfx_btn.size.y - PANEL_MARGIN)
	if _audio_btn != null:
		_audio_btn.position = Vector2(PANEL_MARGIN, vp.y - _gfx_btn.size.y - _audio_btn.size.y - PANEL_MARGIN - 8.0)
	if _joystick != null:
		_joystick.position = Vector2.ZERO
		if _joystick.size != Vector2(vp.x * 0.5, vp.y):
			_joystick.size = Vector2(vp.x * 0.5, vp.y)
			_joystick.queue_redraw()
	if _reticle != null:
		_reticle.position = Vector2(vp.x * 0.5 - 45.0, vp.y * 0.5 - 45.0)
	if _lbl_reticle != null:
		_lbl_reticle.position = Vector2(vp.x * 0.5 - 130.0, vp.y * 0.5 + 52.0)
	if _log_panel != null:
		_log_panel.position = Vector2(vp.x * 0.5 - _log_panel.size.x * 0.5, vp.y - _log_panel.size.y - PANEL_MARGIN)

func _toggle_sail() -> void:
	if session == null or not session.player.alive:
		return
	session.player.cycle_sail()
func _toggle_row() -> void:
	if session == null or not session.player.alive:
		return
	session.player.rowing = not session.player.rowing
func _next_target() -> void:
	if session == null or not session.player.alive:
		return
	session.select_next_target()
	if sea != null and sea.has_method("aim_at_enemy"):
		sea.aim_at_enemy(session.player.target)
	if sea != null and sea.has_method("camera_lock_enabled") and sea.camera_lock_enabled() and session.player.target != null:
		sea.lock_camera_on_enemy(session.player.target)
func _reset_camera() -> void:
	if sea != null and sea.has_method("reset_camera"):
		sea.reset_camera()

func _toggle_camera_lock() -> void:
	if session == null or sea == null:
		return
	var t: ShipSim = session.player.target
	if t == null or not t.alive:
		t = session.nearest_alive_enemy()
	if sea.has_method("toggle_camera_lock"):
		sea.toggle_camera_lock(t)

func _on_balloon_pressed() -> void:
	pass

func _open_tutorial() -> void:
	var mission: Dictionary = session.mission
	var body := HelpText.tutorial_text(true, session.mission_goal_text(), session.mission_win_text(), session.mission_lose_text())
	_show_modal("tutorial", "راهنمای سفر — %s" % str(mission.get("name_fa", "")), body, "بستن")
func _open_help() -> void:
	if _overlay != null or _modal != null:
		return
	var lines := HelpText.guide_lines(true, session.mission_goal_text(), session.mission_win_text(), session.mission_lose_text())
	_show_modal("help", "راهنمای بازی", "\n".join(lines), "بستن")
func _open_exit_confirm() -> void:
	if _overlay != null or _modal != null or session == null or session.finished:
		return
	_modal_kind = "exit"
	session.paused = true
	_modal = Control.new()
	_modal.name = "Modal_exit"
	_root.add_child(_modal)
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.60)
	_modal.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := UiKit.panel(UiKit.COL_PANEL, UiKit.COL_GOLD, 2)
	panel.custom_minimum_size.x = 560.0
	center.add_child(panel)
	var v := UiKit.vbox(10)
	panel.add_child(v)
	v.add_child(UiKit.wrap_label("از سفر خارج می‌شوی؟", 21, UiKit.COL_GOLD, 520.0))
	v.add_child(UiKit.wrap_label("این سفر ناتمام رها می‌شود و طبق قواعد بازگشت بدون پیروزی حساب می‌شود: غنیمت و تجربه‌ای نمی‌گیری، آذوقهٔ مصرف‌شده کم می‌شود و به بندر برمی‌گردی.", 15, UiKit.COL_TEXT, 520.0))
	var row := UiKit.hbox(8)
	v.add_child(row)
	var yes_btn := UiKit.button("بله، خارج شو", 18, Vector2(220, 52))
	yes_btn.name = "ExitConfirmButton"
	yes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes_btn.pressed.connect(_confirm_exit)
	row.add_child(yes_btn)
	var no_btn := UiKit.button("ادامهٔ سفر", 18, Vector2(220, 52))
	no_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no_btn.pressed.connect(_close_modal)
	row.add_child(no_btn)
func _confirm_exit() -> void:
	if session == null:
		return
	if not session.finished:
		session.abandon_voyage()
	_close_modal(false)
	if sea != null:
		sea.confirm_voyage_end()
func _show_modal(kind: String, title: String, body: String, button_text: String) -> void:
	if _modal != null:
		_close_modal()
	_modal_kind = kind
	if session != null:
		session.paused = true
	_modal = Control.new()
	_modal.name = "Modal_%s" % kind
	_root.add_child(_modal)
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.55)
	_modal.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := UiKit.panel(UiKit.COL_PANEL, UiKit.COL_GOLD, 2)
	panel.custom_minimum_size.x = 640.0
	center.add_child(panel)
	var v := UiKit.vbox(10)
	panel.add_child(v)
	v.add_child(UiKit.wrap_label(title, 21, UiKit.COL_GOLD, 600.0))
	v.add_child(UiKit.wrap_label(body, 15, UiKit.COL_TEXT, 600.0))
	var row := UiKit.hbox(8)
	v.add_child(row)
	var btn := UiKit.button(button_text, 19, Vector2(220, 54))
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(_close_modal)
	row.add_child(btn)
func _close_modal(allow_unpause := true) -> void:
	if _modal != null:
		_modal.queue_free()
		_modal = null
	_modal_kind = ""
	if session != null and not session.finished:
		session.paused = false if allow_unpause else session.paused
func _on_board_pressed() -> void:
	pass


func _fmt_resources(d: Dictionary) -> String:
	var parts := []
	for r in GameData.RESOURCES:
		if d.has(r) and int(d[r]) > 0:
			parts.append("%s %d" % [GameData.resource_name(str(r)), int(d[r])])
	for k in d:
		if not GameData.RESOURCES.has(str(k)) and int(d[k]) > 0:
			parts.append("%s %d" % [str(k), int(d[k])])
	return "، ".join(parts)

func _open_graphics_settings() -> void:
	var overlay = load("res://scripts/ui/graphics_settings.gd").new()
	overlay.changed.connect(func():
		if sea != null and sea.has_method("apply_quality"):
			sea.apply_quality()
	)
	add_child(overlay)
	_overlay = overlay
	if overlay.has_signal("closed"):
		overlay.closed.connect(func():
			if _overlay == overlay:
				_overlay = null
		)

func _open_audio_settings() -> void:
	var overlay = load("res://scripts/ui/audio_settings.gd").new()
	add_child(overlay)
	_overlay = overlay
	if overlay.has_signal("closed"):
		overlay.closed.connect(func():
			if _overlay == overlay:
				_overlay = null
		)

func _open_settings() -> void:
	var overlay = load("res://scripts/ui/settings.gd").new()
	add_child(overlay)
	_overlay = overlay
	if overlay.has_signal("closed"):
		overlay.closed.connect(func():
			if _overlay == overlay:
				_overlay = null
		)

func close_top_panel() -> bool:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
		return true
	if _modal != null:
		_close_modal()
		return true
	return false

func _apply_safe_area() -> void:
	if _root == null:
		return
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.window_get_size()
	if screen.x <= 0:
		screen.x = 1280
	if screen.y <= 0:
		screen.y = 720
	_root.offset_left = max(0, safe.position.x)
	_root.offset_top = max(0, safe.position.y)
	_root.offset_right = -max(0, screen.x - safe.end.x)
	_root.offset_bottom = -max(0, screen.y - safe.end.y)
