extends NavTestCase
const MaterialLibrary = preload("res://scripts/graphics/material_library.gd")

func test_material_library_loader_exact_paths() -> void:
	var dir_path := "user://test_harbor"
	DirAccess.make_dir_recursive_absolute(dir_path)
	for f in ["demo_color.jpg", "demo_nor.jpg", "demo_rough.jpg", "demo_ao.jpg", "demo_metal.jpg"]:
		var file := FileAccess.open(dir_path + "/" + f, FileAccess.WRITE)
		file.close()
	check(MaterialLibrary._find_texture("demo", "color", dir_path, true) == dir_path + "/demo_color.jpg", "color path")
	check(MaterialLibrary._find_texture("demo", "normal", dir_path, true) == dir_path + "/demo_nor.jpg", "normal path")
	check(MaterialLibrary._find_texture("demo", "roughness", dir_path, true) == dir_path + "/demo_rough.jpg", "roughness path")
	check(MaterialLibrary._find_texture("demo", "ao", dir_path, false) == dir_path + "/demo_ao.jpg", "ao path")
	check(MaterialLibrary._find_texture("demo", "metallic", dir_path, false) == dir_path + "/demo_metal.jpg", "metal path")
	check(MaterialLibrary._find_texture("missing", "color", dir_path, false) == "", "missing returns empty")
	var mat := MaterialLibrary.get_material("limestone_a", Color.WHITE, Vector3.ONE, -1, dir_path)
	check(mat != null, "material from fake dir")
	# cleanup
	var dir := DirAccess.open(dir_path)
	if dir != null:
		dir.list_dir_begin()
		var f2 := dir.get_next()
		while f2 != "":
			if not dir.current_is_dir():
				dir.remove(f2)
			f2 = dir.get_next()
		dir.list_dir_end()
	DirAccess.remove_absolute(dir_path)