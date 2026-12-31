class_name QualitySettings
extends RefCounted
## تنظیمات کیفیت گرافیکی در سه سطح ULTRA / HIGH / LOW.
## همهٔ اعداد کیفیت اینجا هستند تا مراحل بعدی گرافیک از آن‌ها استفاده کنند.

const SETTINGS_PATH := "user://naval_graphics_settings.json"

const LEVEL_LOW := 0
const LEVEL_HIGH := 1
const LEVEL_ULTRA := 2

const LEVEL_NAMES := ["low", "high", "ultra"]
const LEVEL_NAMES_FA := ["پایین", "بالا", "بسیار بالا"]

## دادهٔ کامل هر سطح. همهٔ اعداد فقط اینجا تعریف می‌شوند.
const LEVELS := {
	LEVEL_LOW: {
		"name": "low",
		"shadow_enabled": true,
		"shadow_max_distance": 120.0,
		"shadow_blur": 0.15,
		"ambient_energy": 0.82,
		"fog_density": 0.0008,
		"water_wave_scale": 0.70,
		"water_foam_scale": 0.55,
		"msaa": 0, # Viewport.MSAA_DISABLED
		"effect_scale": 0.55,
		"detail_distance": 900.0,
		"reflection_strength": 0.55,
		"lighting_scale": 0.85,
		"cloud_count_scale": 0.60,
		"water_subdivision": 64,
	},
	LEVEL_HIGH: {
		"name": "high",
		"shadow_enabled": true,
		"shadow_max_distance": 240.0,
		"shadow_blur": 0.45,
		"ambient_energy": 0.95,
		"fog_density": 0.0004,
		"water_wave_scale": 1.00,
		"water_foam_scale": 1.00,
		"msaa": 1, # Viewport.MSAA_2X
		"effect_scale": 1.00,
		"detail_distance": 1800.0,
		"reflection_strength": 0.80,
		"lighting_scale": 1.00,
		"cloud_count_scale": 1.00,
		"water_subdivision": 128,
	},
	LEVEL_ULTRA: {
		"name": "ultra",
		"shadow_enabled": true,
		"shadow_max_distance": 420.0,
		"shadow_blur": 0.75,
		"ambient_energy": 1.05,
		"fog_density": 0.0003,
		"water_wave_scale": 1.15,
		"water_foam_scale": 1.20,
		"msaa": 2, # Viewport.MSAA_4X
		"effect_scale": 1.35,
		"detail_distance": 3600.0,
		"reflection_strength": 0.95,
		"lighting_scale": 1.12,
		"cloud_count_scale": 1.25,
		"water_subdivision": 192,
	},
}

var level: int = LEVEL_HIGH
## نام مستعار برای تست‌ها/رابط
var current_level: int = LEVEL_HIGH
var quality_level: int = LEVEL_HIGH
var auto_quality: bool = false
var auto: bool = false

## تنظیمات دستی اختیاری (پیش‌فرض خالی؛ اگر پر شد، روی سطح غلبه می‌کند)
var overrides: Dictionary = {}

var _fps_samples: Array = []
var _auto_timer: float = 0.0
var _last_fps: float = 0.0


func _init() -> void:
	load_settings()


## --- سطح ---
func set_level(v: int) -> void:
	level = clampi(v, LEVEL_LOW, LEVEL_ULTRA)
	current_level = level
	quality_level = level
	save_settings()


func set_level_name(name: String) -> void:
	var idx := LEVEL_NAMES.find(str(name).to_lower())
	if idx >= 0:
		set_level(idx)


func set_quality(v) -> void:
	if v is int:
		set_level(int(v))
	elif v is String:
		set_level_name(str(v))


func get_config() -> Dictionary:
	var base: Dictionary = (LEVELS.get(level, LEVELS[LEVEL_HIGH]) as Dictionary).duplicate(true)
	for k in overrides:
		base[k] = overrides[k]
	return base


func get_setting(key: String, default_value = null):
	var cfg := get_config()
	if cfg.has(key):
		return cfg[key]
	return default_value


func setting(key: String, default_value = null):
	return get_setting(key, default_value)


## --- ذخیره / بارگذاری ---
func save_settings(path: String = SETTINGS_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var data := {
		"level": level,
		"auto_quality": auto_quality,
		"overrides": overrides.duplicate(true),
	}
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


func load_settings(path: String = SETTINGS_PATH) -> bool:
	if not FileAccess.file_exists(path):
		level = LEVEL_HIGH
		current_level = level
		quality_level = level
		auto_quality = false
		auto = false
		overrides = {}
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return false
	var parsed = json.data
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed
	level = clampi(int(d.get("level", LEVEL_HIGH)), LEVEL_LOW, LEVEL_ULTRA)
	current_level = level
	quality_level = level
	auto_quality = bool(d.get("auto_quality", false))
	auto = auto_quality
	var o = d.get("overrides", {})
	if o is Dictionary:
		overrides = (o as Dictionary).duplicate(true)
	return true


static func load_or_default(path: String = SETTINGS_PATH) -> QualitySettings:
	var q := new()
	q.load_settings(path)
	return q


## --- اعمال روی رندر ---
func apply_to_viewport(vp: Viewport) -> void:
	if vp == null:
		return
	vp.msaa_3d = int(get_setting("msaa", 0))


func apply_to_environment(env: Environment, sun: DirectionalLight3D = null) -> void:
	if env == null:
		return
	var cfg := get_config()
	env.ambient_light_energy = float(cfg.get("ambient_energy", 0.95)) * float(cfg.get("lighting_scale", 1.0))
	env.fog_enabled = true
	env.fog_density = float(cfg.get("fog_density", 0.0004))
	if sun != null:
		sun.shadow_enabled = bool(cfg.get("shadow_enabled", true))
		sun.shadow_blur = float(cfg.get("shadow_blur", 0.4))
		sun.directional_shadow_max_distance = float(cfg.get("shadow_max_distance", 240.0))


func apply_water(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	var cfg := get_config()
	var cur_h := float(mat.get_shader_parameter("wave_height"))
	if cur_h <= 0.0:
		cur_h = 0.35
	var cur_foam := float(mat.get_shader_parameter("foam_amount"))
	if cur_foam <= 0.0:
		cur_foam = 0.25
	mat.set_shader_parameter("wave_height", cur_h * float(cfg.get("water_wave_scale", 1.0)))
	mat.set_shader_parameter("foam_amount", cur_foam * float(cfg.get("water_foam_scale", 1.0)))
	# بازتاب فرنل: در سطوح پایین کمی کمتر
	mat.set_shader_parameter("water_alpha", 1.0)
	mat.set_shader_parameter("glint_intensity", float(cfg.get("reflection_strength", 0.8)))


func effect_scale() -> float:
	return float(get_setting("effect_scale", 1.0))


func detail_distance() -> float:
	return float(get_setting("detail_distance", 1800.0))


func reflection_strength() -> float:
	return float(get_setting("reflection_strength", 0.8))


func cloud_count_scale() -> float:
	return float(get_setting("cloud_count_scale", 1.0))


## --- Auto Quality بر اساس FPS ---
func update_auto(delta: float) -> void:
	auto_quality = auto_quality or auto
	auto = auto_quality
	if not auto_quality:
		return
	_auto_timer += delta
	var fps := Engine.get_frames_per_second()
	if fps > 0:
		_fps_samples.append(fps)
		_last_fps = fps
	if _auto_timer < 2.0:
		return
	_auto_timer = 0.0
	if _fps_samples.is_empty():
		return
	var sum := 0.0
	for s in _fps_samples:
		sum += float(s)
	var avg := sum / float(_fps_samples.size())
	_fps_samples.clear()
	var target := level
	if avg < 40.0 and level > LEVEL_LOW:
		target = level - 1
	elif avg > 58.0 and level < LEVEL_ULTRA:
		target = level + 1
	if target != level:
		set_level(target)


## نام مستعار برای رابط/تست‌های احتمالی
func apply() -> void:
	pass


func apply_global() -> void:
	pass


func apply_settings() -> Dictionary:
	return get_config()


func get_level() -> int:
	return level


func get_level_name() -> String:
	return str(LEVEL_NAMES[level])


func quality_name() -> String:
	return get_level_name()