extends Control
## جویاستیک مجازی برای چرخش کشتی. با لمس (ScreenTouch/ScreenDrag) و ماوس کار می‌کند.
## مقدار خروجی value بین ۱- (چرخش به چپ) و ۱+ (چرخش به راست) است.

var radius := 92.0
var knob_radius := 38.0
var value := 0.0
var _active := false
var _touch_index := -1
var _knob_pos := Vector2.ZERO


func _ready() -> void:
	custom_minimum_size = Vector2(radius * 2.0 + 20.0, radius * 2.0 + 20.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP


func _center() -> Vector2:
	return size * 0.5


func _set_from_pos(p: Vector2) -> void:
	var c := _center()
	var max_r := radius - knob_radius * 0.35
	var clamped := (p - c).limit_length(max_r)
	_knob_pos = clamped
	value = clampf(clamped.x / max_r, -1.0, 1.0)
	queue_redraw()


func _release() -> void:
	_active = false
	_touch_index = -1
	value = 0.0
	_knob_pos = Vector2.ZERO
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not _active:
			_active = true
			_touch_index = st.index
			_set_from_pos(st.position)
			accept_event()
		elif not st.pressed and _active and st.index == _touch_index:
			_release()
			accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _active and sd.index == _touch_index:
			_set_from_pos(sd.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and not _active:
				_active = true
				_touch_index = -1
				_set_from_pos(mb.position)
				accept_event()
			elif not mb.pressed and _active and _touch_index == -1:
				_release()
				accept_event()
	elif event is InputEventMouseMotion:
		if _active and _touch_index == -1:
			_set_from_pos((event as InputEventMouseMotion).position)
			accept_event()


func _draw() -> void:
	var c := _center()
	draw_circle(c, radius, Color(0.05, 0.10, 0.14, 0.55))
	draw_arc(c, radius, 0.0, TAU, 48, Color(0.55, 0.75, 0.85, 0.85), 2.0, true)
	draw_line(c + Vector2(-radius * 0.65, 0.0), c + Vector2(radius * 0.65, 0.0), Color(0.55, 0.75, 0.85, 0.28), 2.0, true)
	draw_line(c + Vector2(0.0, -radius * 0.5), c + Vector2(0.0, radius * 0.5), Color(0.55, 0.75, 0.85, 0.28), 2.0, true)
	var kp := c + _knob_pos
	draw_circle(kp, knob_radius, Color(0.95, 0.78, 0.35, 0.92) if _active else Color(0.75, 0.82, 0.86, 0.88))
	draw_arc(kp, knob_radius, 0.0, TAU, 32, Color(0.10, 0.12, 0.14, 0.85), 2.0, true)
