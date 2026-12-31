class_name WeatherModel
extends RefCounted
## وضعیت پویای باد و آب‌وهوا در طول سفر.
## جهت باد و قدرت باد به‌تدریج تغییر می‌کنند و وضعیت آب‌وهوا هر چند وقت یک‌بار عوض می‌شود.
## زمان ورودی این کلاس «ثانیه بازی» است (ثانیه واقعی × VoyageSession.TIME_SCALE).

const TRANSITIONS := {
	"clear": ["clear", "clear", "cloudy", "fog"],
	"cloudy": ["cloudy", "cloudy", "clear", "fog", "storm"],
	"fog": ["fog", "cloudy", "clear"],
	"storm": ["storm", "cloudy", "cloudy"],
}
const WIND_VARY_INTERVAL := 5.0
const WEATHER_VARY_MIN := 150.0
const WEATHER_VARY_MAX := 240.0
const WIND_STRENGTH_FLOOR := 0.15

var weather_key := "clear"
var wind_dir := 0.0
var wind_strength := 0.7
var rng: RandomNumberGenerator
var weather_changes := 0
var _wind_timer := 0.0
var _weather_timer := 0.0
var _strength_target := 0.7


func _init(start_weather := "clear", start_wind_dir := 0.0, p_rng: RandomNumberGenerator = null) -> void:
	rng = p_rng if p_rng != null else RandomNumberGenerator.new()
	if p_rng == null:
		rng.randomize()
	weather_key = start_weather if GameData.WEATHERS.has(start_weather) else "clear"
	wind_dir = wrapf(start_wind_dir, -PI, PI)
	wind_strength = _roll_strength(weather_key)
	_strength_target = wind_strength
	_weather_timer = rng.randf_range(WEATHER_VARY_MIN, WEATHER_VARY_MAX)


func _roll_strength(wkey: String) -> float:
	match wkey:
		"storm":
			return rng.randf_range(0.85, 1.0)
		"fog":
			return rng.randf_range(0.20, 0.50)
		"cloudy":
			return rng.randf_range(0.45, 0.85)
		_:
			return rng.randf_range(0.25, 0.95)


## به‌روزرسانی وضعیت با مقدار زمان بازی (ثانیه).
func update(game_seconds: float) -> void:
	if game_seconds <= 0.0:
		return
	_wind_timer += game_seconds
	while _wind_timer >= WIND_VARY_INTERVAL:
		_wind_timer -= WIND_VARY_INTERVAL
		wind_dir = wrapf(wind_dir + deg_to_rad(rng.randf_range(-4.0, 4.0)), -PI, PI)
		if weather_key == "storm":
			_strength_target = rng.randf_range(0.85, 1.0)
		elif rng.randf() < 0.15:
			_strength_target = _roll_strength(weather_key)
		var step := clampf(_strength_target - wind_strength, -0.03, 0.03)
		wind_strength = clampf(wind_strength + step + rng.randf_range(-0.02, 0.02), WIND_STRENGTH_FLOOR, 1.0)
	_weather_timer -= game_seconds
	if _weather_timer <= 0.0:
		_weather_timer = rng.randf_range(WEATHER_VARY_MIN, WEATHER_VARY_MAX)
		var options: Array = TRANSITIONS.get(weather_key, [weather_key])
		var next_key: String = options[rng.randi_range(0, options.size() - 1)]
		if next_key != weather_key:
			weather_key = next_key
			weather_changes += 1
			_strength_target = _roll_strength(weather_key)
			if weather_key == "storm":
				wind_strength = maxf(wind_strength, 0.85)

func to_dict() -> Dictionary:
	return {
		"weather_key": weather_key,
		"wind_dir": wind_dir,
		"wind_strength": wind_strength,
		"weather_changes": weather_changes,
		"_wind_timer": _wind_timer,
		"_weather_timer": _weather_timer,
		"_strength_target": _strength_target,
		"rng_seed": rng.seed,
		"rng_state": rng.state,
	}

func from_dict(d: Dictionary) -> void:
	weather_key = str(d.get("weather_key", weather_key))
	wind_dir = float(d.get("wind_dir", wind_dir))
	wind_strength = float(d.get("wind_strength", wind_strength))
	weather_changes = int(d.get("weather_changes", weather_changes))
	_wind_timer = float(d.get("_wind_timer", _wind_timer))
	_weather_timer = float(d.get("_weather_timer", _weather_timer))
	_strength_target = float(d.get("_strength_target", _strength_target))
	if rng == null:
		rng = RandomNumberGenerator.new()
	var seedv: int = int(d.get("rng_seed", 0))
	if seedv != 0:
		rng.seed = seedv
	var statev: int = int(d.get("rng_state", 0))
	if statev != 0:
		rng.state = statev

func warning() -> String:
	if _weather_timer <= 30.0:
		return "وضعیت آب‌وهوا به‌زودی تغییر می‌کند."
	return ""

func warning_text() -> String:
	return warning()
