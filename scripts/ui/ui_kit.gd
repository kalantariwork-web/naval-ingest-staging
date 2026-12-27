class_name UiKit
extends RefCounted
## ابزار ساخت المان‌های رابط کاربری با کد؛ اندازه دکمه‌ها برای لمس بزرگ است.

const COL_PANEL := Color(0.08, 0.11, 0.15, 0.92)
const COL_PANEL_LIGHT := Color(0.12, 0.17, 0.22, 0.95)
const COL_BORDER := Color(0.25, 0.36, 0.44, 0.95)
const COL_TEXT := Color(0.94, 0.94, 0.90)
const COL_DIM := Color(0.70, 0.77, 0.80)
const COL_GOLD := Color(0.95, 0.78, 0.35)
const COL_GOOD := Color(0.45, 0.82, 0.55)
const COL_WARN := Color(0.95, 0.62, 0.35)
const COL_BAD := Color(0.93, 0.40, 0.36)
const COL_SEA := Color(0.30, 0.66, 0.76)


## فونت رابط کاربری از فونت‌های سیستمی (با پشتیبانی خط فارسی) انتخاب می‌شود.
## به این ترتیب پروژه به هیچ فایل فونت خارجی نیاز ندارد.
static func ui_font() -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Vazirmatn", "Tahoma", "Segoe UI", "Arial", "Noto Naskh Arabic", "Droid Arabic Naskh", "sans-serif"])
	f.allow_system_fallback = true
	return f


static func stylebox(bg: Color, border: Color, border_width := 1, radius := 8, margin := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	return sb


static func panel(bg := COL_PANEL, border := COL_BORDER, border_width := 1) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stylebox(bg, border, border_width))
	return p


static func label(text: String, size := 16, color := COL_TEXT, align := HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func wrap_label(text: String, size := 15, color := COL_TEXT, min_width := 160.0) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = min_width
	return l


static func rich(text: String, size := 15, color := COL_TEXT) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = false
	r.fit_content = true
	r.scroll_active = false
	r.text = text
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_color_override("default_color", color)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func button(text: String, size := 18, min_size := Vector2(0, 52)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", COL_TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", COL_GOLD)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.55, 0.58))
	b.add_theme_stylebox_override("normal", stylebox(Color(0.14, 0.25, 0.33, 1.0), Color(0.30, 0.50, 0.60, 1.0), 1, 8, 8))
	b.add_theme_stylebox_override("hover", stylebox(Color(0.18, 0.32, 0.41, 1.0), Color(0.45, 0.70, 0.80, 1.0), 1, 8, 8))
	b.add_theme_stylebox_override("pressed", stylebox(Color(0.10, 0.19, 0.25, 1.0), COL_GOLD, 1, 8, 8))
	b.add_theme_stylebox_override("disabled", stylebox(Color(0.10, 0.12, 0.14, 0.9), Color(0.20, 0.24, 0.26, 1.0), 1, 8, 8))
	return b


static func hbox(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func spacer(expand := true, min_size := Vector2.ZERO) -> Control:
	var c := Control.new()
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = min_size
	return c


static func ratio_color(ratio: float) -> Color:
	if ratio > 0.5:
		return COL_GOOD
	if ratio > 0.25:
		return COL_GOLD
	return COL_BAD
