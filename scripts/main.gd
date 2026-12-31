extends Node
## صحنه اصلی: چرخه بازی را می‌گرداند:
## بندر (انتخاب کشتی و مأموریت، بارگیری) → سفر و نبرد → بازگشت به بندر (غنیمت، تعمیر) → ذخیره.

const PORT_SCENE := preload("res://scenes/port/Port.tscn")
const SEA_SCENE := preload("res://scenes/sea/Sea.tscn")
const PORT_UI_SCENE := preload("res://scenes/ui/PortUI.tscn")
const HUD_SCENE := preload("res://scenes/ui/HUD.tscn")

var state: GameState = null
var _world: Node = null
var _ui: CanvasLayer = null
var _voyage_mission_id := ""
var _voyage_ship_id := ""
var _in_port := true
# گزارش نهایی سفر که به‌محض پایان سفر محاسبه می‌شود تا HUD پاداش‌ها را نشان دهد.
var _pending_report: Dictionary = {}
var _autosave_timer := 0.0
var _debug_overlay = null
var _system_paused := false
var _quit_dialog: Control = null


func _ready() -> void:
	# فونت فارسی از فونت‌های سیستمی؛ رابط کاربری با کد ساخته می‌شود و از همین فونت استفاده می‌کند.
	ThemeDB.fallback_font = UiKit.ui_font()
	state = SaveManager.load_state()
	if state == null:
		state = GameState.new_game()
	_debug_overlay = load("res://scripts/ui/debug_overlay.gd").new()
	add_child(_debug_overlay)
	print("[Naval] وضعیت بازی آماده است. بازیکن: %s | بندر: %s" % [str(state.player.get("id", "")), state.harbor.id])
	if _has_resumable_voyage():
		_resume_voyage()
	else:
		_show_port({})
	_autosave_timer = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if state != null:
			if not _in_port and _world != null and ("session" in _world) and _world.session != null:
				state.voyage = _world.session.to_dict()
			SaveManager.save_state(state)
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_pause_for_background()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_resume_from_background()


func _clear_stage() -> void:
	if _world != null:
		remove_child(_world)
		_world.queue_free()
		_world = null
	if _ui != null:
		remove_child(_ui)
		_ui.queue_free()
		_ui = null


func _has_resumable_voyage() -> bool:
	if state == null or str(state.current_mission_id) == "" or not (state.voyage is Dictionary) or (state.voyage as Dictionary).is_empty():
		return false
	return state.ships.has(state.active_ship_id)

func _resume_voyage() -> void:
	_voyage_mission_id = str(state.current_mission_id)
	_voyage_ship_id = str(state.active_ship_id)
	_pending_report = {}
	_clear_stage()
	_in_port = false
	var session := VoyageSession.new()
	session.from_dict(state.voyage, state, _voyage_ship_id)
	session.voyage_finished.connect(_on_session_voyage_finished)
	var sea = SEA_SCENE.instantiate()
	_world = sea
	add_child(sea)
	sea.setup(session)
	sea.voyage_finished.connect(_on_voyage_finished)
	var hud = HUD_SCENE.instantiate()
	_ui = hud
	add_child(hud)
	hud.setup(session, sea)

func _process(delta: float) -> void:
	if _in_port or state == null or _world == null or not ("session" in _world) or _world.session == null:
		return
	_autosave_timer += delta
	if _autosave_timer >= 15.0:
		_autosave_timer = 0.0
		state.voyage = _world.session.to_dict()
		SaveManager.autosave(state)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_BACK or event.keycode == KEY_ESCAPE or event.is_action("ui_cancel"):
			handle_back_button()
			get_viewport().set_input_as_handled()

func handle_back_button() -> void:
	android_back()

func android_back() -> void:
	if _ui != null and _ui.has_method("close_top_panel") and _ui.close_top_panel():
		return
	if _quit_dialog != null:
		_quit_dialog.queue_free()
		_quit_dialog = null
		return
	if _ui != null and _ui.has_method("is_modal_open") and _ui.is_modal_open():
		if _ui.has_method("_close_modal"):
			_ui._close_modal()
		return
	if not _in_port:
		if _ui != null and _ui.has_method("_confirm_exit"):
			_ui._confirm_exit()
		return
	_show_quit_confirm()

func on_back_pressed() -> void:
	android_back()

func _show_quit_confirm() -> void:
	if _quit_dialog != null:
		return
	_quit_dialog = Control.new()
	_quit_dialog.name = "QuitConfirm"
	add_child(_quit_dialog)
	_quit_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quit_dialog.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quit_dialog.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := Label.new()
	title.text = "خروج از بازی؟"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	v.add_child(title)
	var row := HBoxContainer.new()
	v.add_child(row)
	var yes := Button.new()
	yes.text = "بله"
	yes.pressed.connect(func(): get_tree().quit())
	row.add_child(yes)
	var no := Button.new()
	no.text = "خیر"
	no.pressed.connect(func():
		if _quit_dialog != null:
			_quit_dialog.queue_free()
			_quit_dialog = null
	)
	row.add_child(no)

func _pause_for_background() -> void:
	if _system_paused:
		return
	_system_paused = true
	if state != null:
		if not _in_port and _world != null and ("session" in _world) and _world.session != null:
			state.voyage = _world.session.to_dict()
		SaveManager.save_state(state)
	if get_tree() != null:
		get_tree().paused = true
	_set_audio_paused(true)

func _resume_from_background() -> void:
	if not _system_paused:
		return
	_system_paused = false
	if get_tree() != null:
		get_tree().paused = false
	_set_audio_paused(false)

func _set_audio_paused(paused: bool) -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, paused)

func _show_port(report: Dictionary) -> void:
	_clear_stage()
	_in_port = true
	var port = PORT_SCENE.instantiate()
	_world = port
	add_child(port)
	var ui = PORT_UI_SCENE.instantiate()
	_ui = ui
	add_child(ui)
	ui.setup(state, report)
	ui.port_scene = port
	ui.voyage_requested.connect(_on_voyage_requested)
	ui.save_requested.connect(_on_save_requested)
	SaveManager.save_state(state)


func _on_save_requested() -> void:
	var ok := SaveManager.save_state(state)
	if _ui != null and _ui.has_method("set_message"):
		_ui.set_message("بازی ذخیره شد." if ok else "ذخیره بازی ناموفق بود.")


func _on_voyage_requested(mission_key: String, ship_id: String, food_amount: int = -1, water_amount: int = -1) -> void:
	# ذخیره قبل از بارگیری: اگر بازی وسط سفر بسته شود، بازگشت به بندر با انبار کامل است.
	SaveManager.save_state(state)
	var res := state.load_supplies(ship_id, mission_key, food_amount, water_amount)
	if not bool(res.get("ok", false)):
		if _ui != null and _ui.has_method("set_message"):
			_ui.set_message("بارگیری ناموفق: %s" % str(res.get("reason", "")))
		return
	_start_voyage(mission_key, ship_id)


func _start_voyage(mission_key: String, ship_id: String) -> void:
	_voyage_mission_id = mission_key
	_voyage_ship_id = ship_id
	_pending_report = {}
	_clear_stage()
	_in_port = false
	var session := VoyageSession.new()
	session.start(mission_key, state, ship_id)
	session.voyage_finished.connect(_on_session_voyage_finished)
	var sea = SEA_SCENE.instantiate()
	_world = sea
	add_child(sea)
	sea.setup(session)
	sea.voyage_finished.connect(_on_voyage_finished)
	var hud = HUD_SCENE.instantiate()
	_ui = hud
	add_child(hud)
	hud.setup(session, sea)


## به‌محض پایان سفر (پیش از فشردن «بازگشت به بندر»): اعمال نتیجه روی وضعیت و ساختن گزارش.
## نتیجه در sea.settlement می‌آید تا صفحه پایان سفر پاداش‌ها را نشان دهد.
func _on_session_voyage_finished(result: Dictionary) -> void:
	if _pending_report.is_empty():
		_pending_report = state.apply_voyage_result(_voyage_mission_id, _voyage_ship_id, result, result.get("end_components", {}))
	if _world != null and "settlement" in _world:
		_world.settlement = _pending_report


func _on_voyage_finished(result: Dictionary) -> void:
	var report: Dictionary = _pending_report
	if report.is_empty():
		report = state.apply_voyage_result(_voyage_mission_id, _voyage_ship_id, result, result.get("end_components", {}))
	_pending_report = {}
	state.voyage = {}
	state.current_mission_id = ""
	print("[Naval] پایان سفر: %s | غنیمت ذخیره‌شده: %s" % [str(report.get("outcome", "")), str(report.get("loot_stored", {}))])
	_show_port(report)
