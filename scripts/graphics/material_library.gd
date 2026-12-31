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

static func _fallback_paths(base: String) -> Dictionary:
	match base:
		"wood":
			return {
				"color": "res://assets/textures/pbr/wood_diff.jpg",
				"normal": "res://assets/textures/pbr/wood_nor.jpg",
				"roughness": "res://assets/textures/pbr/wood_rough.jpg",
				"ao": "res://assets/textures/pbr/wood_ao.jpg",
				"metallic": "",
			}
		"metal":
			return {
				"color": "res://assets/textures/pbr/metal_diff.jpg",
				"normal": "res://assets/textures/pbr/metal_nor.jpg",
				"roughness": "res://assets/textures/pbr/metal_rough.jpg",
				"ao": "res://assets/textures/pbr/metal_ao.jpg",
				"metallic": "res://assets/textures/pbr/metal_metal.jpg",
			}
		"fabric":
			return {
				"color": "res://assets/textures/pbr/fabric_diff.jpg",
				"normal": "res://assets/textures/pbr/fabric_nor.jpg",
				"roughness": "res://assets/textures/pbr/fabric_rough.jpg",
				"ao": "res://assets/textures/pbr/fabric_ao.jpg",
				"metallic": "",
			}
		_:
			return {
				"color": "res://assets/textures/pbr/stone_diff.jpg",
				"normal": "res://assets/textures/pbr/stone_nor.jpg",
				"roughness": "res://assets/textures/pbr/stone_rough.jpg",
				"ao": "res://assets/textures/pbr/stone_ao.jpg",
				"metallic": "",
			}

static func _candidate_suffixes(kind: String) -> Array[String]:
	match kind:
		"color":
			return ["_color", "_albedo", "_diff", "_diffuse", ""]
		"normal":
			return ["_nor", "_normal", "_nrm", "_normal_gl"]
		"roughness":
			return ["_rough", "_roughness"]
		"ao":
			return ["_ao", "_ambientocclusion", "_occlusion"]
		"metallic":
			return ["_metal", "_metallic", "_metalness"]
		_:
			return [""]

static func _find_texture(name: String, kind: String) -> String:
	var exts := ["jpg", "png", "webp"]
	for suffix in _candidate_suffixes(kind):
		for ext in exts:
			var path := "%s/%s%s.%s" % [HARBOR_DIR, name, suffix, ext]
			if ResourceLoader.exists(path):
				return path
	# fallback to pbr textures
	var fb := _fallback_paths(String(_definitions.get(name, {"base": "stone"})["base"]))
	var fb_path: String = String(fb.get(kind, ""))
	if fb_path != "" and ResourceLoader.exists(fb_path):
		return fb_path
	return ""

static func get_material(name: String, albedo_tint: Color = Color.WHITE, uv_scale: Vector3 = Vector3.ONE, quality_level: int = -1) -> StandardMaterial3D:
	var def: Dictionary = _definitions.get(name, {"base": "stone", "tint": Color.WHITE, "metallic": 0.0, "roughness": 0.9})
	var tint: Color = albedo_tint if albedo_tint != Color.WHITE else Color(def["tint"])
	var m := MeshKit.pbr_material(
		_find_texture(name, "color"),
		_find_texture(name, "normal"),
		_find_texture(name, "roughness"),
		_find_texture(name, "metallic"),
		_find_texture(name, "ao"),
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
