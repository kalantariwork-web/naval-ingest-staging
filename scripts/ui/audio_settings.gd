extends Control
## منوی تنظیمات صدا: روشن/خاموش، بلندی موسیقی، محیط، افکت و رابط.

signal closed

var _am = null

func _ready() -> void:
	_am = _find_audio_manager()
	_build()

func _find_audio_manager():
	var root = get_tree().root
	var stack := [root]
	while not stack.is_empty():
		var n = stack.pop_back()
		if n.get_class() == "AudioManager" or n.get_script() != null and str(n.get_script().resource_path).ends_with("audio_manager.gd"):
			return n
		for c in n.get_children():
			stack.append(c)
	return null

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
	v.add_child(_label("تنظیمات صدا", 20, Color(0.95, 0.85, 0.5)))
	var mute := CheckButton.new()
	mute.text = "صدای کلی"
	mute.button_pressed = not (_am != null and bool(_am._settings.get("muted", false)))
	mute.toggled.connect(func(on: bool) -> void:
		if _am != null:
			_am.set_muted(not on)
	)
	v.add_child(mute)
	var groups := [["master", "کلی"], ["music", "موسیقی"], ["ambient", "محیط"], ["sfx", "افکت"], ["ui", "رابط"]]
	for g in groups:
		var row := HBoxContainer.new()
		v.add_child(row)
		row.add_child(_label(g[1], 14))
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		if _am != null:
			slider.value = float(_am._settings.get(g[0], 0.7))
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(func(val: float) -> void:
			if _am != null:
				_am.set_volume(g[0], val)
		)
		row.add_child(slider)
	var close := Button.new()
	close.text = "بستن"
	close.custom_minimum_size = Vector2(320, 46)
	close.pressed.connect(_close)
	v.add_child(close)

func _label(text: String, size: int, col: Color = Color(0.9, 0.9, 0.9)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func _close() -> void:
	closed.emit()
	queue_free()