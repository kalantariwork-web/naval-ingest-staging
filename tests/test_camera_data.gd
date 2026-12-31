extends NavTestCase

func test_camera_modes() -> void:
	check(GameData.CAMERA_MODES.has("travel"), "travel mode")
	check(GameData.CAMERA_MODES.has("combat"), "combat mode")
	check(GameData.CAMERA_MODES.has("aerial"), "aerial mode")
	check(CameraOrbit.ELEVATION_MIN <= 0.2, "min elevation")
	check(CameraOrbit.ELEVATION_MAX >= 1.2, "max elevation")
	check(float(GameData.CAMERA_MODES["travel"].get("fov", 0.0)) > 0.0, "fov")