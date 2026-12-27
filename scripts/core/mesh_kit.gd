class_name MeshKit
extends RefCounted
## ابزار ساخت مش‌های ساده و پروسیجرال. هیچ مدل یا تکسچر خارجی استفاده نمی‌شود.

static func material(color: Color, roughness := 0.9, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


static func emissive_material(color: Color, energy := 1.5) -> StandardMaterial3D:
	var m := material(color, 0.5, 0.0)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


static func _instance(mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3, parent: Node3D, name_hint := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	if name_hint != "":
		mi.name = name_hint
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _instance(mesh, pos, mat, rot, parent)


static func cylinder(parent: Node3D, top_radius: float, bottom_radius: float, height: float, pos: Vector3, mat: Material, rot := Vector3.ZERO, segments := 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return _instance(mesh, pos, mat, rot, parent)


static func sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material, height := -1.0, segments := 12) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height if height > 0.0 else radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = 6
	return _instance(mesh, pos, mat, Vector3.ZERO, parent)


static func prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = size
	return _instance(mesh, pos, mat, rot, parent)
