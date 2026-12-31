extends Control
## منوی تنظیمات گرافیک: ULTRA / HIGH / LOW + Auto Quality.
## به صورت overlay روی هر صحنه باز می‌شود.

signal closed
signal changed

var _q := QualitySettings.new()
var _title: Label = null
var _buttons: Array = []
var _auto_btn: Button = null
var _status: Label = null

func _ready() -> void:
	_q = QualitySettings.new()
	_build()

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
	panel.custom_minimum_size = Vector2(360, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(_label("تنظیمات گرافیک", 20, Color(0.95, 0.85, 0.5)))
	v.add_child(_label("سطح کیفیت:", 15))
	var names := ["بسیار بالا (ULTRA)", "بالا (HIGH)", "پایین (LOW)"]
	var levels := [QualitySettings.LEVEL_ULTRA, QualitySettings.LEVEL_HIGH, QualitySettings.LEVEL_LOW]
	for i in 3:
		var b := Button.new()
		b.text = names[i]
		b.custom_minimum_size = Vector2(320, 46)
		b.pressed.connect(_on_level.bind(levels[i]))
		v.add_child(b)
		_buttons.append(b)
	_auto_btn = Button.new()
	_auto_btn.text = "کیفیت خودکار (Auto)"
	_auto_btn.custom_minimum_size = Vector2(320, 46)
	_auto_btn.toggle_mode = true
	_auto_btn.button_pressed = _q.auto_quality
	_auto_btn.toggled.connect(_on_auto)
	v.add_child(_auto_btn)
	_status = _label("", 13, Color(0.7, 0.9, 0.7))
	v.add_child(_status)
	var close := Button.new()
	close.text = "بستن"
	close.custom_minimum_size = Vector2(320, 46)
	close.pressed.connect(_close)
	v.add_child(close)
	_refresh()

func _label(text: String, size: int, col: Color = Color(0.9, 0.9, 0.9)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _refresh() -> void:
	for i in _buttons.size():
		var b: Button = _buttons[i]
		var lvl := [QualitySettings.LEVEL_ULTRA, QualitySettings.LEVEL_HIGH, QualitySettings.LEVEL_LOW][i]
		b.disabled = (lvl == _q.level)
		if lvl == _q.level:
			b.text = b.text.replace(" ✓", "") + " ✓"
		else:
			b.text = b.text.replace(" ✓", "")
	_status.text = "سطح فعلی: %s" % str(QualitySettings.LEVEL_NAMES_FA[_q.level])

func _on_level(lvl: int) -> void:
	_q.set_level(lvl)
	_q.auto_quality = false
	_q.auto = false
	_q.save_settings()
	changed.emit()
	_refresh()

func _on_auto(on: bool) -> void:
	_q.auto_quality = on
	_q.auto = on
	_q.save_settings()
	changed.emit()

func _close() -> void:
	closed.emit()
	queue_free()

func quality() -> QualitySettings:
	return _q
