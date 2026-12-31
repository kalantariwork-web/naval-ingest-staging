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


## متریال PBR با تکسچرهای رایگان (Poly Haven و غیره). مسیرها res://... ؛ در صورت خالی بودن، آن نقشه حذف می‌شود.

static func _load_texture(path: String) -> Texture2D:
	if path == "":
		return null
	var t = load(path)
	if t is Texture2D:
		return t
	var img := Image.new()
	if img.load(path) == OK:
		return ImageTexture.create_from_image(img)
	push_error("MeshKit: cannot load texture %s" % path)
	return null

static func pbr_material(albedo_path: String = "", normal_path: String = "", roughness_path: String = "", metallic_path: String = "", ao_path: String = "", albedo_tint: Color = Color.WHITE, roughness_scale: float = 1.0, metallic_scale: float = 0.0, uv_scale: Vector3 = Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo_tint
	if albedo_path != "":
		m.albedo_texture = _load_texture(albedo_path)
	if normal_path != "":
		m.normal_enabled = true
		m.normal_texture = _load_texture(normal_path)
		m.normal_scale = 1.0
	if roughness_path != "":
		m.roughness_texture = _load_texture(roughness_path)
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness = roughness_scale
	if metallic_path != "":
		m.metallic_texture = _load_texture(metallic_path)
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.metallic = metallic_scale
	if ao_path != "":
		m.ao_enabled = true
		m.ao_texture = _load_texture(ao_path)
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.ao_light_affect = 0.5
	m.uv1_scale = uv_scale
	return m
