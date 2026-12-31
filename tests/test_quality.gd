extends NavTestCase
## سیستم کیفیت گرافیکی (QualitySettings): سطوح، ذخیره/بارگذاری، Auto Quality.

func test_levels_constants() -> void:
	check_eq(QualitySettings.LEVEL_LOW, 0, "LEVEL_LOW")
	check_eq(QualitySettings.LEVEL_HIGH, 1, "LEVEL_HIGH")
	check_eq(QualitySettings.LEVEL_ULTRA, 2, "LEVEL_ULTRA")
	check_eq(QualitySettings.LEVEL_NAMES.size(), 3, "سه نام سطح")
	check(QualitySettings.LEVELS.has(0) and QualitySettings.LEVELS.has(1) and QualitySettings.LEVELS.has(2), "سه سطح تعریف شده")
	check_eq(QualitySettings.LEVELS[QualitySettings.LEVEL_LOW]["water_subdivision"], 64, "subdivision پایین")
	check_eq(QualitySettings.LEVELS[QualitySettings.LEVEL_HIGH]["water_subdivision"], 128, "subdivision بالا")
	check_eq(QualitySettings.LEVELS[QualitySettings.LEVEL_ULTRA]["water_subdivision"], 192, "subdivision بسیار بالا")

func test_default_level_high() -> void:
	var da := DirAccess.open("user://")
	if da != null:
		da.remove("naval_graphics_settings.json")
	var q := QualitySettings.new()
	check_eq(q.level, QualitySettings.LEVEL_HIGH, "پیش‌فرض HIGH")
	check_eq(q.current_level, QualitySettings.LEVEL_HIGH, "current_level پیش‌فرض")
	check_eq(q.quality_level, QualitySettings.LEVEL_HIGH, "quality_level پیش‌فرض")
	check(not q.auto_quality, "auto-quality پیش‌فرض خاموش")

func test_set_level_clamps() -> void:
	var q := QualitySettings.new()
	q.set_level(99)
	check_eq(q.level, QualitySettings.LEVEL_ULTRA, "clamp بالا")
	q.set_level(-5)
	check_eq(q.level, QualitySettings.LEVEL_LOW, "clamp پایین")
	q.set_level(QualitySettings.LEVEL_LOW)
	check_eq(q.level, QualitySettings.LEVEL_LOW, "set LOW")

func test_set_level_name() -> void:
	var q := QualitySettings.new()
	q.set_level_name("ultra")
	check_eq(q.level, QualitySettings.LEVEL_ULTRA, "نام ultra")
	q.set_level_name("LOW")
	check_eq(q.level, QualitySettings.LEVEL_LOW, "نام LOW بزرگ")
	q.set_level_name("unknown")
	check_eq(q.level, QualitySettings.LEVEL_LOW, "نام ناشناخته تغییر نمی‌دهد")

func test_get_config_values() -> void:
	var q := QualitySettings.new()
	q.set_level(QualitySettings.LEVEL_HIGH)
	var cfg := q.get_config()
	check_eq(int(cfg["water_subdivision"]), 128, "subdivision HIGH")
	check_near(float(cfg["effect_scale"]), 1.0, 0.001, "effect_scale HIGH")
	check_eq(int(q.get_setting("msaa", 0)), 1, "msaa HIGH")

func test_effect_scale_values() -> void:
	var q := QualitySettings.new()
	q.set_level(QualitySettings.LEVEL_LOW)
	check_near(q.effect_scale(), 0.55, 0.001, "effect_scale LOW")
	q.set_level(QualitySettings.LEVEL_ULTRA)
	check_near(q.effect_scale(), 1.35, 0.001, "effect_scale ULTRA")

func test_save_load_roundtrip() -> void:
	var path := "user://test_quality_roundtrip.json"
	var q := QualitySettings.new()
	q.set_level(QualitySettings.LEVEL_ULTRA)
	q.auto_quality = true
	q.overrides = {"effect_scale": 2.0}
	q.save_settings(path)
	var q2 := QualitySettings.new()
	# نمونهٔ جدید خود load می‌کند؛ بازنویسی دستی برای مسیر سفارشی
	q2.load_settings(path)
	check_eq(q2.level, QualitySettings.LEVEL_ULTRA, "level بارگذاری شد")
	check(q2.auto_quality, "auto_quality بارگذاری شد")
	check_eq(float(q2.overrides.get("effect_scale", 0.0)), 2.0, "overrides بارگذاری شد")
	# پاکسازی
	var da := DirAccess.open("user://")
	if da != null:
		da.remove("test_quality_roundtrip.json")

func test_load_missing_file_defaults() -> void:
	var path := "user://test_quality_missing_xyz.json"
	var q := QualitySettings.new()
	var ok := q.load_settings(path)
	check(not ok, "فایل ناموجود false برمی‌گرداند")
	check_eq(q.level, QualitySettings.LEVEL_HIGH, "پیش‌فرض HIGH پس از نبود فایل")

func test_auto_quality_toggle() -> void:
	var q := QualitySettings.new()
	q.auto_quality = true
	q.auto = true
	check(q.auto_quality and q.auto, "Auto Quality فعال")
	q.auto_quality = false
	q.auto = false
	check(not q.auto_quality and not q.auto, "Auto Quality غیرفعال")

func test_aliases_are_quality_settings() -> void:
	var qm := QualityManager.new()
	var gq := GraphicsQuality.new()
	var gs := GraphicsSettings.new()
	check(qm is QualitySettings, "QualityManager alias")
	check(gq is QualitySettings, "GraphicsQuality alias")
	check(gs is QualitySettings, "GraphicsSettings alias")

func test_apply_to_viewport() -> void:
	var q := QualitySettings.new()
	q.set_level(QualitySettings.LEVEL_LOW)
	var vp := SubViewport.new()
	q.apply_to_viewport(vp)
	check_eq(int(vp.msaa_3d), 0, "msaa LOW = disabled")
	q.set_level(QualitySettings.LEVEL_ULTRA)
	q.apply_to_viewport(vp)
	check_eq(int(vp.msaa_3d), 2, "msaa ULTRA = 4x")
	vp.free()

func test_subdivision_values() -> void:
	var q := QualitySettings.new()
	for lvl in [QualitySettings.LEVEL_LOW, QualitySettings.LEVEL_HIGH, QualitySettings.LEVEL_ULTRA]:
		q.set_level(lvl)
		var sub := int(q.get_setting("water_subdivision", 0))
		check(sub > 0, "subdivision مثبت برای سطح %d" % lvl)
