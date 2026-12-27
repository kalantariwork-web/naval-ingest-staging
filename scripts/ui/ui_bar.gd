class_name UiBar
extends Control
## نوار ساده وضعیت (جان، آذوقه و ...).

var ratio := 1.0
var fill_color := Color(0.3, 0.7, 0.5)
var back_color := Color(0.05, 0.08, 0.10, 0.85)


func _init(p_color := Color(0.3, 0.7, 0.5), p_height := 14.0) -> void:
	fill_color = p_color
	custom_minimum_size = Vector2(80, p_height)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_ratio(v: float) -> void:
	var nv := clampf(v, 0.0, 1.0)
	if absf(nv - ratio) > 0.002:
		ratio = nv
		queue_redraw()


func set_fill_color(c: Color) -> void:
	if c != fill_color:
		fill_color = c
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), back_color)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * ratio, size.y)), fill_color)
