extends Node3D
## صحنه سه‌بعدی بندر: آب، اسکله، ساختمان‌های ساحلی، فانوس دریایی و کشتی‌های پهلوگرفته.
## همه چیز با مش‌های ساده پروسیجرال ساخته می‌شود.

const SHIP_SCENE := preload("res://scenes/ships/Ship.tscn")

var _time := 0.0
var _camera: Camera3D = null
var _water_mat: ShaderMaterial = null
var _env: Environment = null
var _quality: QualityManager = null
var _sun: DirectionalLight3D = null
var _audio = null


func _ready() -> void:
	_build_environment()
	_build_water()
	_build_harbor()
	_build_camera()
	_audio = load("res://scripts/audio/audio_manager.gd").new()
	add_child(_audio)
	_audio.start_ambient("clear")
	_audio.start_music("port")


func _process(delta: float) -> void:
	_time += delta
	if _camera != null:
		_camera.position = Vector3(sin(_time * 0.06) * 24.0 + 6.0, 23.0, 104.0)
		_camera.look_at(Vector3(0.0, 3.0, 26.0), Vector3.UP)


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.22, 0.47, 0.74)
	sm.sky_horizon_color = Color(0.76, 0.84, 0.90)
	sm.ground_bottom_color = Color(0.10, 0.20, 0.26)
	sm.ground_horizon_color = Color(0.76, 0.84, 0.90)
	sm.sun_angle_max = 18.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)
	_sun = DirectionalLight3D.new()
	var sun := _sun
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.shadow_enabled = true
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
	var m_sand := MeshKit.pbr_material("res://assets/textures/pbr/stone_diff.jpg", "res://assets/textures/pbr/stone_nor.jpg", "res://assets/textures/pbr/stone_rough.jpg", "", "res://assets/textures/pbr/stone_ao.jpg", Color(0.80, 0.72, 0.55), 1.0, 0.0, Vector3(4, 4, 1))
	var m_wood := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", Color(0.50, 0.36, 0.22), 1.0, 0.0, Vector3(2, 2, 1))
	var m_wood_dark := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", Color(0.36, 0.25, 0.15), 1.0, 0.0, Vector3(2, 2, 1))
	var m_wall := MeshKit.pbr_material("res://assets/textures/pbr/stone_diff.jpg", "res://assets/textures/pbr/stone_nor.jpg", "res://assets/textures/pbr/stone_rough.jpg", "", "res://assets/textures/pbr/stone_ao.jpg", Color(0.90, 0.85, 0.74), 1.0, 0.0, Vector3(2, 2, 1))
	var m_wall2 := MeshKit.pbr_material("res://assets/textures/pbr/stone_diff.jpg", "res://assets/textures/pbr/stone_nor.jpg", "res://assets/textures/pbr/stone_rough.jpg", "", "res://assets/textures/pbr/stone_ao.jpg", Color(0.82, 0.70, 0.52), 1.0, 0.0, Vector3(2, 2, 1))
	var m_roof := MeshKit.material(Color(0.66, 0.32, 0.22), 0.90)
	var m_roof2 := MeshKit.material(Color(0.35, 0.45, 0.52), 0.90)
	var m_stone := MeshKit.pbr_material("res://assets/textures/pbr/stone_diff.jpg", "res://assets/textures/pbr/stone_nor.jpg", "res://assets/textures/pbr/stone_rough.jpg", "", "res://assets/textures/pbr/stone_ao.jpg", Color(0.72, 0.70, 0.64), 1.0, 0.0, Vector3(2, 2, 1))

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
