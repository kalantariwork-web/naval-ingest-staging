class_name MaterialLibrary
extends RefCounted

const HARBOR_DIR := "res://assets/textures/harbor"

static var _definitions := {
	"limestone_a": {"tint": Color(0.92, 0.88, 0.78), "metallic": 0.0, "roughness": 0.92},
	"limestone_b": {"tint": Color(0.86, 0.82, 0.72), "metallic": 0.0, "roughness": 0.90},
	"limestone_c": {"tint": Color(0.78, 0.74, 0.66), "metallic": 0.0, "roughness": 0.88},
	"coral_a": {"tint": Color(0.82, 0.70, 0.52), "metallic": 0.0, "roughness": 0.85},
	"paving_a": {"tint": Color(0.72, 0.70, 0.64), "metallic": 0.0, "roughness": 0.80},
	"cobble_a": {"tint": Color(0.62, 0.60, 0.56), "metallic": 0.0, "roughness": 0.82},
	"plaster_a": {"tint": Color(0.90, 0.86, 0.76), "metallic": 0.0, "roughness": 0.75},
	"plaster_b": {"tint": Color(0.84, 0.80, 0.70), "metallic": 0.0, "roughness": 0.72},
	"wood_sea_a": {"tint": Color(0.50, 0.36, 0.22), "metallic": 0.0, "roughness": 0.85},
	"wood_sea_b": {"tint": Color(0.42, 0.30, 0.18), "metallic": 0.0, "roughness": 0.88},
	"wood_sea_c": {"tint": Color(0.34, 0.24, 0.14), "metallic": 0.0, "roughness": 0.90},
	"brick_a": {"tint": Color(0.70, 0.42, 0.30), "metallic": 0.0, "roughness": 0.86},
	"metal_rust": {"tint": Color(0.55, 0.40, 0.30), "metallic": 0.75, "roughness": 0.70},
	"rope_a": {"tint": Color(0.55, 0.46, 0.30), "metallic": 0.0, "roughness": 0.92},
	"fabric_a": {"tint": Color(0.85, 0.80, 0.70), "metallic": 0.0, "roughness": 0.88},
	"salt_a": {"tint": Color(0.95, 0.94, 0.90), "metallic": 0.0, "roughness": 0.60},
}

# Expected maps from the user's fixed harbor file list.
static var _expected_maps := {
	"brick_a": ["ao", "color", "nor", "rough"],
	"cobble_a": ["color", "nor", "rough"],
	"coral_a": ["ao", "color", "nor", "rough"],
	"fabric_a": ["ao", "color", "nor", "rough"],
	"limestone_a": ["ao", "color", "nor", "rough"],
	"limestone_b": ["ao", "color", "nor", "rough"],
	"limestone_c": ["ao", "color", "nor", "rough"],
	"metal_rust": ["ao", "color", "nor", "rough"],
	"paving_a": ["color", "nor", "rough"],
	"plaster_a": ["ao", "color", "nor", "rough"],
	"plaster_b": ["ao", "color", "nor", "rough"],
	"rope_a": ["color", "metal", "nor", "rough"],
	"salt_a": ["ao", "color", "nor", "rough"],
	"wood_sea_a": ["ao", "color", "metal", "nor", "rough"],
	"wood_sea_b": ["ao", "color", "nor", "rough"],
	"wood_sea_c": ["color", "nor", "rough"],
}

static var _suffix := {
	"color": "color",
	"normal": "nor",
	"roughness": "rough",
	"ao": "ao",
	"metallic": "metal",
}

static var _materials_built := 0
static var _textures_loaded := 0

static func material_names() -> PackedStringArray:
	var out := PackedStringArray()
	for k in _definitions.keys():
		out.append(String(k))
	return out

static func has_material(name: String) -> bool:
	return _definitions.has(name)

static func harbor_material_count() -> int:
	return _materials_built

static func harbor_texture_count() -> int:
	return _textures_loaded

static func _expected(name: String, kind: String) -> bool:
	var maps: Array = _expected_maps.get(name, [])
	return maps.has(kind if kind != "normal" and kind != "roughness" and kind != "metallic" else ("nor" if kind == "normal" else ("rough" if kind == "roughness" else "metal")))

static func _texture_path(base_dir: String, name: String, kind: String) -> String:
	var map_name := kind
	if kind == "normal":
		map_name = "nor"
	elif kind == "roughness":
		map_name = "rough"
	elif kind == "metallic":
		map_name = "metal"
	return base_dir + "/" + name + "_" + map_name + ".jpg"

static func _find_texture(name: String, kind: String, base_dir: String = HARBOR_DIR, required: bool = false) -> String:
	var path := _texture_path(base_dir, name, kind)
	var exists := ResourceLoader.exists(path) or FileAccess.file_exists(path)
	if exists:
		if base_dir == HARBOR_DIR:
			_textures_loaded += 1
		return path
	if required:
		push_error("MaterialLibrary: missing texture file %s" % path)
	return ""

static func get_material(name: String, albedo_tint: Color = Color.WHITE, uv_scale: Vector3 = Vector3.ONE, quality_level: int = -1, base_dir: String = HARBOR_DIR) -> StandardMaterial3D:
	var def: Dictionary = _definitions.get(name, {"tint": Color.WHITE, "metallic": 0.0, "roughness": 0.9})
	var tint: Color = albedo_tint if albedo_tint != Color.WHITE else Color(def["tint"])
	var need_metal := float(def.get("metallic", 0.0)) > 0.0
	var color_req := _expected(name, "color")
	var normal_req := _expected(name, "normal")
	var rough_req := _expected(name, "roughness")
	var ao_req := _expected(name, "ao")
	var metal_req := _expected(name, "metallic")
	var color_path := _find_texture(name, "color", base_dir, color_req)
	var normal_path := _find_texture(name, "normal", base_dir, normal_req)
	var rough_path := _find_texture(name, "roughness", base_dir, rough_req)
	var metal_path := _find_texture(name, "metallic", base_dir, metal_req and need_metal)
	var ao_path := _find_texture(name, "ao", base_dir, ao_req)
	if color_path == "" or normal_path == "" or rough_path == "":
		push_error("MaterialLibrary: material %s uses simple color because a required texture is missing" % name)
		var simple := MeshKit.material(tint, float(def.get("roughness", 0.9)), float(def.get("metallic", 0.0)))
		if base_dir == HARBOR_DIR:
			_materials_built += 1
		return simple
	var m := MeshKit.pbr_material(
		color_path,
		normal_path,
		rough_path,
		metal_path,
		ao_path,
		tint,
		float(def.get("roughness", 0.9)),
		float(def.get("metallic", 0.0)),
		uv_scale
	)
	if quality_level >= 0 and quality_level <= 1:
		m.uv1_scale = uv_scale * 0.75
	if base_dir == HARBOR_DIR:
		_materials_built += 1
	return m

static func tint_for(name: String) -> Color:
	var def: Dictionary = _definitions.get(name, {"tint": Color.WHITE})
	return Color(def.get("tint", Color.WHITE))