extends Control
## صفحهٔ تنظیمات ساده: کیفیت، صدا، زبان، پنل آمار.

class_name Settings

signal closed
signal changed

var _quality: QualityManager = null
var _audio = null
var _debug_enabled: bool = false
var _language: String = "fa"
var _ui_loaded: bool = false

const UI_SETTINGS_PATH := "user://naval_ui_settings.cfg"

func _ready() -> void:
	_ensure_quality()
	_ensure_audio()
	_load_ui_settings()
	_build()

func _ensure_quality() -> void:
	if _quality == null:
		_quality = QualityManager.new()
		var loaded := _quality.load_settings()
		if not loaded:
			_quality.detect_hardware()
			_quality.choose_initial_quality()
			_quality.save_settings()

func _ensure_audio() -> void:
	if _audio == null:
		_audio = AudioManager.new()
		_audio.load_settings()

func _load_ui_settings() -> void:
	if _ui_loaded:
		return
	_ui_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(UI_SETTINGS_PATH) == OK:
		_debug_enabled = bool(cfg.get_value("ui", "debug_overlay", false))
		_language = str(cfg.get_value("ui", "language", "fa"))

func _save_ui_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ui", "debug_overlay", _debug_enabled)
	cfg.set_value("ui", "language", _language)
	cfg.save(UI_SETTINGS_PATH)

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(_label("تنظیمات", 20, Color(0.95, 0.85, 0.5)))
	# Quality
	v.add_child(_label("کیفیت گرافیک", 15))
	var auto_btn := CheckButton.new()
	auto_btn.text = "کیفیت خودکار"
	auto_btn.button_pressed = (_quality.mode == "auto")
	auto_btn.toggled.connect(func(on: bool) -> void:
		if on:
			_quality.set_auto()
		else:
			_quality.set_manual()
		_save_quality()
		changed.emit()
		_refresh_quality()
	)
	v.add_child(auto_btn)
	for i in QualityManager.LEVEL_ORDER.size():
		var lvl_name: String = QualityManager.LEVEL_ORDER[i]
		var fa: String = str(GameData.GRAPHICS_LEVELS[lvl_name].get("name_fa", lvl_name))
		var b := Button.new()
		b.text = fa
		b.custom_minimum_size = Vector2(360, 42)
		b.pressed.connect(_on_quality_level.bind(i))
		v.add_child(b)
	var return_auto := Button.new()
	return_auto.text = "بازگشت به خودکار"
	return_auto.custom_minimum_size = Vector2(360, 42)
	return_auto.pressed.connect(func() -> void:
		_quality.set_auto()
		_save_quality()
		changed.emit()
		_refresh_quality()
		_build() # rebuild to refresh; simple
	)
	v.add_child(return_auto)
	# Debug overlay
	var debug_btn := CheckButton.new()
	debug_btn.text = "نمایش پنل آمار"
	debug_btn.button_pressed = _debug_enabled
	debug_btn.toggled.connect(func(on: bool) -> void:
		_debug_enabled = on
		_save_ui_settings()
		changed.emit()
	)
	v.add_child(debug_btn)
	# Audio
	v.add_child(_label("صدا", 15))
	for group in ["master", "music", "sfx"]:
		var row := HBoxContainer.new()
		v.add_child(row)
		row.add_child(_label(group, 14))
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(_audio._settings.get(group, 0.7))
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(func(val: float) -> void:
			_audio.set_volume(group, val)
			changed.emit()
		)
		row.add_child(slider)
	var mute := CheckButton.new()
	mute.text = "بی‌صدا"
	mute.button_pressed = bool(_audio._settings.get("muted", false))
	mute.toggled.connect(func(on: bool) -> void:
		_audio.set_muted(on)
		changed.emit()
	)
	v.add_child(mute)
	# Language
	v.add_child(_label("زبان", 15))
	var lang := OptionButton.new()
	lang.add_item("فارسی", 0)
	lang.add_item("English", 1)
	lang.selected = 0 if _language == "fa" else 1
	lang.item_selected.connect(func(idx: int) -> void:
		_language = "fa" if idx == 0 else "en"
		_save_ui_settings()
		changed.emit()
	)
	v.add_child(lang)
	v.add_child(_label("سقف FPS", 15))
	var fps_row := HBoxContainer.new()
	v.add_child(fps_row)
	for cap in [30, 60]:
		var b := Button.new()
		b.text = str(cap)
		b.custom_minimum_size = Vector2(170, 42)
		b.pressed.connect(func() -> void:
			_ensure_quality()
			_quality.set_fps_cap(cap)
			changed.emit()
		)
		fps_row.add_child(b)
	var close := Button.new()
	close.text = "بستن"
	close.custom_minimum_size = Vector2(360, 42)
	close.pressed.connect(_close)
	v.add_child(close)

func _label(text: String, size: int, col: Color = Color(0.9, 0.9, 0.9)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func _on_quality_level(idx: int) -> void:
	_quality.set_level(idx)
	_quality.set_manual()
	_save_quality()
	changed.emit()
	_refresh_quality()

func _save_quality() -> void:
	_quality.save_settings()

func _refresh_quality() -> void:
	pass

func _close() -> void:
	closed.emit()
	queue_free()

# Public API for tests and callers.
func set_quality_level(v: int) -> void:
	_ensure_quality()
	_quality.set_level(v)
	_quality.set_manual()
	_save_quality()

func set_quality(v) -> void:
	_ensure_quality()
	_quality.set_quality(v)
	_quality.set_manual()
	_save_quality()

func quality_level() -> int:
	_ensure_quality()
	_load_ui_settings()
	return _quality.current_level

func auto_quality() -> bool:
	_ensure_quality()
	return _quality.mode == "auto"

func set_auto_quality(on: bool) -> void:
	_ensure_quality()
	if on:
		_quality.set_auto()
	else:
		_quality.set_manual()
	_save_quality()

func return_to_auto() -> void:
	_ensure_quality()
	_quality.set_auto()
	_save_quality()

func set_fps_cap(value: int) -> void:
	_ensure_quality()
	_quality.set_fps_cap(value)

func fps_cap() -> int:
	_ensure_quality()
	return _quality.fps_cap

func set_audio_volume(group: String, value: float) -> void:
	_ensure_audio()
	_audio.set_volume(group, value)

func get_audio_volume(group: String) -> float:
	_ensure_audio()
	return float(_audio._settings.get(group, 0.0))

func set_muted(muted: bool) -> void:
	_ensure_audio()
	_audio.set_muted(muted)

func muted() -> bool:
	_ensure_audio()
	return bool(_audio._settings.get("muted", false))

func set_language(lang: String) -> void:
	_language = lang
	_save_ui_settings()

func language() -> String:
	_load_ui_settings()
	return _language

func set_debug_overlay_enabled(on: bool) -> void:
	_load_ui_settings()
	_debug_enabled = on
	_save_ui_settings()

func debug_overlay_enabled() -> bool:
	_load_ui_settings()
	return _debug_enabled

func quality() -> QualityManager:
	_ensure_quality()
	return _quality

func audio() -> Variant:
	_ensure_audio()
	return _audio