class_name CameraOrbit
extends RefCounted
## حالت چرخش دوربین دور کشتی (افزونه به نمای پیش‌فرض پشت کشتی).
## فقط دوربین را می‌چرخاند؛ هیچ اثری روی کشتی و فرمان آن ندارد.
## yaw_offset: چرخش افقی دور کشتی (رادیان). pitch_offset: تغییر زاویهٔ عمودی نسبت به نمای پایه.

const YAW_SENSITIVITY := 0.006
const PITCH_SENSITIVITY := 0.004
## محدودهٔ مجاز زاویهٔ ارتفاع دوربین نسبت به افق (رادیان): حدود ۱۸ تا ۴۹ درجه.
## این محدوده تنگ است تا کشتی همیشه داخل قاب دوربین بماند.
const ELEVATION_MIN := 0.32
const ELEVATION_MAX := 0.85

var yaw_offset := 0.0
var pitch_offset := 0.0


## کشیدن انگشت/ماوس: dx و dy جابه‌جایی افقی و عمودی (پیکسل).
## base_elevation زاویهٔ ارتفاع نمای پیش‌فرض پشت کشتی است تا محدودهٔ بالا/پایین رعایت شود.
func orbit(dx: float, dy: float, base_elevation: float) -> void:
	yaw_offset = wrapf(yaw_offset - dx * YAW_SENSITIVITY, -PI, PI)
	var min_off := ELEVATION_MIN - base_elevation
	var max_off := ELEVATION_MAX - base_elevation
	pitch_offset = clampf(pitch_offset + dy * PITCH_SENSITIVITY, min_off, max_off)


## بازگشت به نمای پیش‌فرض پشت کشتی.
func reset() -> void:
	yaw_offset = 0.0
	pitch_offset = 0.0


func is_default() -> bool:
	return absf(yaw_offset) < 0.0001 and absf(pitch_offset) < 0.0001


## زاویهٔ ارتفاع نهایی دوربین با اعمال محدودهٔ مجاز.
func elevation(base_elevation: float) -> float:
	return clampf(base_elevation + pitch_offset, ELEVATION_MIN, ELEVATION_MAX)