extends NavTestCase

func test_export_presets_android() -> void:
	var cf := ConfigFile.new()
	check(cf.load("res://export_presets.cfg") == OK, "export_presets.cfg loads")
	if cf.get_sections().size() == 0:
		return
	check(str(cf.get_value("preset.0", "name", "")) == "Android", "preset name is Android")
	check(str(cf.get_value("preset.0", "platform", "")) == "Android", "preset platform is Android")
	var opts := "preset.0.options"
	check(str(cf.get_value(opts, "package/unique_name", "")) == "com.kalantariwork.naval", "package name")
	check(bool(cf.get_value(opts, "architectures/arm64-v8a", false)), "arm64 enabled")
	check(not bool(cf.get_value(opts, "architectures/x86_64", true)), "x86_64 disabled")
	check(str(cf.get_value(opts, "version/name", "")) == "0.9.0", "version name")
	check(int(cf.get_value(opts, "version/code", 0)) == 9, "version code")