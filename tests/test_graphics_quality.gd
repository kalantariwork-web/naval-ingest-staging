extends NavTestCase

func test_graphics_levels() -> void:
	check(GameData.GRAPHICS_LEVELS.has("very_low"), "level exists")
	check(GameData.GRAPHICS_LEVELS.has("ultra"), "level exists")
	check(QualityManager.LEVEL_ORDER.size() == 5, "five levels")

func test_detect_cap() -> void:
	var qm := QualityManager.new()
	var weak := qm.detect_cap({"cpu_cores": 4, "memory_mb": 3072, "gpu_name": "Mali-G52"})
	var mid := qm.detect_cap({"cpu_cores": 6, "memory_mb": 4096, "gpu_name": "Adreno 610"})
	var strong := qm.detect_cap({"cpu_cores": 8, "memory_mb": 8192, "gpu_name": "Adreno 730"})
	check(weak < mid, "weak below mid")
	check(mid <= strong, "mid not above strong")
	check(weak >= 0 and strong <= 4, "cap range")

func test_hysteresis() -> void:
	var qm := QualityManager.new()
	qm.cap_level = 4
	qm.current_level = 2
	qm.target_fps = 60
	check(qm.is_low_performance(50.0, 60.0), "low perf")
	check(not qm.is_low_performance(58.0, 60.0), "not low")
	check(qm.can_increase(0.01, 60.0, 256.0, 512.0), "can increase")
	check(not qm.can_increase(0.02, 60.0, 256.0, 512.0), "cannot increase")

func test_manual_mode() -> void:
	var qm := QualityManager.new()
	qm.set_manual()
	check(qm.mode == "manual", "manual")
	var before := qm.current_level
	qm.update(10.0)
	check(qm.current_level == before, "no auto change")

func test_settings_persist() -> void:
	var qm := QualityManager.new()
	qm.current_level = 1
	qm.mode = "manual"
	qm.fps_cap = 45
	qm.save_settings()
	var qm2 := QualityManager.new()
	qm2.load_settings()
	check(qm2.current_level == 1, "level saved")
	check(qm2.mode == "manual", "mode saved")
	check(qm2.fps_cap == 45, "fps cap saved")