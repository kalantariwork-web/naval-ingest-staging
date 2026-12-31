class_name MeshBatcher
extends RefCounted

var _groups: Dictionary = {}

func add_mesh_instance(mi: MeshInstance3D, relative_to: Node3D) -> void:
	if mi == null or mi.mesh == null:
		return
	var base_xform := relative_to.global_transform.affine_inverse() * mi.global_transform
	var mat_override := mi.material_override
	for s in mi.mesh.get_surface_count():
		var mat := mat_override
		if mat == null:
			mat = mi.mesh.surface_get_material(s)
		if mat == null:
			mat = StandardMaterial3D.new()
		if not _groups.has(mat):
			_groups[mat] = []
		_groups[mat].append({"mesh": mi.mesh, "surface": s, "xform": base_xform})

func build(parent: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mat in _groups.keys():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for e in _groups[mat]:
			st.append_from(e["mesh"], int(e["surface"]), e["xform"])
		var am := st.commit()
		if am.get_surface_count() > 0:
			am.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = mat
		parent.add_child(mi)
		out.append(mi)
	return out

func batch_subtree(root: Node3D, relative_to: Node3D, exclude: Callable = Callable()) -> Array[MeshInstance3D]:
	var to_remove: Array[Node] = []
	var stack: Array[Node] = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if not is_instance_valid(n):
			continue
		if n is MeshInstance3D:
			var skip := false
			if exclude.is_valid():
				skip = bool(exclude.call(n))
			if not skip:
				add_mesh_instance(n, relative_to)
				to_remove.append(n)
		for c in n.get_children():
			stack.append(c)
	for n in to_remove:
		if is_instance_valid(n) and n.get_parent() != null:
			n.get_parent().remove_child(n)
		if is_instance_valid(n):
			n.queue_free()
	return build(relative_to)