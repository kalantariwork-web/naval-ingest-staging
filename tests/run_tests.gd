extends SceneTree
## اجراکننده تست‌های منطقی:
## godot --headless --path . -s res://tests/run_tests.gd

const SUITES := [
	preload("res://tests/test_consumption.gd"),
	preload("res://tests/test_wind.gd"),
	preload("res://tests/test_accuracy.gd"),
	preload("res://tests/test_ship.gd"),
	preload("res://tests/test_combat.gd"),
	preload("res://tests/test_economy.gd"),
	preload("res://tests/test_voyage.gd"),
	preload("res://tests/test_world.gd"),
	preload("res://tests/test_nav.gd"),
	preload("res://tests/test_battle.gd"),
	preload("res://tests/test_icons.gd"),
	preload("res://tests/test_controls.gd"),
	preload("res://tests/test_save.gd"),
	preload("res://tests/test_fleet_migration.gd"),
	preload("res://tests/test_balance.gd"),
	preload("res://tests/test_fire.gd"),
	preload("res://tests/test_stage7.gd"),
	preload("res://tests/test_provisions.gd"),
	preload("res://tests/test_balloon.gd"),
	preload("res://tests/test_quality.gd"),
	preload("res://tests/test_warehouse_law.gd"),
	preload("res://tests/test_between_waves.gd"),
	preload("res://tests/test_objectives.gd"),
	preload("res://tests/test_strait.gd"),
	preload("res://tests/test_harbor_buildings.gd"),
	preload("res://tests/test_enemy_roles.gd"),
	preload("res://tests/test_repair_cost.gd"),
	preload("res://tests/test_protector_caravan.gd"),
	preload("res://tests/test_shipyard_build.gd"),
	preload("res://tests/test_crew_stage7.gd"),
	preload("res://tests/test_ship_upgrade.gd"),
	preload("res://tests/test_crew_experience_save.gd"),
	preload("res://tests/test_crew_ratio.gd"),
	preload("res://tests/test_camera_data.gd"),
	preload("res://tests/test_voyage_resume.gd"),
	preload("res://tests/test_voyage_resume_runtime.gd"),
	preload("res://tests/test_weather_warning_hud.gd"),
	preload("res://tests/test_graphics_quality.gd"),
	preload("res://tests/test_quality_apply.gd"),
	preload("res://tests/test_material_library_loads.gd"),
	preload("res://tests/test_material_library_loader.gd"),
	preload("res://tests/test_contact_shadow_fog.gd"),
	preload("res://tests/test_vram_compression.gd"),
	preload("res://tests/test_sky_lighting.gd"),
	preload("res://tests/test_draw_calls.gd"),
	preload("res://tests/test_debug_overlay.gd"),
	preload("res://tests/test_settings_persist.gd"),
	preload("res://tests/test_android_compat.gd"),
	preload("res://tests/test_ui_assets.gd"),
	preload("res://tests/test_harbor_life.gd"),
	preload("res://tests/test_export_presets.gd"),
	preload("res://tests/test_old_save_migration.gd"),
	preload("res://tests/test_ui_small_screen.gd"),
	preload("res://tests/test_audio_quiet.gd"),
	preload("res://tests/test_mission_waves.gd"),
	preload("res://tests/test_captain_level.gd"),
]


func _initialize() -> void:
	var total_checks := 0
	var total_failures := 0
	for s in SUITES:
		if not s.can_instantiate():
			total_failures += 1
			print("[FAIL] %s — script could not be compiled" % str(s.resource_path).get_file())
			continue
		var suite = s.new()
		suite.execute()
		total_checks += int(suite.checks)
		total_failures += suite.failures.size()
		var status: String = "PASS" if suite.failures.is_empty() else "FAIL"
		print("[%s] %s — %d checks, %d failures" % [status, str(s.resource_path).get_file(), int(suite.checks), suite.failures.size()])
		for f in suite.failures:
			print("    FAIL: " + str(f))
	print("TOTAL: %d checks, %d failures" % [total_checks, total_failures])
	print("RESULT: %s" % ("ALL PASS" if total_failures == 0 and total_checks > 0 else "FAILED"))
	quit(0 if total_failures == 0 and total_checks > 0 else 1)