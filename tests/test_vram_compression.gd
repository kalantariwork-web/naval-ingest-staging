extends NavTestCase

func test_vram_compression() -> void:
	check(bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc", false)), "etc2 astc enabled")
	check(bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_s3tc_bptc", false)), "s3tc bptc enabled")
	print("VRAM COMPRESSION: etc2_astc=%s s3tc_bptc=%s" % [str(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc")), str(ProjectSettings.get_setting("rendering/textures/vram_compression/import_s3tc_bptc"))])