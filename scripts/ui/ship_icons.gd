class_name ShipIcons
extends RefCounted
## آیکون کشتی‌ها: تصویر ۲۵۶×۲۵۶ در assets/icons/ships/ برای پنج ردهٔ بازیکن و کشتی تجاری بی‌طرف.

static var CACHE := {}


static func icon_path(ship_class: String) -> String:
	return GameData.ship_icon_path(ship_class)


static func texture(ship_class: String) -> Texture2D:
	var path := icon_path(ship_class)
	if path == "" or not ResourceLoader.exists(path):
		return null
	if CACHE.has(path):
		return CACHE[path]
	var res = load(path)
	if res is Texture2D:
		CACHE[path] = res
		return res as Texture2D
	return null


static func has_icon(ship_class: String) -> bool:
	return texture(ship_class) != null


## کنترل تصویر آیکون با اندازهٔ دلخواه؛ اگر تصویر نبود، کادر خالی برمی‌گردد.
static func icon_rect(ship_class: String, px := 76.0) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = "Icon"
	rect.texture = texture(ship_class)
	rect.custom_minimum_size = Vector2(px, px)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
