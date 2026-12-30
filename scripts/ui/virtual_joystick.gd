extends Control
## جوی‌استیک شناور برای کل نیمهٔ چپ صفحه (سبک PUBG):
## هر جا انگشت/ماوس روی نیمهٔ چپ گذاشته شود، دایرهٔ جوی‌استیک همان‌جا ظاهر می‌شود
## و کشیدن انگشت (بدون محدودیت به دایرهٔ کوچک) جهت و مقدار فرمان را می‌دهد.
## value (افقی): ۱- چرخش به چپ تا ۱+ چرخش به راست. axis.y عمودی: ۱- جلو، ۱+ عقب/کاهش سرعت.

var radius := 92.0
var knob_radius := 38.0
## مؤلفهٔ افقی (چرخش کشتی): -۱ تا +۱ — سازگار با کد قبلی.
var value := 0.0
## بردار کامل جوی‌استیک: x چرخش، y جلو/عقب (منفی = جلو).
var axis := Vector2.ZERO
var _active := false
var _touch_index := -1
var _base_pos := Vector2.ZERO
var _knob_pos := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	# کل نیمهٔ چپ صفحه؛ اندازه و مکان در _layout هر فریم تنظیم می‌شود.
	set_anchors_preset(Control.PRESET_TOP_LEFT)


func _local_pos(global_pos: Vector2) -> Vector2:
	return global_pos - global_position


## به‌روزرسانی جوی‌استیک از موقعیت انگشت (مختصات محلی کنترل).
func set_touch_pos(local_pos: Vector2) -> void:
	if not _active:
		_active = true
		_base_pos = local_pos
	var delta := local_pos - _base_pos
	var max_r := radius - knob_radius * 0.35
	var clamped := delta.limit_length(max_r)
	_knob_pos = clamped
	axis = clamped / max_r
	value = clampf(axis.x, -1.0, 1.0)
	queue_redraw()


func _release() -> void:
	_active = false
	_touch_index = -1
	value = 0.0
	axis = Vector2.ZERO
	_knob_pos = Vector2.ZERO
	queue_redraw()


func is_active() -> bool:
	return _active


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not _active:
			_active = true
			_touch_index = st.index
			_base_pos = _local_pos(st.position)
			set_touch_pos(_local_pos(st.position))
			accept_event()
		elif not st.pressed and _active and st.index == _touch_index:
			_release()
			accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _active and sd.index == _touch_index:
			set_touch_pos(_local_pos(sd.position))
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and not _active:
				_active = true
				_touch_index = -1
				_base_pos = _local_pos(mb.position)
				set_touch_pos(_local_pos(mb.position))
				accept_event()
			elif not mb.pressed and _active and _touch_index == -1:
				_release()
				accept_event()
	elif event is InputEventMouseMotion:
		if _active and _touch_index == -1:
			set_touch_pos(_local_pos((event as InputEventMouseMotion).position))
			accept_event()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var c := _base_pos if _active else Vector2(size.x * 0.28, size.y * 0.72)
	var alpha := 1.0 if _active else 0.45
	draw_circle(c, radius, Color(0.05, 0.10, 0.14, 0.50 * alpha))
	draw_arc(c, radius, 0.0, TAU, 48, Color(0.55, 0.75, 0.85, 0.85 * alpha), 2.0, true)
	draw_line(c + Vector2(-radius * 0.65, 0.0), c + Vector2(radius * 0.65, 0.0), Color(0.55, 0.75, 0.85, 0.28 * alpha), 2.0, true)
	draw_line(c + Vector2(0.0, -radius * 0.5), c + Vector2(0.0, radius * 0.5), Color(0.55, 0.75, 0.85, 0.28 * alpha), 2.0, true)
	var kp := c + _knob_pos
	draw_circle(kp, knob_radius, Color(0.95, 0.78, 0.35, 0.92) if _active else Color(0.75, 0.82, 0.86, 0.70))
	draw_arc(kp, knob_radius, 0.0, TAU, 32, Color(0.10, 0.12, 0.14, 0.85), 2.0, true)