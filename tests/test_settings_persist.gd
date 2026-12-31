extends NavTestCase

func test_quality_persists() -> void:
	var s = load("res://scripts/ui/settings.gd").new()
	s.set_quality_level(1)
	var s2 = load("res://scripts/ui/settings.gd").new()
	check_eq(s2.quality_level(), 1, "quality level persisted")

func test_audio_persists() -> void:
	var s = load("res://scripts/ui/settings.gd").new()
	s.set_audio_volume("music", 0.25)
	var s2 = load("res://scripts/ui/settings.gd").new()
	check_near(s2.get_audio_volume("music"), 0.25, 0.001, "audio volume persisted")

func test_debug_overlay_persists() -> void:
	var s = load("res://scripts/ui/settings.gd").new()
	s.set_debug_overlay_enabled(true)
	var s2 = load("res://scripts/ui/settings.gd").new()
	check(s2.debug_overlay_enabled(), "debug overlay setting persisted")