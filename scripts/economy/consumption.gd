class_name Consumption
extends RefCounted
## مصرف غذا و آب خدمه در سفر.
## هر خدمه هر ۱۰ دقیقه سفر ۱ غذا و ۱ آب؛ حداقل هر سفر ۱ غذا و ۱ آب برای هر خدمه.
## طوفان یا پاروزدن طولانی: ۲۵٪ بیشتر.
## فرمول: Q = N × max(1, ceil(T / 10))

const WINDOW_MINUTES := 10.0
const EXTRA_FACTOR := 1.25
const LONG_ROWING_MINUTES := 5.0


## پاروزدن طولانی: ۵ دقیقه بازی یا بیشتر در کل سفر.
static func is_long_rowing(rowing_minutes: float) -> bool:
	return rowing_minutes >= LONG_ROWING_MINUTES


## مقدار هر منبع (غذا یا آب) بر حسب واحد.
static func units(crew: int, travel_minutes: float, storm := false, long_rowing := false) -> int:
	var windows: int = max(1, int(ceil(maxf(travel_minutes, 0.0) / WINDOW_MINUTES)))
	var base: int = max(0, crew) * windows
	if storm or long_rowing:
		return int(ceil(float(base) * EXTRA_FACTOR))
	return base


## مصرف غذا و آب برای کل سفر.
static func calc(crew: int, travel_minutes: float, storm := false, long_rowing := false) -> Dictionary:
	var q := units(crew, travel_minutes, storm, long_rowing)
	return {"food": q, "water": q}
