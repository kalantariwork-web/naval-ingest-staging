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
	var deep := Color(0.02, 0.15, 0.25)
	var shallow := Color(0.05, 0.34, 0.44)
	match weather_key:
		"storm":
			h = 0.95
			foam = 0.75
			deep = Color(0.03, 0.07, 0.11)
			shallow = Color(0.07, 0.16, 0.20)
		"fog":
			h = 0.20
			foam = 0.10
			deep = Color(0.20, 0.27, 0.30)
			shallow = Color(0.30, 0.38, 0.40)
		"cloudy":
			h = 0.35 + 0.25 * wind_strength
			foam = 0.25
			deep = Color(0.04, 0.14, 0.21)
			shallow = Color(0.09, 0.30, 0.37)
		_:
			h = 0.20 + 0.30 * wind_strength
			foam = 0.20
	mat.set_shader_parameter("wave_height", h)
	mat.set_shader_parameter("foam_amount", foam)
	mat.set_shader_parameter("deep_color", deep)
	mat.set_shader_parameter("shallow_color", shallow)


static func create(weather_key := "clear", wind_strength := 0.6, size := 3200.0) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	mesh.subdivide_width = 140
	mesh.subdivide_depth = 140
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = mesh
	var mat := create_material()
	apply_weather(mat, weather_key, wind_strength)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
