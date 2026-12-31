extends NavTestCase
const MaterialLibrary = preload("res://scripts/graphics/material_library.gd")

func test_material_library_loads() -> void:
	if not DirAccess.dir_exists_absolute("res://assets/textures/harbor"):
		print("SKIP: harbor assets missing in this workspace")
		return
	var before_mats: int = MaterialLibrary.harbor_material_count()
	var before_tex: int = MaterialLibrary.harbor_texture_count()
	for n in MaterialLibrary.material_names():
		var m: StandardMaterial3D = MaterialLibrary.get_material(n, Color.WHITE, Vector3.ONE)
		check(m != null, "material %s" % n)
	check(MaterialLibrary.harbor_material_count() - before_mats == MaterialLibrary.material_names().size(), "all harbor materials built")
	check(MaterialLibrary.harbor_texture_count() - before_tex >= 53, "harbor textures loaded")
	print("HARBOR MATERIALS: %d, TEXTURES: %d" % [MaterialLibrary.harbor_material_count() - before_mats, MaterialLibrary.harbor_texture_count() - before_tex])