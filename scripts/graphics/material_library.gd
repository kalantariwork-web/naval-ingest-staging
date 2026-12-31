class_name MaterialLibrary
extends RefCounted

const HARBOR_DIR := "res://assets/textures/harbor"
const PBR_DIR := "res://assets/textures/pbr"

static var _definitions := {
	"limestone_a": {"base": "stone", "tint": Color(0.92, 0.88, 0.78), "metallic": 0.0, "roughness": 0.92},
	"limestone_b": {"base": "stone", "tint": Color(0.86, 0.82, 0.72), "metallic": 0.0, "roughness": 0.90},
	"limestone_c": {"base": "stone", "tint": Color(0.78, 0.74, 0.66), "metallic": 0.0, "roughness": 0.88},
	"coral_a": {"base": "stone", "tint": Color(0.82, 0.70, 0.52), "metallic": 0.0, "roughness": 0.85},
	"paving_a": {"base": "stone", "tint": Color(0.72, 0.70, 0.64), "metallic": 0.0, "roughness": 0.80},
	"cobble_a": {"base": "stone", "tint": Color(0.62, 0.60, 0.56), "metallic": 0.0, "roughness": 0.82},
	"plaster_a": {"base": "fabric", "tint": Color(0.90, 0.86, 0.76), "metallic": 0.0, "roughness": 0.75},
	"plaster_b": {"base": "fabric", "tint": Color(0.84, 0.80, 0.70), "metallic": 0.0, "roughness": 0.72},
	"wood_sea_a": {"base": "wood", "tint": Color(0.50, 0.36, 0.22), "metallic": 0.0, "roughness": 0.85},
	"wood_sea_b": {"base": "wood", "tint": Color(0.42, 0.30, 0.18), "metallic": 0.0, "roughness": 0.88},
	"wood_sea_c": {"base": "wood", "tint": Color(0.34, 0.24, 0.14), "metallic": 0.0, "roughness": 0.90},
	"brick_a": {"base": "stone", "tint": Color(0.70, 0.42, 0.30), "metallic": 0.0, "roughness": 0.86},
	"metal_rust": {"base": "metal", "tint": Color(0.55, 0.40, 0.30), "metallic": 0.75, "roughness": 0.70},
	"rope_a": {"base": "fabric", "tint": Color(0.55, 0.46, 0.30), "metallic": 0.0, "roughness": 0.92},
	"fabric_a": {"base": "fabric", "tint": Color(0.85, 0.80, 0.70), "metallic": 0.0, "roughness": 0.88},
	"salt_a": {"base": "stone", "tint": Color(0.95, 0.94, 0.90), "metallic": 0.0, "roughness": 0.60},
}

static func material_names() -> PackedStringArray:
	var out := PackedStringArray()
	for k in _definitions.keys():
		out.append(String(k))
	return out

static func has_material(name: String) -> bool:
	return _definitions.has(name)

static func _kind_matches(file: String, kind: String, name: String) -> bool:
	var f := file.to_lower()
	var stem := file.get_basename().to_lower()
	if kind == "color" and stem == name.to_lower():
		return true
	match kind:
		"color":
			return f.contains("color") or f.contains("albedo") or f.contains("diff") or f.contains("base")
		"normal":
			return f.contains("nor") or f.contains("normal")
		"roughness":
			return f.contains("rough")
		"ao":
			return f.contains("ao") or f.contains("occlusion")
		"metallic":
			return f.contains("metal")
		_:
			return false

static func _find_texture(name: String, kind: String, required: bool = true) -> String:
	var dir := DirAccess.open(HARBOR_DIR)
	if dir == null:
		if required:
			push_error("MaterialLibrary: cannot open directory %s" % HARBOR_DIR)
		return ""
	dir.list_dir_begin()
	var best := ""
	var file := dir.get_next()
	while file != "":
		if not dir.current_is_dir():
			if file.get_basename().to_lower().begins_with(name.to_lower()) and _kind_matches(file, kind, name):
				if best == "" or file < best:
					best = file
		file = dir.get_next()
	dir.list_dir_end()
	if best == "":
		if required:
			push_error("MaterialLibrary: missing %s texture for %s in %s" % [kind, name, HARBOR_DIR])
		return ""
	return HARBOR_DIR + "/" + best

static func get_material(name: String, albedo_tint: Color = Color.WHITE, uv_scale: Vector3 = Vector3.ONE, quality_level: int = -1) -> StandardMaterial3D:
	var def: Dictionary = _definitions.get(name, {"base": "stone", "tint": Color.WHITE, "metallic": 0.0, "roughness": 0.9})
	var tint: Color = albedo_tint if albedo_tint != Color.WHITE else Color(def["tint"])
	var need_metal := float(def.get("metallic", 0.0)) > 0.0
	var m := MeshKit.pbr_material(
		_find_texture(name, "color", true),
		_find_texture(name, "normal", true),
		_find_texture(name, "roughness", true),
		_find_texture(name, "metallic", need_metal),
		_find_texture(name, "ao", false),
		tint,
		float(def.get("roughness", 0.9)),
		float(def.get("metallic", 0.0)),
		uv_scale
	)
	# quality-aware texture scale is handled by uv_scale; keep mipmaps enabled by default.
	if quality_level >= 0 and quality_level <= 1:
		m.uv1_scale = uv_scale * 0.75
	return m

static func tint_for(name: String) -> Color:
	var def: Dictionary = _definitions.get(name, {"tint": Color.WHITE})
	return Color(def.get("tint", Color.WHITE))
