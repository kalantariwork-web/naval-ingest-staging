extends NavTestCase

func test_audio_quiet_on_start() -> void:
	var am := AudioManager.new()
	check(am.audio_quiet_on_start(), "quiet on start")
	check(am.startup_peak_db() <= -40.0, "peak low")