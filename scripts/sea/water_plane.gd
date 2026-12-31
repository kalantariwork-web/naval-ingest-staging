class_name WaterPlane
extends RefCounted
## ساخت سطح آب با شیدر موج ساده. ارتفاع و رنگ موج با آب‌وهوا عوض می‌شود.

const SHADER_PATH := "res://shaders/water.gdshader"


static func create_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_PATH)
	return mat


## تنظیم پارامترهای شیدر برای وضعیت آب‌وهوا.
static func apply_weather(mat: ShaderMaterial, weather_key: String, wind_strength: float) -> void:
	if mat == null:
		return
	var h := 0.3
	var foam := 0.25
	var deep := Color(0.015, 0.17, 0.31)
	var shallow := Color(0.05, 0.44, 0.55)
	var horizon := Color(0.60, 0.78, 0.90)
	match weather_key:
		"storm":
			h = 0.95
			foam = 0.75
			deep = Color(0.02, 0.06, 0.10)
			shallow = Color(0.06, 0.15, 0.20)
			horizon = Color(0.28, 0.33, 0.38)
		"fog":
			h = 0.20
			foam = 0.10
			deep = Color(0.18, 0.25, 0.28)
			shallow = Color(0.28, 0.36, 0.38)
			horizon = Color(0.72, 0.76, 0.78)
		"cloudy":
			h = 0.35 + 0.25 * wind_strength
			foam = 0.25
			deep = Color(0.03, 0.13, 0.21)
			shallow = Color(0.08, 0.30, 0.38)
			horizon = Color(0.68, 0.74, 0.80)
		_:
			h = 0.20 + 0.30 * wind_strength
			foam = 0.20
			h *= 1.0
	mat.set_shader_parameter("wave_height", h)
	mat.set_shader_parameter("foam_amount", foam)
	mat.set_shader_parameter("deep_color", deep)
	mat.set_shader_parameter("shallow_color", shallow)
	mat.set_shader_parameter("horizon_color", horizon)


static func create(weather_key := "clear", wind_strength := 0.6, size := 3200.0, quality_level := -1) -> MeshInstance3D:
	if quality_level < 0:
		quality_level = QualityManager.new().current_level
	var q := QualityManager.new()
	q.current_level = quality_level
	var sub := int(q.get_setting("water_subdivision", 128))
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	mesh.subdivide_width = sub
	mesh.subdivide_depth = sub
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = mesh
	var mat := create_material()
	apply_weather(mat, weather_key, wind_strength)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
