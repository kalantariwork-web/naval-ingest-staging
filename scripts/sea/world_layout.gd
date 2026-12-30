class_name WorldLayout
extends RefCounted
## چیدمان مشترک اجسام دنیای دریایی (اسکله، خشکی، جزیره، تپه، کوه‌ها و جزیره‌های کوچک).
## هم صحنه سه‌بعدی (Sea) و هم منطق برخورد (VoyageSession) از همین داده استفاده می‌کنند
## تا شکل ظاهری و جای برخورد دقیقاً یکی باشد. موقعیت‌ها در صفحه XZ هستند: pos.x → x، pos.y → z.

const ROUTE_ORIGIN := Vector2.ZERO

# اسکله بندر (پشت نقطه شروع)
const DOCK_CENTER := Vector2(-18.0, 0.0)
const DOCK_SIZE := Vector3(24.0, 1.0, 10.0)
const DOCK_POST_OFFSETS := [Vector2(-28.0, 5.4), Vector2(-18.0, 5.4), Vector2(-8.0, 5.4), Vector2(-28.0, -5.4), Vector2(-18.0, -5.4), Vector2(-8.0, -5.4)]
const DOCK_COLLIDER_OFFSETS := [Vector2(-27.0, 0.0), Vector2(-18.0, 0.0), Vector2(-9.0, 0.0)]
const DOCK_COLLIDER_RADIUS := 5.0

# خشکی ساحل (پشت اسکله)
const HARBOR_LAND_CENTER := Vector2(-50.0, 0.0)
const HARBOR_LAND_RADIUS := 24.0
const HARBOR_LAND_SIZE := Vector3(70.0, 5.0, 110.0)

# جزیره انتهای مسیر: تپه باید کامل روی سطح بالایی جزیره بنشیند (نه روی آب شناور باشد)
const ISLAND_OFFSET := Vector2(0.0, 74.0)
const ISLAND_RADIUS := 16.0
const ISLAND_BASE_RADIUS := 17.0
const ISLAND_TOP_RADIUS := 11.0
const ISLAND_TOP_Y := 3.5
const ISLAND_BOTTOM_Y := -1.5
const HILL_OFFSET := Vector2(-2.0, 3.0)
const HILL_RADIUS := 7.0
const HILL_TOP_RADIUS := 2.2
const HILL_HEIGHT := 8.0

# کوه‌ها (نسبت به نقطه پایانی مسیر): پایهٔ سنگی در آب + قلهٔ بلند
const MOUNTAINS := [
	{"offset": Vector2(-260.0, 190.0), "radius": 36.0, "height": 74.0},
	{"offset": Vector2(70.0, 280.0), "radius": 30.0, "height": 58.0},
	{"offset": Vector2(270.0, -190.0), "radius": 40.0, "height": 88.0},
	{"offset": Vector2(-190.0, -230.0), "radius": 28.0, "height": 52.0},
	{"offset": Vector2(390.0, 170.0), "radius": 32.0, "height": 64.0},
]

# جزیره‌های کوچک (نسبت به نقطه پایانی مسیر)
const SMALL_ISLANDS := [
	{"offset": Vector2(170.0, 130.0), "radius": 13.0, "height": 4.0},
	{"offset": Vector2(-150.0, -130.0), "radius": 11.0, "height": 3.4},
]


## مرز نقشه: مستطیلی که کشتی نمی‌تواند از آن بیرون برود.
## زاویهٔ پایین-چپ (کمینهٔ x و z) و گوشهٔ بالا-راست (بیشینهٔ x و z).
const MAP_MIN_X_FROM_TURN := -360.0
const MAP_MIN_Z := -760.0
const MAP_MAX_Z := 760.0
const MAP_MAX_X_PAST_TURN := 760.0
const MAP_EDGE_WARN := 90.0


## مستطیل مرز نقشه برای نقطه پایانی مسیر (urr: x و y همان z صفحهٔ آب هستند).
static func map_bounds(turnaround: Vector2) -> Rect2:
	var min_x: float = minf(-280.0, turnaround.x + MAP_MIN_X_FROM_TURN)
	var max_x: float = turnaround.x + MAP_MAX_X_PAST_TURN
	return Rect2(Vector2(min_x, MAP_MIN_Z), Vector2(max_x - min_x, MAP_MAX_Z - MAP_MIN_Z))


## آیا نقطه داخل مرز نقشه است؟
static func in_map(p: Vector2, turnaround: Vector2) -> bool:
	return map_bounds(turnaround).has_point(p)


## مرکز جزیره برای نقطه پایانی مسیر.
static func island_center(turnaround: Vector2) -> Vector2:
	return turnaround + ISLAND_OFFSET


## مرکز پایه تپه (XZ). این نقطه باید داخل سطح بالایی جزیره باشد.
static func hill_center(turnaround: Vector2) -> Vector2:
	return island_center(turnaround) + HILL_OFFSET


## ارتفاع پایه تپه: روی سطح بالایی جزیره.
static func hill_base_y() -> float:
	return ISLAND_TOP_Y


## فهرست کوه‌ها با موقعیت مطلق (XZ) برای صحنه و برخورد.
static func mountain_list(turnaround: Vector2) -> Array:
	var out := []
	for m in MOUNTAINS:
		out.append({
			"pos": turnaround + (m["offset"] as Vector2),
			"radius": float(m["radius"]), "height": float(m["height"]),
		})
	return out


## فهرست جزیره‌های کوچک با موقعیت مطلق (XZ).
static func small_island_list(turnaround: Vector2) -> Array:
	var out := []
	for m in SMALL_ISLANDS:
		out.append({
			"pos": turnaround + (m["offset"] as Vector2),
			"radius": float(m["radius"]), "height": float(m["height"]),
		})
	return out


## فهرست موانع برخورد (دایره‌ای) با شعاع، ارتفاع و نام.
## هر مانع: {"pos": Vector2، "radius": float، "kind": String، "name_fa": String، "height": float}
## ارتفاع برای این است که تیر/گلوله هنگام برخورد به کوه یا جزیره از بین برود.
static func obstacles(turnaround: Vector2) -> Array:
	var out := []
	out.append({"pos": HARBOR_LAND_CENTER, "radius": HARBOR_LAND_RADIUS, "kind": "land", "name_fa": "خشکی ساحل", "height": 5.0})
	for off in DOCK_COLLIDER_OFFSETS:
		out.append({"pos": DOCK_CENTER + off, "radius": DOCK_COLLIDER_RADIUS, "kind": "dock", "name_fa": "اسکله", "height": 2.2})
	out.append({"pos": island_center(turnaround), "radius": ISLAND_RADIUS, "kind": "island", "name_fa": "جزیره", "height": ISLAND_TOP_Y + HILL_HEIGHT})
	for m in mountain_list(turnaround):
		out.append({"pos": m["pos"], "radius": float(m["radius"]), "kind": "mountain", "name_fa": "کوه", "height": float(m["height"])})
	for s in small_island_list(turnaround):
		out.append({"pos": s["pos"], "radius": float(s["radius"]), "kind": "island_small", "name_fa": "جزیره کوچک", "height": float(s["height"])})
	return out


## آیا نقطهٔ سه‌بعدی داخل حجم یک مانع است؟ (برای برخورد تیر/گلوله با کوه و جزیره)
## خروجی: دیکشنری مانع یا {} اگر آزاد باشد.
static func obstacle_at(obstacles_list: Array, p: Vector3) -> Dictionary:
	var p2 := Vector2(p.x, p.z)
	for o in obstacles_list:
		var op: Vector2 = o["pos"]
		var orad: float = float(o["radius"])
		if p2.distance_to(op) <= orad and p.y <= float(o.get("height", 10.0)):
			return o
	return {}