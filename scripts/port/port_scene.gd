extends Node3D
## صحنه سه‌بعدی بندر: آب، اسکله، ساختمان‌های ساحلی، فانوس دریایی و کشتی‌های پهلوگرفته.
## همه چیز با مش‌های ساده پروسیجرال ساخته می‌شود.

const SHIP_SCENE := preload("res://scenes/ships/Ship.tscn")
const MaterialLibrary = preload("res://scripts/graphics/material_library.gd")
const MeshBatcher = preload("res://scripts/core/mesh_batcher.gd")

var _time := 0.0
var _camera: Camera3D = null
var _moored_views: Array = []
var _moored_bases: Array = []
var _water_mat: ShaderMaterial = null
var _env: Environment = null
var _quality: QualityManager = null
var _workers: Array = []
var _harbor_life_root: Node3D = null
var _harbor_life_nodes: Array = []
var _life_time := 0.0
var _sun: DirectionalLight3D = null
var _audio = null


func _ready() -> void:
	_build_environment()
	_build_water()
	_build_harbor()
	_build_details()
	_batch_port_static()
	print("[Naval] Harbor materials: %d built, %d textures loaded" % [MaterialLibrary.harbor_material_count(), MaterialLibrary.harbor_texture_count()])
	_build_camera()
	_audio = load("res://scripts/audio/audio_manager.gd").new()
	add_child(_audio)
	_audio.start_ambient("clear")
	_audio.start_music("port")


func _process(delta: float) -> void:
	_time += delta
	_life_time += delta
	_update_harbor_life(delta)
	for w in _workers:
		_update_worker(w, delta)
	for i in _moored_views.size():
		var v: Node3D = _moored_views[i]
		if is_instance_valid(v):
			var base: Vector3 = _moored_bases[i]
			v.position = base + Vector3(0.0, sin(_time * 0.8 + float(i)) * 0.08, 0.0)
	if _camera != null:
		_camera.position = Vector3(sin(_time * 0.06) * 24.0 + 6.0, 23.0, 104.0)
		_camera.look_at(Vector3(0.0, 3.0, 26.0), Vector3.UP)


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.10, 0.30, 0.70)
	sm.sky_horizon_color = Color(0.74, 0.84, 0.94)
	sm.ground_bottom_color = Color(0.08, 0.18, 0.24)
	sm.ground_horizon_color = Color(0.74, 0.84, 0.94)
	sm.sky_curve = 0.18
	sm.ground_curve = 0.06
	sm.sun_angle_max = 30.0
	sm.sun_curve = 0.08
	sm.sky_cover = _make_cloud_texture()
	sm.sky_cover_modulate = Color(1.0, 1.0, 1.0, 0.18)
	sm.use_debanding = true
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.86, 0.80, 0.70)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_depth_begin = 20.0
	env.fog_depth_end = 220.0
	env.fog_light_color = Color(0.72, 0.82, 0.92)
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)
	_sun = DirectionalLight3D.new()
	var sun := _sun
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-30.0, -35.0, 0.0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.02
	sun.shadow_normal_bias = 0.8
	sun.light_angular_distance = 0.5
	add_child(sun)
	_env = env
	var _q := QualityManager.new()
	_q.apply_to_environment(env, sun)
	_q.apply_to_viewport(get_viewport())


func _build_water() -> void:
	var water := WaterPlane.create("clear", 0.45, 2600.0)
	_water_mat = water.material_override as ShaderMaterial
	QualitySettings.new().apply_water(_water_mat)
	add_child(water)


func _build_harbor() -> void:
	var m_sand := MaterialLibrary.get_material("salt_a", Color(0.80, 0.72, 0.55), Vector3(4, 4, 1))
	var m_wood := MaterialLibrary.get_material("wood_sea_a", Color(0.50, 0.36, 0.22), Vector3(2, 2, 1))
	var m_wood_dark := MaterialLibrary.get_material("wood_sea_b", Color(0.36, 0.25, 0.15), Vector3(2, 2, 1))
	var m_wall := MaterialLibrary.get_material("limestone_a", Color(0.90, 0.85, 0.74), Vector3(2, 2, 1))
	var m_wall2 := MaterialLibrary.get_material("limestone_b", Color(0.82, 0.70, 0.52), Vector3(2, 2, 1))
	var m_roof := MaterialLibrary.get_material("wood_sea_c", Color(0.66, 0.32, 0.22), Vector3(2, 2, 1))
	var m_roof2 := MaterialLibrary.get_material("wood_sea_c", Color(0.35, 0.45, 0.52), Vector3(2, 2, 1))
	var m_stone := MaterialLibrary.get_material("coral_a", Color(0.72, 0.70, 0.64), Vector3(2, 2, 1))

	# خشکی و ساحل
	MeshKit.box(self, Vector3(340.0, 3.0, 120.0), Vector3(0.0, 0.6, 88.0), m_sand)
	# اسکله چوبی
	MeshKit.box(self, Vector3(150.0, 1.0, 12.0), Vector3(-10.0, 1.6, 22.0), m_wood)
	for i in 11:
		var x := -80.0 + i * 14.0
		MeshKit.cylinder(self, 0.45, 0.55, 5.0, Vector3(x, -0.4, 28.5), m_wood_dark, Vector3.ZERO, 8)
		MeshKit.cylinder(self, 0.45, 0.55, 5.0, Vector3(x, -0.4, 15.5), m_wood_dark, Vector3.ZERO, 8)

	# ساختمان‌های ساحلی
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 9:
		var bx := -70.0 + i * 17.5
		var h := rng.randf_range(7.0, 15.0)
		var wz := rng.randf_range(10.0, 18.0)
		var bz := 46.0 + rng.randf_range(0.0, 16.0)
		var wall_m := m_wall if i % 2 == 0 else m_wall2
		MeshKit.box(self, Vector3(12.0, h, wz), Vector3(bx, 2.1 + h * 0.5, bz), wall_m)
		MeshKit.prism(self, Vector3(wz + 1.5, 3.2, 13.0), Vector3(bx, 2.1 + h + 1.6, bz), m_roof if i % 3 != 0 else m_roof2, Vector3(0.0, PI * 0.5, 0.0))

	# فانوس دریایی انتهای اسکله
	MeshKit.cylinder(self, 2.2, 3.2, 24.0, Vector3(-82.0, 13.6, 22.0), m_stone, Vector3.ZERO, 14)
	MeshKit.cylinder(self, 2.35, 2.75, 4.0, Vector3(-82.0, 13.0, 22.0), m_roof, Vector3.ZERO, 14)
	MeshKit.cylinder(self, 2.0, 2.0, 0.5, Vector3(-82.0, 26.0, 22.0), m_wood_dark, Vector3.ZERO, 14)
	MeshKit.sphere(self, 1.4, Vector3(-82.0, 27.2, 22.0), MeshKit.emissive_material(Color(1.0, 0.85, 0.45), 2.0), -1.0, 12)
	MeshKit.cylinder(self, 0.0, 2.1, 2.6, Vector3(-82.0, 29.4, 22.0), m_roof, Vector3.ZERO, 14)

	# کشتی‌های پهلوگرفته (فقط نمایشی)
	var moored := [["ship_catapult", -34.0, 9.0, 0.0], ["ship_ram", 14.0, 9.5, PI], ["ship_steamboat", 66.0, 8.5, PI]]
	for m in moored:
		var sim := ShipSim.create_player(str(m[0]))
		sim.pos = Vector2(float(m[1]), float(m[2]))
		sim.heading = float(m[3])
		# تنوع نمایشی حالت بادبان در بندر: منجنیق نیمه، دژکوب جمع، بخار پر
		if str(m[0]) == "ship_ram":
			sim.sail_state = ShipSim.SAIL_FURLED
		elif str(m[0]) == "ship_catapult":
			sim.sail_state = ShipSim.SAIL_HALF
		else:
			sim.sail_state = ShipSim.SAIL_FULL
		sim.speed_kn = 0.0
		var view = SHIP_SCENE.instantiate()
		add_child(view)
		view.setup(sim)
		view.batch_static_meshes()
		_moored_views.append(view)
		_moored_bases.append(view.position)


func _build_details() -> void:
	# تجهیزات اسکله
	var m_metal := MaterialLibrary.get_material("metal_rust", Color(0.55, 0.45, 0.35), Vector3(1, 1, 1))
	var m_wood := MaterialLibrary.get_material("wood_sea_a", Color(0.45, 0.32, 0.20), Vector3(1, 1, 1))
	var m_wood_dark := MaterialLibrary.get_material("wood_sea_b", Color(0.30, 0.22, 0.14), Vector3(1, 1, 1))
	var m_rope := MaterialLibrary.get_material("rope_a", Color(0.50, 0.40, 0.25), Vector3(1, 1, 1))
	var m_fabric := MaterialLibrary.get_material("fabric_a", Color(0.75, 0.70, 0.60), Vector3(1, 1, 1))
	var m_stone := MaterialLibrary.get_material("limestone_b", Color(0.70, 0.66, 0.60), Vector3(1, 1, 1))
	var m_palm_trunk := MaterialLibrary.get_material("wood_sea_c", Color(0.32, 0.22, 0.14), Vector3(1, 1, 1))
	var m_palm_leaf := MaterialLibrary.get_material("fabric_a", Color(0.18, 0.30, 0.16), Vector3(1, 1, 1))
	# حلقه فلزی برای طناب
	MeshKit.cylinder(self, 1.2, 1.2, 0.24, Vector3(-78.0, 2.2, 18.0), m_metal, Vector3(PI * 0.5, 0.0, 0.0), 16)
	MeshKit.cylinder(self, 1.2, 1.2, 0.24, Vector3(62.0, 2.2, 18.0), m_metal, Vector3(PI * 0.5, 0.0, 0.0), 16)
	# ستون مهار چوبی و سنگی
	MeshKit.cylinder(self, 0.35, 0.45, 4.0, Vector3(-60.0, 1.0, 30.0), m_wood_dark, Vector3.ZERO, 8)
	MeshKit.cylinder(self, 0.6, 0.7, 1.0, Vector3(-60.0, -0.5, 30.0), m_stone, Vector3.ZERO, 8)
	# طناب ضخیم
	MeshKit.cylinder(self, 0.08, 0.08, 12.0, Vector3(-30.0, 2.6, 24.0), m_rope, Vector3(0.0, 0.0, PI * 0.5), 6)
	# نردبان چوبی
	for i in 6:
		MeshKit.box(self, Vector3(0.12, 0.08, 1.4), Vector3(-45.0, 0.4 + i * 0.7, 16.0), m_wood)
	MeshKit.cylinder(self, 0.06, 0.06, 4.5, Vector3(-45.6, 2.2, 16.0), m_wood_dark, Vector3.ZERO, 6)
	MeshKit.cylinder(self, 0.06, 0.06, 4.5, Vector3(-44.4, 2.2, 16.0), m_wood_dark, Vector3.ZERO, 6)
	# لنگر قدیمی
	MeshKit.box(self, Vector3(1.6, 0.3, 0.3), Vector3(50.0, 0.6, 20.0), m_metal)
	MeshKit.box(self, Vector3(0.3, 1.4, 0.3), Vector3(50.0, 1.3, 20.0), m_metal)
	# الوار ضربه‌گیر
	MeshKit.cylinder(self, 0.25, 0.25, 6.0, Vector3(10.0, 0.8, 16.0), m_wood_dark, Vector3(0.0, 0.0, PI * 0.5), 8)
	# قرقره چوبی
	MeshKit.cylinder(self, 0.5, 0.5, 0.4, Vector3(25.0, 2.0, 24.0), m_wood, Vector3(0.0, 0.0, PI * 0.5), 10)
	# جرثقیل دستی
	MeshKit.box(self, Vector3(0.2, 4.0, 0.2), Vector3(70.0, 3.0, 24.0), m_wood_dark)
	MeshKit.box(self, Vector3(3.0, 0.2, 0.2), Vector3(71.5, 5.0, 24.0), m_wood_dark)
	MeshKit.cylinder(self, 0.15, 0.15, 0.6, Vector3(73.0, 5.0, 24.0), m_metal, Vector3(0.0, 0.0, PI * 0.5), 6)

	# بارگیری: بشکه، جعبه، گونی، سبد، چرخ‌دستی، تخته
	var barrel_mesh := CylinderMesh.new()
	barrel_mesh.top_radius = 0.45
	barrel_mesh.bottom_radius = 0.45
	barrel_mesh.height = 0.9
	barrel_mesh.radial_segments = 10
	var mm_barrels := MultiMesh.new()
	mm_barrels.transform_format = MultiMesh.TRANSFORM_3D
	mm_barrels.mesh = barrel_mesh
	mm_barrels.instance_count = 8
	var mmi_barrels := MultiMeshInstance3D.new()
	mmi_barrels.multimesh = mm_barrels
	mmi_barrels.material_override = m_wood_dark
	add_child(mmi_barrels)
	for i in 8:
		var x := -50.0 + (i % 4) * 2.2
		var z := 20.0 + int(i / 4) * 2.2
		mm_barrels.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 0.45, z)))
	var crate_mesh := BoxMesh.new()
	crate_mesh.size = Vector3(0.9, 0.7, 0.9)
	var mm_crates := MultiMesh.new()
	mm_crates.transform_format = MultiMesh.TRANSFORM_3D
	mm_crates.mesh = crate_mesh
	mm_crates.instance_count = 10
	var mmi_crates := MultiMeshInstance3D.new()
	mmi_crates.multimesh = mm_crates
	mmi_crates.material_override = m_wood
	add_child(mmi_crates)
	for i in 10:
		var x := 30.0 + (i % 5) * 1.6
		var z := 22.0 + int(i / 5) * 1.6
		mm_crates.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 0.35, z)))
	# گونی پارچه‌ای
	for i in 4:
		MeshKit.sphere(self, 0.45, Vector3(-10.0 + i * 1.2, 0.45, 26.0), m_fabric, -1.0, 8)
	# سبد حصیری
	for i in 3:
		MeshKit.cylinder(self, 0.35, 0.45, 0.5, Vector3(40.0 + i * 1.2, 0.25, 26.0), m_rope, Vector3.ZERO, 8)
	# چرخ‌دستی
	MeshKit.box(self, Vector3(1.6, 0.2, 1.0), Vector3(-20.0, 0.6, 26.0), m_wood_dark)
	MeshKit.cylinder(self, 0.3, 0.3, 0.15, Vector3(-20.8, 0.3, 26.0), m_metal, Vector3(0.0, 0.0, PI * 0.5), 8)
	MeshKit.cylinder(self, 0.3, 0.3, 0.15, Vector3(-19.2, 0.3, 26.0), m_metal, Vector3(0.0, 0.0, PI * 0.5), 8)
	# تخته بارگیری
	MeshKit.box(self, Vector3(3.0, 0.12, 1.0), Vector3(-15.0, 1.0, 20.0), m_wood)

	# کشتی‌سازی
	MeshKit.box(self, Vector3(0.1, 0.6, 0.1), Vector3(-75.0, 1.0, 40.0), m_metal) # تبر دسته
	MeshKit.box(self, Vector3(0.4, 0.5, 0.15), Vector3(-75.0, 1.3, 40.0), m_metal) # تبر تیغه
	MeshKit.cylinder(self, 0.05, 0.05, 1.0, Vector3(-73.0, 1.0, 40.0), m_wood_dark, Vector3(0.0, 0.0, PI * 0.5), 6) # اره
	MeshKit.box(self, Vector3(0.5, 0.15, 0.1), Vector3(-72.5, 1.0, 40.0), m_metal)
	MeshKit.cylinder(self, 0.08, 0.12, 0.5, Vector3(-70.0, 1.0, 40.0), m_wood, Vector3.ZERO, 6) # چکش
	MeshKit.box(self, Vector3(0.25, 0.1, 0.4), Vector3(-70.0, 1.3, 40.0), m_metal)
	# قالب چوبی
	MeshKit.box(self, Vector3(3.0, 0.8, 1.2), Vector3(-65.0, 0.4, 40.0), m_wood)
	# پارچه بادبان نیمه‌دوخته
	MeshKit.box(self, Vector3(2.5, 0.05, 1.8), Vector3(-60.0, 0.6, 40.0), m_fabric)
	# تخته خم‌شده
	MeshKit.box(self, Vector3(2.0, 0.08, 0.6), Vector3(-55.0, 0.4, 40.0), m_wood)
	# طناب
	MeshKit.cylinder(self, 0.06, 0.06, 4.0, Vector3(-50.0, 0.6, 40.0), m_rope, Vector3(0.0, 0.0, PI * 0.5), 6)

	# گیاه و محیط: نخل
	for i in 3:
		var px := -85.0 + i * 40.0
		MeshKit.cylinder(self, 0.25, 0.35, 6.0, Vector3(px, 3.0, 55.0), m_palm_trunk, Vector3.ZERO, 8)
		for j in 5:
			MeshKit.box(self, Vector3(1.6, 0.1, 0.5), Vector3(px + cos(j * 1.2) * 1.2, 6.2, 55.0 + sin(j * 1.2) * 1.2), m_palm_leaf, Vector3(0.0, j * 1.2, 0.3))
	# بوته ساحلی
	for i in 5:
		MeshKit.sphere(self, 0.5, Vector3(-90.0 + i * 45.0, 0.5, 60.0), m_palm_leaf, -1.0, 6)

	_build_harbor_life(m_wood, m_wood_dark, m_fabric, m_rope, m_metal)

	# MultiMesh برای سنگ‌های پراکنده
	var stone_mesh := BoxMesh.new()
	stone_mesh.size = Vector3(0.6, 0.4, 0.6)
	var mm_stones := MultiMesh.new()
	mm_stones.transform_format = MultiMesh.TRANSFORM_3D
	mm_stones.instance_count = 12
	mm_stones.mesh = stone_mesh
	var mmi_stones := MultiMeshInstance3D.new()
	mmi_stones.multimesh = mm_stones
	mmi_stones.material_override = m_stone
	add_child(mmi_stones)
	for i in 12:
		var x := -90.0 + (i % 6) * 30.0
		var z := 10.0 + int(i / 6) * 50.0
		mm_stones.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 0.2, z)))

func _harbor_quality_level() -> int:
	if _quality != null:
		return int(_quality.level)
	return 1

func _make_worker(path: Array, color: Color, head_color: Color, speed: float, start_index: int = 0) -> Dictionary:
	var root := Node3D.new()
	root.name = "Worker"
	add_child(root)
	var body := MeshKit.cylinder(root, 0.22, 0.28, 1.15, Vector3(0.0, 0.58, 0.0), MeshKit.material(color, 0.85), Vector3.ZERO, 8)
	MeshKit.sphere(root, 0.22, Vector3(0.0, 1.32, 0.0), MeshKit.material(head_color, 0.85), -1.0, 8)
	root.position = path[start_index % path.size()]
	var w := {
		"node": root,
		"path": path.duplicate(),
		"route": path.duplicate(),
		"waypoints": path.duplicate(),
		"points": path.duplicate(),
		"trajectory": path.duplicate(),
		"path_index": start_index % path.size(),
		"progress": 0.0,
		"speed": speed,
		"phase": randf() * TAU,
		"base": path[start_index % path.size()],
		"t": float(start_index) * 0.7,
	}
	_workers.append(w)
	return w

func _build_harbor_life(m_wood: Material, m_wood_dark: Material, m_fabric: Material, m_rope: Material, m_metal: Material) -> void:
	_harbor_life_root = Node3D.new()
	_harbor_life_root.name = "HarborLife"
	add_child(_harbor_life_root)
	var low := _harbor_quality_level() <= 0
	# مسیرهای جدا و نامتقارن برای شش آدم
	var p_carrier_a := [Vector3(-24.0, 0.0, 23.0), Vector3(-18.0, 0.0, 22.0), Vector3(-12.0, 0.0, 21.0), Vector3(-18.0, 0.0, 22.0)]
	var p_carrier_b := [Vector3(-22.0, 0.0, 25.0), Vector3(-16.0, 0.0, 24.0), Vector3(-10.0, 0.0, 23.0), Vector3(-16.0, 0.0, 24.0)]
	var p_sailor := [Vector3(-60.0, 0.0, 29.0), Vector3(-59.0, 0.0, 31.0), Vector3(-61.0, 0.0, 32.0), Vector3(-62.0, 0.0, 30.0)]
	var p_repair := [Vector3(-34.0, 0.0, 8.0), Vector3(-33.0, 0.0, 9.5), Vector3(-35.0, 0.0, 10.5), Vector3(-36.0, 0.0, 9.0)]
	var p_cart := [Vector3(-20.0, 0.0, 26.0), Vector3(0.0, 0.0, 26.0), Vector3(20.0, 0.0, 26.0), Vector3(0.0, 0.0, 26.0)]
	var p_guard := [Vector3(-82.0, 26.0, 20.0), Vector3(-80.0, 26.0, 22.0), Vector3(-82.0, 26.0, 24.0), Vector3(-84.0, 26.0, 22.0)]
	_make_worker(p_carrier_a, Color(0.55, 0.40, 0.25), Color(0.72, 0.52, 0.38), 0.7, 0)
	_make_worker(p_carrier_b, Color(0.45, 0.35, 0.22), Color(0.70, 0.50, 0.36), 0.7, 1)
	_make_worker(p_sailor, Color(0.25, 0.35, 0.55), Color(0.72, 0.52, 0.38), 0.45, 0)
	if not low:
		_make_worker(p_repair, Color(0.50, 0.45, 0.30), Color(0.72, 0.52, 0.38), 0.35, 0)
		_make_worker(p_cart, Color(0.35, 0.30, 0.22), Color(0.72, 0.52, 0.38), 0.8, 0)
		_make_worker(p_guard, Color(0.30, 0.30, 0.35), Color(0.72, 0.52, 0.38), 0.5, 0)
	# صندوق در دست کارگران: یک مش ساده روی کارگر اول
	var carrier_node: Node3D = _workers[0]["node"]
	MeshKit.box(carrier_node, Vector3(0.7, 0.45, 0.55), Vector3(0.0, 0.05, 0.45), m_wood)
	# نگهبان روی برج
	MeshKit.cylinder(self, 0.25, 0.35, 1.2, Vector3(-82.0, 26.0, 22.0), MeshKit.material(Color(0.30, 0.30, 0.35), 0.9), Vector3.ZERO, 8)
	MeshKit.sphere(self, 0.25, Vector3(-82.0, 27.0, 22.0), MeshKit.material(Color(0.72, 0.52, 0.38), 0.85), -1.0, 8)

	# پرچم روی ساختمان
	var flag := MeshKit.box(_harbor_life_root, Vector3(1.6, 0.05, 1.0), Vector3(-70.0, 12.0, 52.0), m_fabric, Vector3(0.0, 0.0, 0.15))
	_harbor_life_nodes.append(flag)
	# تور آویزان
	var net := MeshKit.box(_harbor_life_root, Vector3(2.0, 0.05, 1.4), Vector3(45.0, 4.0, 20.0), m_rope, Vector3(0.3, 0.0, 0.0))
	_harbor_life_nodes.append(net)
	# قایق کوچک روی آب
	var boat := MeshKit.box(_harbor_life_root, Vector3(2.4, 0.35, 1.0), Vector3(80.0, 0.2, 5.0), m_wood_dark)
	_harbor_life_nodes.append(boat)
	# دود ملایم از دودکش
	var smoke := MeshKit.sphere(_harbor_life_root, 0.35, Vector3(-50.0, 13.0, 50.0), MeshKit.material(Color(0.85, 0.85, 0.85), 0.95, 0.0), -1.0, 6)
	_harbor_life_nodes.append(smoke)
	# مرغ‌های دریایی (اختیاری، فقط سطح بالا)
	if not low:
		var bird_mesh := BoxMesh.new()
		bird_mesh.size = Vector3(0.35, 0.08, 0.6)
		var mm_birds := MultiMesh.new()
		mm_birds.transform_format = MultiMesh.TRANSFORM_3D
		mm_birds.mesh = bird_mesh
		mm_birds.instance_count = 6
		var mmi_birds := MultiMeshInstance3D.new()
		mmi_birds.multimesh = mm_birds
		mmi_birds.material_override = MeshKit.material(Color(0.92, 0.92, 0.90), 0.9)
		_harbor_life_root.add_child(mmi_birds)
		for i in 6:
			mm_birds.set_instance_transform(i, Transform3D(Basis(), Vector3(-40.0 + i * 16.0, 8.0 + (i % 3), 15.0 + i * 8.0)))
		_harbor_life_nodes.append(mmi_birds)

func _update_worker(w: Dictionary, delta: float) -> void:
	var node: Node3D = w["node"]
	if not is_instance_valid(node):
		return
	var path: Array = w["path"]
	if path.is_empty():
		return
	var idx := int(w["path_index"])
	var target: Vector3 = path[idx]
	var pos := node.position
	var dx := target.x - pos.x
	var dz := target.z - pos.z
	var dist := sqrt(dx * dx + dz * dz)
	var step := float(w["speed"]) * delta
	if dist <= step or dist < 0.001:
		pos.x = target.x
		pos.z = target.z
		w["path_index"] = (idx + 1) % path.size()
	else:
		pos.x += dx / dist * step
		pos.z += dz / dist * step
	pos.y = target.y + abs(sin(_life_time * 4.0 + float(w["phase"]))) * 0.04
	node.position = pos
	if dist > 0.01:
		node.rotation.y = atan2(dx, dz)

func _update_harbor_life(delta: float) -> void:
	if _harbor_life_root == null or not is_instance_valid(_harbor_life_root):
		return
	for n in _harbor_life_nodes:
		if not is_instance_valid(n):
			continue
		if n is MeshInstance3D:
			# تکان ملایم پرچم/تور/قایق/دود
			var t := _life_time
			n.rotation.z = sin(t * 1.3) * 0.08
			n.position.y += sin(t * 0.9) * 0.002
	# قایق روی آب
	# (موقعیت قایق در لیست سوم است)

func _batch_port_static() -> void:
	var worker_roots: Array = []
	for w in _workers:
		worker_roots.append(w["node"])
	var excluded := func(n: Node) -> bool:
		if n.name == "Water":
			return true
		for r in _moored_views:
			if _is_descendant(n, r):
				return true
		for r in worker_roots:
			if _is_descendant(n, r):
				return true
		if _harbor_life_root != null and _is_descendant(n, _harbor_life_root):
			return true
		return false
	var batcher := MeshBatcher.new()
	batcher.batch_subtree(self, self, excluded)

func _is_descendant(n: Node, root: Node) -> bool:
	var p := n
	while p != null:
		if p == root:
			return true
		p = p.get_parent()
	return false

func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.fov = 55.0
	_camera.near = 0.5
	_camera.far = 800.0
	add_child(_camera)
	_camera.position = Vector3(6.0, 23.0, 104.0)
	_camera.look_at(Vector3(0.0, 3.0, 26.0), Vector3.UP)
	_camera.current = true


func apply_quality(q = null) -> void:
	if q != null:
		_quality = q
	if _quality == null:
		_quality = QualityManager.new()
		_quality.load_settings()
	if _env != null and _sun != null:
		_quality.apply_to_environment(_env, _sun)
	_quality.apply_to_viewport(get_viewport())
	if _water_mat != null:
		_quality.apply_water(_water_mat)

static func _make_cloud_texture() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.frequency = 0.0035
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	return tex
