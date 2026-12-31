extends NavTestCase
const MaterialLibrary = preload("res://scripts/graphics/material_library.gd")

func test_material_library_loads() -> void:
	if not DirAccess.dir_exists_absolute("res://assets/textures/harbor"):
		print("SKIP: harbor assets missing in this workspace")
		return
	for n in MaterialLibrary.material_names():
		var m := MaterialLibrary.get_material(n)
		check(m != null, "material %s" % n)
		check(m.albedo_texture != null, "albedo loaded %s" % n)
		check(m.normal_texture != null, "normal loaded %s" % n)
		check(m.roughness_texture != null, "roughness loaded %s" % n)

func test_multimesh_port() -> void:
	var port := preload("res://scenes/port/Port.tscn").instantiate()
	port._ready()
	var found := false
	for c in port.get_children():
		if c is MultiMeshInstance3D:
			found = true
			check(c.multimesh != null, "multimesh present")
			check(c.multimesh.instance_count > 0, "multimesh instances")
	check(found, "port has multimesh")