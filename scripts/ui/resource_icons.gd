class_name ResourceIcons
extends RefCounted
## آیکون منابع انبار: هر منبعی که آیکون دارد با تصویر و تعدادش نشان داده می‌شود
## و منابع بدون آیکون فعلاً با متن می‌مانند.
## فایل‌های اصلی GIF در assets/icons/ هستند؛ Godot تصویر PNG هم‌طرح همان آیکون را import می‌کند.

const ICON_DIR := "res://assets/ui/"

## منابع بازی که آیکون دارند → نام فایل آیکون (gold, sulfur, glass, wood, marble).
## «مرمر» در بازی منبع نیست و فقط فایل آیکونش در assets/icons/ نگه داشته شده است.
const ICON_FILES := {
	"coin": "icon_gold",
	"sulfur": "icon_sulfur",
	"crystal": "icon_glass",
	"wood": "icon_wood_15x19",
}


static func icon_file(resource: String) -> String:
	return str(ICON_FILES.get(resource, ""))


static func icon_path(resource: String) -> String:
	var f := icon_file(resource)
	return "" if f == "" else ICON_DIR + f + ".png"


## بافت آیکون منبع؛ اگر منبع آیکون ندارد یا فایل import نشده باشد null برمی‌گردد.
static func texture(resource: String) -> Texture2D:
	var path := icon_path(resource)
	if path == "" or not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res is Texture2D:
		return res as Texture2D
	return null


static func has_icon(resource: String) -> bool:
	return texture(resource) != null


## خانهٔ روشن با آیکون و تعداد. قاب کرم‌رنگ عمدی است تا پس‌زمینهٔ سفید آیکون در تم تیره قشنگ دیده شود.
static func chip(resource: String, amount: int) -> Control:
	var tex := texture(resource)
	if tex == null:
		return text_only(resource, amount)
	var frame := PanelContainer.new()
	frame.name = "ResIcon_" + resource
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.tooltip_text = "%s: %d" % [GameData.resource_name(resource), amount]
	frame.add_theme_stylebox_override("panel", UiKit.stylebox(Color(0.98, 0.96, 0.90, 1.0), Color(0.78, 0.66, 0.42, 1.0), 1, 6, 3))
	var row := UiKit.hbox(4)
	row.name = "Row"
	frame.add_child(row)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = tex
	icon.custom_minimum_size = Vector2(40, 40)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var lbl := UiKit.label("%d" % amount, 15, Color(0.16, 0.13, 0.08))
	lbl.name = "Amount"
	row.add_child(lbl)
	return frame


## منبع بدون آیکون: فعلاً فقط متن «نام تعداد».
static func text_only(resource: String, amount: int) -> Control:
	var lbl := UiKit.label("%s %d" % [GameData.resource_name(resource), amount], 14, UiKit.COL_DIM)
	lbl.name = "ResText_" + resource
	return lbl


## ردیف منابع انبار برای نوار بالای صفحه: آیکون‌دارها با آیکون و تعداد، بقیه با متن.
static func warehouse_strip(stock: Dictionary, order: Array) -> HBoxContainer:
	var row := UiKit.hbox(6)
	row.name = "WarehouseResources"
	for r in order:
		var key := str(r)
		row.add_child(chip(key, int(stock.get(key, 0))))
	return row