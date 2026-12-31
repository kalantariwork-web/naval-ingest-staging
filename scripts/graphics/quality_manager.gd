class_name QualityManager
extends QualitySettings
## ماژول مستقل و داده‌محور برای کیفیت گرافیک تطبیقی.

const LEVEL_ORDER := GameData.GRAPHICS_LEVEL_ORDER


const AUTO := {
	"reduce_fps_ratio": 0.9,
	"increase_process_ratio": 0.8,
	"reduce_sustain_sec": 2.0,
	"increase_sustain_sec": 5.0,
	"change_cooldown_sec": 8.0,
	"memory_safe_mb": 512.0,
	"default_target_fps": 60,
}

var mode := "auto"
var cap_level := 2
var fps_cap := 60
var target_fps := 60
var _low_timer := 0.0
var _good_timer := 0.0
var _cooldown := 0.0
var _last_process_time := 0.016
var _last_memory_mb := 0.0

func _ready() -> void:
	load_settings()
	detect_hardware()
	choose_initial_quality()
	apply_quality()

func detect_hardware() -> Dictionary:
	var gpu := ""
	if RenderingServer.has_method("get_video_adapter_name"):
		gpu = str(RenderingServer.get_video_adapter_name())
	var cores := OS.get_processor_count()
	var mem_mb := 4096.0
	if OS.has_method("get_static_memory_usage"):
		mem_mb = maxf(mem_mb, float(OS.get_static_memory_usage()) / (1024.0 * 1024.0))
	var hw := {"gpu_name": gpu, "cpu_cores": cores, "memory_mb": mem_mb, "renderer": "compatibility"}
	cap_level = detect_cap(hw)
	print("HARDWARE DETECTED: gpu=%s cores=%d memory_mb=%.0f cap_level=%d" % [gpu, cores, mem_mb, cap_level])
	return hw

func detect_cap(hw: Dictionary) -> int:
	var cores := int(hw.get("cpu_cores", hw.get("cores", 1)))
	var mem_mb := float(hw.get("memory_mb", hw.get("memory", 2048)))
	var gpu := str(hw.get("gpu_name", hw.get("gpu", ""))).to_lower()
	var cap := 1
	if cores <= 2 or mem_mb < 2048.0:
		cap = 0
	elif cores >= 8 and mem_mb >= 6144.0 and (_is_high_end_gpu(gpu)):
		cap = 4
	elif cores >= 6 and mem_mb >= 4096.0:
		cap = 3 if _is_mid_high_gpu(gpu) else 2
	elif cores >= 4 and mem_mb >= 3072.0:
		cap = 1
	else:
		cap = 0
	# محافظه‌کارانه: روی GPU موبایل ناشناخته از high بالاتر نرو.
	if gpu != "" and not _is_high_end_gpu(gpu) and cap > 2:
		cap = 2
	return clampi(cap, 0, 4)

func _is_high_end_gpu(gpu: String) -> bool:
	return gpu.contains("adreno 7") or gpu.contains("mali-g7") or gpu.contains("mali g7") or gpu.contains("apple") or gpu.contains("nvidia") or gpu.contains("radeon")

func _is_mid_high_gpu(gpu: String) -> bool:
	return gpu.contains("adreno 6") or gpu.contains("mali-g5") or gpu.contains("mali g5")

func choose_initial_quality() -> void:
	current_level = clampi(cap_level, 0, 4)
	var cfg_level := int(load_setting_int("level", current_level))
	print("GRAPHICS SELECTED: level=%d (%s) mode=%s" % [current_level, current_level_name(), mode])
	current_level = clampi(min(cfg_level, cap_level), 0, 4)
	mode = str(load_setting_str("mode", "auto"))
	fps_cap = int(load_setting_int("fps_cap", int(AUTO["default_target_fps"])))
	target_fps = fps_cap if fps_cap > 0 else int(AUTO["default_target_fps"])

func _set(property: StringName, value: Variant) -> bool:
	if property == "current_level" or property == "level" or property == "quality_level":
		current_level = clampi(int(value), 0, cap_level)
		return true
	return false

func _get(property: StringName) -> Variant:
	if property == "current_level" or property == "level" or property == "quality_level":
		return current_level
	return null

func current_level_name() -> String:
	return LEVEL_ORDER[current_level]

func current_settings() -> Dictionary:
	return (GameData.GRAPHICS_LEVELS[LEVEL_ORDER[current_level]] as Dictionary).duplicate(true)

func set_level(v: int) -> void:
	var idx := clampi(v, 0, cap_level)
	current_level = idx
	_low_timer = 0.0
	_good_timer = 0.0
	apply_quality()
	save_settings()

func _level_to_index(level: Variant) -> int:
	if level is int:
		return int(level)
	var s := str(level)
	if LEVEL_ORDER.has(s):
		return LEVEL_ORDER.find(s)
	if s.is_valid_int():
		return int(s)
	return -1

func set_quality(v) -> void:
	if v is int:
		set_level(int(v))
	elif v is String:
		var idx := LEVEL_ORDER.find(str(v))
		if idx >= 0:
			set_level(idx)

func set_mode(new_mode: String) -> void:
	mode = new_mode
	_low_timer = 0.0
	_good_timer = 0.0
	save_settings()

func set_auto() -> void:
	set_mode("auto")
	detect_hardware()
	choose_initial_quality()
	apply_quality()

func set_manual() -> void:
	set_mode("manual")

func return_to_auto() -> void:
	set_auto()

func set_fps_cap(value: int) -> void:
	fps_cap = clampi(value, 30, 120)
	target_fps = fps_cap
	Engine.max_fps = fps_cap
	save_settings()

func apply_quality() -> void:
	var s := current_settings()
	Engine.max_fps = fps_cap
	# viewport scaling is applied by caller when a viewport exists

func get_config() -> Dictionary:
	return current_settings()

func get_setting(key: String, default_value = null):
	var cfg := get_config()
	if cfg.has(key):
		return cfg[key]
	return default_value

func is_low_performance(fps: float, target: float = -1.0) -> bool:
	if target < 0.0:
		target = float(target_fps)
	return fps < target * float(AUTO["reduce_fps_ratio"])

func can_increase(process_time_sec: float, target: float = -1.0, memory_mb: float = -1.0, memory_limit_mb: float = -1.0) -> bool:
	if target < 0.0:
		target = float(target_fps)
	if memory_mb < 0.0:
		memory_mb = _last_memory_mb
	if memory_limit_mb < 0.0:
		memory_limit_mb = float(AUTO["memory_safe_mb"])
	var target_frame_time := 1.0 / maxf(target, 1.0)
	return process_time_sec <= target_frame_time * float(AUTO["increase_process_ratio"]) and memory_mb <= memory_limit_mb

func record_frame(process_time_sec: float, memory_mb: float = -1.0) -> void:
	_last_process_time = process_time_sec
	if memory_mb >= 0.0:
		_last_memory_mb = memory_mb
	elif OS.has_method("get_static_memory_usage"):
		_last_memory_mb = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

func update(delta: float) -> void:
	if mode != "auto":
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	record_frame(_last_process_time, _last_memory_mb)
	var fps := 0.0
	if _last_process_time > 0.0:
		fps = 1.0 / _last_process_time
	if is_low_performance(fps, float(target_fps)):
		_low_timer += delta
		_good_timer = 0.0
		if _low_timer >= float(AUTO["reduce_sustain_sec"]) and _cooldown <= 0.0:
			reduce_one_step()
			_low_timer = 0.0
			_cooldown = float(AUTO["change_cooldown_sec"])
	else:
		_low_timer = 0.0
		if can_increase(_last_process_time, float(target_fps), _last_memory_mb, float(AUTO["memory_safe_mb"])):
			_good_timer += delta
			if _good_timer >= float(AUTO["increase_sustain_sec"]) and _cooldown <= 0.0 and current_level < cap_level:
				increase_one_step()
				_good_timer = 0.0
				_cooldown = float(AUTO["change_cooldown_sec"])
		else:
			_good_timer = 0.0

func reduce_one_step() -> bool:
	if current_level <= 0:
		return false
	current_level -= 1
	apply_quality()
	save_settings()
	return true

func increase_one_step() -> bool:
	if current_level >= cap_level:
		return false
	current_level += 1
	apply_quality()
	save_settings()
	return true

func save_settings(path: String = SETTINGS_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var data := {
		"level": current_level,
		"mode": mode,
		"fps_cap": fps_cap,
		"auto_quality": mode == "auto",
		"overrides": overrides.duplicate(true) if "overrides" in self else {},
	}
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true

func load_settings(path: String = SETTINGS_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	mode = str(data.get("mode", mode))
	current_level = clampi(int(data.get("level", current_level)), 0, cap_level)
	fps_cap = int(data.get("fps_cap", fps_cap))
	target_fps = fps_cap if fps_cap > 0 else int(AUTO["default_target_fps"])
	return true

func load_setting_int(key: String, default_value: int) -> int:
	var cfg := ConfigFile.new()
	if cfg.load("user://graphics.cfg") == OK:
		return int(cfg.get_value("graphics", key, default_value))
	return default_value

func load_setting_str(key: String, default_value: String) -> String:
	var cfg := ConfigFile.new()
	if cfg.load("user://graphics.cfg") == OK:
		return str(cfg.get_value("graphics", key, default_value))
	return default_value

# Aliases for GameData-style access.
var LEVELS_ALIAS = LEVELS