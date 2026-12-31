extends "res://scripts/sea/sea_fx_base.gd"
const MaterialLibrary = preload("res://scripts/graphics/material_library.gd")
const MeshBatcher = preload("res://scripts/core/mesh_batcher.gd")
var settlement: Dictionary = {}
var _boarding_soldiers: Array = []
var _boarding_active := false
var _boarding_timer := 0.0
var _boarding_duration := 1.4
var _boarding_captured := false
var _boarding_attacker_start := Vector3.ZERO
var _boarding_defender_pos := Vector3.ZERO
var _boarding_attacker_fwd := Vector3.FORWARD
var _boarding_defender_fwd := Vector3.FORWARD
var _boarding_hook: Node3D = null
var _boarding_rope: MeshInstance3D = null
var _camera: Camera3D = null
var _env: WorldEnvironment = null
var _between_overlay: Control = null
var _sun: DirectionalLight3D = null
var _lantern_light: OmniLight3D = null
var _water_mat: ShaderMaterial = null
var _current_weather := ""
var _result_sent := false
var _cam_ready := false
var _cam_orbit := CameraOrbit.new()
var _cam_look := Vector3.ZERO
var _cam_touch_index := -1
var _cam_mouse_button := 0
var _cam_zoom := 1.0
var _pinch_touch_index := -1
var _pinch_start_dist := 0.0
var _pinch_start_zoom := 1.0
var _cam_user_orbited := false
var _cam_reset_timer := 0.0
var _cam_locked := false
var _cam_locked_enemy_id := ""
var _cinematic_ram_timer := 0.0
var _cinematic_ram_pos := Vector3.ZERO
var _cinematic_ram_attacker := ""
var _cinematic_ram_defender := ""
var _touch_positions: Dictionary = {}
var _pinch_active := false
var _last_touch_msec := -100000
var _time := 0.0
var _clouds: Array = []
var _lightning_timer := 0.0
var _lightning_flash := 0.0
var _wake_timer := 0.0
var _balloon_visuals: Array = []
var _quality: QualityManager = null
var _last_quality_level: int = -1
var _perf_timer := 0.0
var _perf_fps := 0.0
var _perf_draw_calls := 0
var _perf_mesh_count := 0
func setup(p_session: VoyageSession) -> void:
	session = p_session
	_fx_rng.seed = 12345
	_build_environment()
	_build_water()
	_build_route()
	_build_clouds()
	_build_ships()
	_batch_sea_static()
	print("[Naval] Harbor materials: %d built, %d textures loaded" % [MaterialLibrary.harbor_material_count(), MaterialLibrary.harbor_texture_count()])
	_build_fx()
	_build_camera()
	_apply_weather_visuals(session.weather.weather_key, true)
	session.shot_fired.connect(_on_shot_fired)
	if session.has_signal("balloon_attack_started"):
		session.balloon_attack_started.connect(_on_balloon_attack_started)
	if session.has_signal("ram_collision"):
		session.ram_collision.connect(_on_ram_collision)
	if session.has_signal("fire_ship_contact"):
		session.fire_ship_contact.connect(_on_fire_ship_contact)
	_audio = load("res://scripts/audio/audio_manager.gd").new()
	add_child(_audio)
	_audio.start_ambient(session.weather.weather_key)
	_audio.start_music("battle")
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
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.0004
	env.fog_depth_begin = 40.0
	env.fog_depth_end = 400.0
	env.fog_light_color = Color(0.72, 0.82, 0.92)
	_env = WorldEnvironment.new()
	_env.name = "WorldEnvironment"
	_env.environment = env
	add_child(_env)
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-32.0, -40.0, 0.0)
	_sun.shadow_enabled = true
	_sun.shadow_bias = 0.02
	_sun.shadow_normal_bias = 0.8
	_sun.light_angular_distance = 0.5
	add_child(_sun)
	var fill := DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.rotation_degrees = Vector3(-25.0, 140.0, 0.0)
	fill.light_energy = 0.22
	fill.light_color = Color(0.70, 0.82, 0.95)
	fill.shadow_enabled = false
	add_child(fill)
	# اعمال سطح کیفیت ذخیره‌شده (سایه، نور، مه، AA)
	_quality = QualityManager.new()
	_quality.apply_to_environment(env, _sun)
	_quality.apply_to_viewport(get_viewport())
	_last_quality_level = _quality.level
func _build_water() -> void:
	var water := WaterPlane.create(session.weather.weather_key, session.weather.wind_strength, 3200.0)
	_water_mat = water.material_override as ShaderMaterial
	if _quality == null:
		_quality = QualityManager.new()
	_quality.apply_water(_water_mat)
	add_child(water)


func apply_quality(q = null) -> void:
	if q != null:
		_quality = q
	if _quality == null:
		_quality = QualityManager.new()
		_quality.load_settings()
	if _env != null and _env.environment != null:
		_quality.apply_to_environment(_env.environment, _sun)
	_quality.apply_to_viewport(get_viewport())
	if _water_mat != null:
		_quality.apply_water(_water_mat)
	_last_quality_level = _quality.current_level
func _build_route() -> void:
	var m_stone := MaterialLibrary.get_material("coral_a", Color(0.50, 0.49, 0.45), Vector3(2, 2, 1))
	var m_stone_dark := MaterialLibrary.get_material("limestone_b", Color(0.36, 0.35, 0.33), Vector3(2, 2, 1))
	var m_red := MeshKit.material(Color(0.75, 0.22, 0.18), 0.80)
	var m_green := MeshKit.material(Color(0.20, 0.60, 0.35), 0.80)
	var m_wood := MaterialLibrary.get_material("wood_sea_a", Color(0.48, 0.35, 0.22), Vector3(2, 2, 1))
	var m_wood_dark := MaterialLibrary.get_material("wood_sea_b", Color(0.33, 0.24, 0.15), Vector3(2, 2, 1))
	var m_sand := MaterialLibrary.get_material("salt_a", Color(0.82, 0.74, 0.56), Vector3(3, 3, 1))
	var m_sand_wet := MaterialLibrary.get_material("coral_a", Color(0.70, 0.62, 0.46), Vector3(3, 3, 1))
	var m_grass := MaterialLibrary.get_material("fabric_a", Color(0.30, 0.44, 0.22), Vector3(3, 3, 1))
	var m_wall := MaterialLibrary.get_material("limestone_a", Color(0.88, 0.83, 0.72), Vector3(2, 2, 1))
	var m_roof := MaterialLibrary.get_material("wood_sea_c", Color(0.64, 0.30, 0.21), Vector3(2, 2, 1))
	var m_lantern := MeshKit.emissive_material(Color(1.0, 0.82, 0.42), 1.8)
	var t := session.turnaround
	var land := WorldLayout.HARBOR_LAND_CENTER
	MeshKit.box(self, WorldLayout.HARBOR_LAND_SIZE, Vector3(land.x, 0.0, land.y), m_sand)
	MeshKit.box(self, Vector3(WorldLayout.HARBOR_LAND_SIZE.x, 0.4, 34.0), Vector3(land.x, 2.4, land.y + 30.0), m_grass)
	MeshKit.box(self, WorldLayout.DOCK_SIZE, Vector3(WorldLayout.DOCK_CENTER.x, 1.55, WorldLayout.DOCK_CENTER.y), m_wood)
	for po in WorldLayout.DOCK_POST_OFFSETS:
		MeshKit.cylinder(self, 0.42, 0.50, 5.0, Vector3(WorldLayout.DOCK_CENTER.x + float((po as Vector2).x), -0.5, WorldLayout.DOCK_CENTER.y + float((po as Vector2).y)), m_wood_dark, Vector3.ZERO, 8)
	MeshKit.box(self, Vector3(12.0, 6.0, 9.0), Vector3(-46.0, 5.4, 8.0), m_wall)
	MeshKit.prism(self, Vector3(9.8, 3.0, 13.0), Vector3(-46.0, 9.9, 8.0), m_roof, Vector3(0.0, PI * 0.5, 0.0))
	MeshKit.cylinder(self, 1.8, 2.8, 20.0, Vector3(-58.0, 12.5, -18.0), m_stone, Vector3.ZERO, 10)
	MeshKit.cylinder(self, 2.0, 2.4, 3.0, Vector3(-58.0, 24.0, -18.0), m_roof, Vector3.ZERO, 10)
	MeshKit.sphere(self, 1.3, Vector3(-58.0, 25.7, -18.0), m_lantern, -1.0, 8)
	MeshKit.cylinder(self, 0.0, 2.1, 2.4, Vector3(-58.0, 27.9, -18.0), m_roof, Vector3.ZERO, 10)
	_lantern_light = OmniLight3D.new()
	_lantern_light.name = "LanternLight"
	_lantern_light.position = Vector3(-58.0, 26.0, -18.0)
	_lantern_light.light_color = Color(1.0, 0.82, 0.42)
	_lantern_light.light_energy = 2.5
	_lantern_light.omni_range = 40.0
	_lantern_light.shadow_enabled = false
	add_child(_lantern_light)
	var m_rock := MaterialLibrary.get_material("limestone_c", Color(0.42, 0.40, 0.37), Vector3(2, 2, 1))
	var m_rock_dark := MaterialLibrary.get_material("limestone_b", Color(0.30, 0.29, 0.28), Vector3(2, 2, 1))
	var m_snow := MaterialLibrary.get_material("salt_a", Color(0.92, 0.94, 0.96), Vector3(2, 2, 1))
	for m in WorldLayout.mountain_list(t):
		var mp: Vector2 = m["pos"]
		var mr: float = float(m["radius"])
		var mh: float = float(m["height"])
		MeshKit.cylinder(self, mr * 1.08, mr * 1.16, 1.6, Vector3(mp.x, 0.2, mp.y), m_rock_dark, Vector3.ZERO, 12)
		var y0 := 0.8
		MeshKit.cylinder(self, mr * 0.62, mr, mh * 0.46, Vector3(mp.x, y0 + mh * 0.23, mp.y), m_rock, Vector3.ZERO, 10)
		MeshKit.cylinder(self, mr * 0.34, mr * 0.62, mh * 0.34, Vector3(mp.x + mr * 0.06, y0 + mh * 0.46 + mh * 0.17, mp.y - mr * 0.04), m_rock_dark, Vector3.ZERO, 9)
		MeshKit.cylinder(self, 0.0, mr * 0.34, mh * 0.24, Vector3(mp.x + mr * 0.10, y0 + mh * 0.80 + mh * 0.12, mp.y - mr * 0.06), m_rock, Vector3.ZERO, 8)
		if mh >= 60.0:
			MeshKit.cylinder(self, 0.0, mr * 0.20, mh * 0.13, Vector3(mp.x + mr * 0.10, y0 + mh * 0.93, mp.y - mr * 0.06), m_snow, Vector3.ZERO, 8)
	for s in WorldLayout.small_island_list(t):
		var sp: Vector2 = s["pos"]
		var sr: float = float(s["radius"])
		var sh: float = float(s["height"])
		MeshKit.cylinder(self, sr * 0.92, sr * 1.06, 1.0, Vector3(sp.x, 0.1, sp.y), m_sand_wet, Vector3.ZERO, 12)
		MeshKit.cylinder(self, sr * 0.68, sr * 0.92, sh, Vector3(sp.x, 0.5 + sh * 0.5 - 0.4, sp.y), m_sand, Vector3.ZERO, 12)
		MeshKit.cylinder(self, sr * 0.34, sr * 0.60, sh * 0.75, Vector3(sp.x, 0.5 + sh - 0.4 + sh * 0.30, sp.y), m_grass, Vector3.ZERO, 10)
	var ic := WorldLayout.island_center(t)
	MeshKit.cylinder(self, WorldLayout.ISLAND_BASE_RADIUS - 1.0, WorldLayout.ISLAND_BASE_RADIUS + 1.0, 1.0, Vector3(ic.x, -0.1, ic.y), m_sand_wet, Vector3.ZERO, 14)
	var body_h: float = WorldLayout.ISLAND_TOP_Y - WorldLayout.ISLAND_BOTTOM_Y
	MeshKit.cylinder(self, WorldLayout.ISLAND_TOP_RADIUS, WorldLayout.ISLAND_BASE_RADIUS - 0.6, body_h, Vector3(ic.x, WorldLayout.ISLAND_BOTTOM_Y + body_h * 0.5, ic.y), m_sand, Vector3.ZERO, 14)
	MeshKit.cylinder(self, WorldLayout.ISLAND_TOP_RADIUS - 1.5, WorldLayout.ISLAND_TOP_RADIUS, 0.18, Vector3(ic.x, WorldLayout.ISLAND_TOP_Y + 0.06, ic.y), m_grass, Vector3.ZERO, 12)
	var hc := WorldLayout.hill_center(t)
	var hill_base := WorldLayout.hill_base_y()
	MeshKit.cylinder(self, WorldLayout.HILL_TOP_RADIUS, WorldLayout.HILL_RADIUS, WorldLayout.HILL_HEIGHT, Vector3(hc.x, hill_base + WorldLayout.HILL_HEIGHT * 0.5, hc.y), m_stone, Vector3.ZERO, 9)
	MeshKit.cylinder(self, WorldLayout.HILL_TOP_RADIUS * 0.7, WorldLayout.HILL_TOP_RADIUS * 1.05, WorldLayout.HILL_HEIGHT * 0.45, Vector3(hc.x + 0.6, hill_base + WorldLayout.HILL_HEIGHT + WorldLayout.HILL_HEIGHT * 0.22 - 0.3, hc.y + 0.4), m_stone_dark, Vector3.ZERO, 7)
	var top_y := hill_base + WorldLayout.HILL_HEIGHT + WorldLayout.HILL_HEIGHT * 0.45 - 0.4
	MeshKit.cylinder(self, 0.07, 0.10, 5.0, Vector3(hc.x + 0.6, top_y + 2.4, hc.y + 0.4), m_wood_dark, Vector3.ZERO, 5)
	MeshKit.box(self, Vector3(2.2, 1.3, 0.08), Vector3(hc.x + 0.6 - 1.1, top_y + 4.2, hc.y + 0.4), m_red)
func _build_clouds() -> void:
	var mat := MeshKit.material(Color(0.96, 0.97, 0.99), 1.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 0.8
	mesh.radial_segments = 8
	mesh.rings = 3
	var clusters := [
		Vector3(-380.0, 150.0, -620.0), Vector3(420.0, 165.0, -540.0), Vector3(-620.0, 140.0, 180.0),
		Vector3(680.0, 158.0, 260.0), Vector3(-120.0, 175.0, 760.0), Vector3(340.0, 150.0, 880.0),
		Vector3(-720.0, 130.0, -300.0), Vector3(560.0, 170.0, -120.0),
	]
	var qscale := (_quality.cloud_count_scale() if _quality != null else 1.0)
	var count := int(clusters.size() * qscale)
	count = clampi(count, 3, clusters.size())
	for ci in range(count):
		var c: Vector3 = clusters[ci]
		var node := Node3D.new()
		node.name = "Cloud"
		add_child(node)
		node.position = c
		var s := 30.0 + 8.0 * float(ci % 3)
		var puff_count := 4 + (ci % 3)
		for i in puff_count:
			var puff := MeshInstance3D.new()
			puff.mesh = mesh
			puff.material_override = mat
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var px := (float(i) - float(puff_count - 1) * 0.5) * s * 0.85
			var pz := sin(float(i) * 2.1) * s * 0.5
			var py := sin(float(i) * 1.8) * 6.0
			puff.position = Vector3(px, py, pz)
			var sx := s * (0.9 + 0.25 * float(i % 2))
			var sy := s * (0.35 + 0.15 * float(i % 3))
			var sz := s * (0.7 + 0.2 * float((i + 1) % 2))
			puff.scale = Vector3(sx, sy, sz)
			node.add_child(puff)
		_clouds.append({"node": node, "speed": 1.0 + 0.3 * float(ci % 4)})
func _build_ships() -> void:
	_player_view = SHIP_SCENE.instantiate()
	add_child(_player_view)
	_player_view.setup(session.player)
	_player_view.batch_static_meshes()
	_ship_views.append(_player_view)
	for e in session.enemies:
		var v = SHIP_SCENE.instantiate()
		add_child(v)
		v.setup(e)
		v.batch_static_meshes()
		_enemy_views.append(v)
		_ship_views.append(v)
	for t in session.traders:
		var v = SHIP_SCENE.instantiate()
		add_child(v)
		v.setup(t)
		v.batch_static_meshes()
		_enemy_views.append(v)
		_ship_views.append(v)
func start_boarding_visual(attacker: ShipSim, defender: ShipSim, captured: bool) -> void:
	_clear_boarding_soldiers()
	_boarding_active = true
	_boarding_timer = 0.0
	_boarding_captured = captured
	_boarding_attacker_start = Vector3(attacker.pos.x, 1.0, attacker.pos.y)
	_boarding_defender_pos = Vector3(defender.pos.x, 1.0, defender.pos.y)
	_boarding_attacker_fwd = Vector3(cos(attacker.heading), 0.0, sin(attacker.heading))
	_boarding_defender_fwd = Vector3(cos(defender.heading), 0.0, sin(defender.heading))
	# قلاب و طناب بین دو کشتی (اتصال به تجهیز قلاب‌انداز)
	var hook_node := Node3D.new()
	hook_node.name = "GrappleHook"
	var hook_mesh := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.18
	hm.bottom_radius = 0.08
	hm.height = 1.2
	hm.radial_segments = 6
	hm.rings = 1
	hook_mesh.mesh = hm
	hook_mesh.material_override = MeshKit.material(Color(0.35, 0.30, 0.25), 0.8)
	hook_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	hook_node.add_child(hook_mesh)
	var a_pos := Vector3(attacker.pos.x, 1.2, attacker.pos.y) + _boarding_attacker_fwd * (attacker.length * 0.5)
	hook_node.position = a_pos
	add_child(hook_node)
	_boarding_hook = hook_node
	# طناب
	var rope := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 0.06
	rcyl.bottom_radius = 0.06
	rcyl.height = 1.0
	rcyl.radial_segments = 4
	rcyl.rings = 1
	rope.mesh = rcyl
	var rmat := MeshKit.material(Color(0.55, 0.45, 0.30), 1.0)
	rope.material_override = rmat
	var d_pos := Vector3(defender.pos.x, 1.2, defender.pos.y) - _boarding_defender_fwd * (defender.length * 0.5)
	var mid := (a_pos + d_pos) * 0.5
	rope.position = mid
	var dir := d_pos - a_pos
	if dir.length() > 0.01:
		rope.scale = Vector3(1.0, dir.length(), 1.0)
		rope.look_at(d_pos, Vector3.UP)
		rope.rotation_degrees.x += 90.0
	add_child(rope)
	_boarding_rope = rope
	var a_count := clampi(attacker.marines if attacker.marines > 0 else attacker.crew, 1, 8)
	var d_count := clampi(defender.marines if defender.marines > 0 else defender.crew, 1, 8)
	var mat_a := MeshKit.material(Color(0.25, 0.55, 0.90), 1.0)
	var mat_d := MeshKit.material(Color(0.90, 0.30, 0.25), 1.0)
	for i in a_count:
		var lat := (float(i) - float(a_count - 1) * 0.5) * 0.7
		var lat_vec := Vector3(-_boarding_attacker_fwd.z, 0.0, _boarding_attacker_fwd.x) * lat
		var start_pos := _boarding_attacker_start + _boarding_attacker_fwd * 2.0 + lat_vec
		var end_pos := _boarding_defender_pos + _boarding_defender_fwd * 1.2 + lat_vec * 0.5
		var node := MeshInstance3D.new()
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.22
		mesh.height = 0.85
		mesh.radial_segments = 6
		mesh.rings = 2
		node.mesh = mesh
		node.material_override = mat_a
		node.position = start_pos
		add_child(node)
		_boarding_soldiers.append({"node": node, "side": "a", "start": start_pos, "end": end_pos, "delay": float(i) * 0.06})
	for i in d_count:
		var lat := (float(i) - float(d_count - 1) * 0.5) * 0.7
		var lat_vec := Vector3(-_boarding_defender_fwd.z, 0.0, _boarding_defender_fwd.x) * lat
		var pos := _boarding_defender_pos + _boarding_defender_fwd * 1.8 + lat_vec
		var node := MeshInstance3D.new()
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.22
		mesh.height = 0.85
		mesh.radial_segments = 6
		mesh.rings = 2
		node.mesh = mesh
		node.material_override = mat_d
		node.position = pos
		add_child(node)
		_boarding_soldiers.append({"node": node, "side": "d", "start": pos, "end": pos, "delay": 0.0})


func _clear_boarding_soldiers() -> void:
	for s in _boarding_soldiers:
		var node: Node3D = s["node"]
		if is_instance_valid(node):
			node.queue_free()
	_boarding_soldiers.clear()
	if is_instance_valid(_boarding_hook):
		_boarding_hook.queue_free()
	_boarding_hook = null
	if is_instance_valid(_boarding_rope):
		_boarding_rope.queue_free()
	_boarding_rope = null


func _build_fx() -> void:
	_proj_root = Node3D.new()
	_proj_root.name = "Projectiles"
	add_child(_proj_root)
	_fx_root = Node3D.new()
	_fx_root.name = "Effects"
	add_child(_fx_root)
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 6
	sphere.rings = 3
	_proj_meshes["sphere"] = sphere
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	_proj_meshes["box"] = box
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 1.0
	cyl.radial_segments = 5
	cyl.rings = 1
	_proj_meshes["cyl"] = cyl
func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.fov = 68.0
	_camera.near = 0.3
	_camera.far = 4500.0
	add_child(_camera)
	_camera.current = true
	_cam_ready = false
	_update_camera(1.0, true)
func _apply_weather_visuals(key: String, force := false) -> void:
	if _env == null or (key == _current_weather and not force):
		return
	_current_weather = key
	var env := _env.environment
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	var top := Color(0.18, 0.46, 0.80)
	var horizon := Color(0.78, 0.86, 0.93)
	var ground := Color(0.08, 0.22, 0.30)
	var sun_energy := 1.25
	var sun_color := Color(1.0, 0.92, 0.78)
	var fog_density := 0.0004
	var fog_color := Color(0.72, 0.82, 0.90)
	var ambient := 0.95
	var cloud_alpha := 0.18
	match key:
		"cloudy":
			top = Color(0.34, 0.44, 0.54)
			horizon = Color(0.70, 0.75, 0.80)
			sun_energy = 0.78
			sun_color = Color(0.92, 0.93, 0.95)
			fog_density = 0.0008
			fog_color = Color(0.70, 0.75, 0.80)
			ambient = 0.88
			cloud_alpha = 0.55
		"fog":
			top = Color(0.62, 0.67, 0.70)
			horizon = Color(0.74, 0.77, 0.78)
			sun_energy = 0.50
			sun_color = Color(0.90, 0.92, 0.92)
			fog_density = 0.0055
			fog_color = Color(0.76, 0.79, 0.80)
			ambient = 0.82
			cloud_alpha = 0.35
		"storm":
			top = Color(0.06, 0.08, 0.12)
			horizon = Color(0.20, 0.24, 0.30)
			sun_energy = 0.30
			sun_color = Color(0.70, 0.78, 0.90)
			fog_density = 0.0040
			fog_color = Color(0.22, 0.26, 0.30)
			ambient = 0.55
			cloud_alpha = 0.90
	sm.sky_top_color = top
	sm.sky_horizon_color = horizon
	sm.ground_horizon_color = horizon
	sm.ground_bottom_color = ground
	sm.sky_cover_modulate = Color(1.0, 1.0, 1.0, cloud_alpha)
	_sun.light_energy = sun_energy
	_sun.light_color = sun_color
	_sun.shadow_enabled = key == "clear" or key == "cloudy"
	env.fog_light_color = fog_color
	env.fog_density = fog_density
	env.ambient_light_energy = ambient
	# اثر محیط مأموریت (شب، مه، تنگه) روی دید و روشنایی
	var env_key := ""
	if session != null:
		env_key = str(session.environment)
	if env_key == "night":
		sun_energy *= 0.25
		ambient *= 0.45
		fog_density = maxf(fog_density, 0.0020)
		fog_color = Color(0.12, 0.16, 0.22)
	elif env_key == "fog":
		fog_density = maxf(fog_density, 0.0060)
	elif env_key == "strait":
		fog_density = maxf(fog_density, 0.0012)
	_sun.light_energy = sun_energy
	env.fog_density = fog_density
	env.fog_light_color = fog_color
	env.ambient_light_energy = ambient
	if _lantern_light != null:
		_lantern_light.light_energy = 2.5 if env_key == "night" else 0.0
	WaterPlane.apply_weather(_water_mat, key, session.weather.wind_strength)
func _update_between_waves_overlay() -> void:
	if session == null:
		return
	if session.phase != "between_waves":
		if _between_overlay != null:
			_between_overlay.queue_free()
			_between_overlay = null
		return
	if _between_overlay != null:
		return
	_between_overlay = Control.new()
	_between_overlay.name = "BetweenWavesOverlay"
	add_child(_between_overlay)
	_between_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_between_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	v.add_child(Label.new())
	var title := v.get_child(0) as Label
	title.text = "فرصت بین موج‌ها: تعمیر و بارگیری"
	for comp in ["hull", "sail", "mast", "rudder", "deck", "weapon"]:
		var btn := Button.new()
		var cost := 0
		if session != null:
			cost = int(session.repair_cost(comp, 15.0).get("coin", 0))
		btn.text = "تعمیر %s (+15) — هزینه %d" % [comp, cost]
		btn.pressed.connect(func() -> void:
			if session != null:
				session.repair_between_waves(comp, 15.0)
		)
		v.add_child(btn)
	var reload_btn := Button.new()
	reload_btn.text = "بارگذاری سلاح‌ها"
	reload_btn.pressed.connect(func() -> void:
		if session != null:
			session.reload_weapons()
	)
	v.add_child(reload_btn)
	var skip_btn := Button.new()
	skip_btn.text = "شروع موج بعدی"
	skip_btn.pressed.connect(func() -> void:
		if session != null:
			session.wave_break_left = 0.0
	)
	v.add_child(skip_btn)

func _process(delta: float) -> void:
	if session == null:
		return
	_time += delta
	if not session.finished:
		session.update(delta)
	_apply_weather_visuals(session.weather.weather_key)
	_update_between_waves_overlay()
	_cam_reset_timer = maxf(0.0, _cam_reset_timer - delta)
	_cinematic_ram_timer = maxf(0.0, _cinematic_ram_timer - delta)
	# Auto Quality بر اساس FPS (با تأخیر داخل update_auto)
	if _quality != null:
		var _prev_lvl := _quality.level
		_quality.update_auto(delta)
		if _quality.level != _prev_lvl:
			apply_quality()
	# رعدوبرق در طوفان
	if _current_weather == "storm":
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = _fx_rng.randf_range(4.0, 9.0)
			_lightning_flash = 1.0
			if _sun != null:
				_sun.light_energy = 2.5
				_sun.light_color = Color(0.85, 0.90, 1.0)
	if _lightning_flash > 0.0:
		_lightning_flash = maxf(0.0, _lightning_flash - delta * 4.0)
		if _lightning_flash <= 0.0 and _sun != null:
			# بازگشت به مقدار طوفان
			_sun.light_energy = 0.40
			_sun.light_color = Color(0.75, 0.80, 0.88)
	_update_projectiles(delta)
	_update_effects(delta)
	_update_clouds(delta)
	_update_wake(delta)
	_update_water_uniforms()
	_update_camera(delta, false)
	_update_lod()
	_update_performance(delta)
	_update_boarding(delta)
	_update_balloons(delta)
func _update_clouds(delta: float) -> void:
	for c in _clouds:
		var node: Node3D = c["node"]
		node.position.x += float(c["speed"]) * delta
		if node.position.x > 900.0:
			node.position.x = -900.0

func _update_wake(delta: float) -> void:
	if session == null or session.player == null or not session.player.alive:
		return
	if _fx_root == null:
		return
	_wake_timer -= delta
	if _wake_timer > 0.0:
		return
	var sim: ShipSim = session.player
	var speed := sim.speed_kn
	if speed < 4.0:
		return
	_wake_timer = 0.35
	var fwd := Vector3(cos(sim.heading), 0.0, sin(sim.heading))
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var pos := Vector3(sim.pos.x, 0.05, sim.pos.y) - fwd * (sim.length * 0.5 + 2.0)
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.08
	cyl.radial_segments = 12
	cyl.rings = 1
	mesh.mesh = cyl
	var mat := MeshKit.material(Color(0.9, 0.95, 1.0, 0.5), 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = pos
	mesh.scale = Vector3(1.5, 1.0, 1.5)
	_fx_root.add_child(mesh)
	_effects.append({"node": mesh, "vel": Vector3.ZERO, "life": 2.2, "max_life": 2.2, "size": 1.5, "grow": 3.0, "gravity": 0.0, "kind": "ring"})
func _batch_sea_static() -> void:
	var excluded_roots: Array = []
	for v in _ship_views:
		excluded_roots.append(v)
	if _water_mat != null:
		pass
	var excluded := func(n: Node) -> bool:
		for r in excluded_roots:
			if _is_descendant(n, r):
				return true
		if n.name == "Water" or n.name == "Camera" or n.name == "Sun" or n.name == "FillLight" or n.name == "LanternLight":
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

func _update_water_uniforms() -> void:
	if _water_mat == null:
		return
	_water_mat.set_shader_parameter("dock_center", Vector2(WorldLayout.DOCK_CENTER.x, WorldLayout.DOCK_CENTER.y))
	var positions: Array = []
	var count := mini(_ship_views.size(), 16)
	for i in count:
		var v: Node3D = _ship_views[i]
		positions.append(Vector2(v.position.x, v.position.z))
	_water_mat.set_shader_parameter("ship_count", count)
	_water_mat.set_shader_parameter("ship_pos", positions)

func _update_boarding(delta: float) -> void:
	if not _boarding_active:
		return
	_boarding_timer += delta
	for s in _boarding_soldiers:
		var node: Node3D = s["node"]
		if not is_instance_valid(node):
			continue
		if str(s["side"]) == "a":
			var t0: float = float(s["delay"])
			var p: float = clampf((_boarding_timer - t0) / _boarding_duration, 0.0, 1.0)
			var pos: Vector3 = (s["start"] as Vector3).lerp(s["end"] as Vector3, p)
			pos.y = 1.0 + sin(p * PI) * 1.6
			node.position = pos
		else:
			node.position.y = 1.0 + sin(_boarding_timer * 4.0 + float(s.get("delay", 0.0)) * 10.0) * 0.15
	if _boarding_timer >= _boarding_duration + 0.35:
		_boarding_active = false
		if not _boarding_captured:
			_clear_boarding_soldiers()
		else:
			# سربازان باقی‌مانده روی عرشهٔ کشتی تصرف‌شده بمانند
			for s in _boarding_soldiers:
				if str(s["side"]) == "d":
					var node: Node3D = s["node"]
					if is_instance_valid(node):
						node.queue_free()
			# حذف سربازان دفاعی از آرایه
			var kept := []
			for s in _boarding_soldiers:
				if str(s["side"]) == "a":
					kept.append(s)
			_boarding_soldiers = kept


func _camera_mode_key() -> String:
	if not _balloon_visuals.is_empty():
		return "aerial"
	if session != null and session.phase == "combat":
		return "combat"
	return "travel"

func _camera_base() -> Dictionary:
	var sim: ShipSim = session.player
	var slen: float = float(_player_view.ship_length())
	var mode: Dictionary = GameData.CAMERA_MODES.get(_camera_mode_key(), GameData.CAMERA_MODES["travel"])
	var fwd := Vector3(cos(sim.heading), 0.0, sin(sim.heading))
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	var dist := (float(mode.get("distance", 24.0)) + slen * float(mode.get("distance_per_length", 0.68))) * _cam_zoom
	var height := (float(mode.get("height", 13.0)) + slen * float(mode.get("height_per_length", 0.48))) * _cam_zoom
	var side := float(mode.get("side", 5.0)) + slen * float(mode.get("side_per_length", 0.12))
	var ahead := float(mode.get("ahead", 12.0)) + slen * float(mode.get("ahead_per_length", 0.6))
	var base_h := -fwd * dist + right * side
	var horiz := Vector2(base_h.x, base_h.z).length()
	_camera.fov = float(mode.get("fov", 68.0))
	return {
		"fwd": fwd, "offset": base_h + Vector3(0.0, height, 0.0), "height": height,
		"horiz": horiz, "elevation": atan2(height, horiz), "radius": sqrt(horiz * horiz + height * height),
		"azimuth": atan2(base_h.z, base_h.x), "ahead": ahead,
	}
func orbit_camera(dx: float, dy: float) -> void:
	if _player_view == null or session == null:
		return
	_cam_user_orbited = true
	_cam_orbit.orbit(dx, dy, float(_camera_base()["elevation"]))
func reset_camera() -> void:
	_cam_orbit.reset()
	_cam_user_orbited = false
	_cam_reset_timer = 2.0
	_cam_locked = false
	_cam_locked_enemy_id = ""

func lock_camera_on_enemy(enemy = null) -> void:
	if enemy == null and session != null:
		enemy = session.player.target
	if enemy == null:
		return
	var e = enemy
	if e is String and session != null:
		e = session._ship_by_id(str(enemy))
	if e == null or not e.alive:
		return
	_cam_locked = true
	_cam_locked_enemy_id = str(e.id)
	_cam_user_orbited = false
	# زوم حفظ می‌شود؛ فقط زاویه قفل می‌شود.
	if session != null:
		session.set_aim_target(e)

func unlock_camera() -> void:
	_cam_locked = false
	_cam_locked_enemy_id = ""

func toggle_camera_lock(enemy = null) -> bool:
	if _cam_locked:
		unlock_camera()
		return false
	lock_camera_on_enemy(enemy)
	return _cam_locked

func camera_lock_enabled() -> bool:
	return _cam_locked

func is_camera_locked() -> bool:
	return _cam_locked

func get_camera_locked_enemy() -> String:
	return _cam_locked_enemy_id

func trigger_ram_cinematic(pos = null, attacker = null, defender = null) -> void:
	if pos != null:
		if pos is Vector2:
			_cinematic_ram_pos = Vector3(pos.x, 0.0, pos.y)
		else:
			_cinematic_ram_pos = pos
	elif session != null and session.player != null:
		_cinematic_ram_pos = Vector3(session.player.pos.x, 0.0, session.player.pos.y)
	_cinematic_ram_attacker = str(attacker) if attacker != null else ""
	_cinematic_ram_defender = str(defender) if defender != null else ""
	_cinematic_ram_timer = 2.5

func start_cinematic_ram(pos = null, attacker = null, defender = null) -> void:
	trigger_ram_cinematic(pos, attacker, defender)

func _on_ram_collision(info: Dictionary) -> void:
	if _audio != null:
		_audio.play_sfx("hit_wood")
	var pos = info.get("pos", null)
	trigger_ram_cinematic(pos, info.get("attacker", null), info.get("defender", null))

func _on_fire_ship_contact(info: Dictionary) -> void:
	if _audio != null:
		_audio.play_sfx("fire")
		_audio.play_sfx("explosion")
func cam_forward_angle() -> float:
	if session == null:
		return 0.0
	return session.player.heading + _cam_orbit.yaw_offset
func ship_anchor_screen() -> Vector2:
	if _camera == null or session == null or session.player == null:
		return Vector2(-1000.0, -1000.0)
	var p := Vector3(session.player.pos.x, session.player.mast_h + 3.0, session.player.pos.y)
	if _camera.is_position_behind(p):
		return Vector2(-1000.0, -1000.0)
	return _camera.unproject_position(p)
func player_in_frame(margin := 0.0) -> bool:
	if _camera == null or session == null or session.player == null:
		return false
	var sim: ShipSim = session.player
	var vp := get_viewport().get_visible_rect().size
	var fwd := Vector2(cos(sim.heading), sin(sim.heading)) * (sim.length * 0.5)
	var pts := [
		Vector3(sim.pos.x - fwd.x, 0.5, sim.pos.y - fwd.y),
		Vector3(sim.pos.x + fwd.x, 0.5, sim.pos.y + fwd.y),
		Vector3(sim.pos.x, sim.mast_h + 1.0, sim.pos.y),
	]
	for wp in pts:
		if _camera.is_position_behind(wp):
			return false
		var sp: Vector2 = _camera.unproject_position(wp)
		if sp.x < margin or sp.y < margin or sp.x > vp.x - margin or sp.y > vp.y - margin:
			return false
	return true
func _is_camera_zone(pos: Vector2) -> bool:
	var vp_w := get_viewport().get_visible_rect().size.x
	return pos.x >= vp_w * 0.5
func _unhandled_input(event: InputEvent) -> void:
	if session == null or _player_view == null or session.paused:
		return
	# ردیابی لمس‌ها برای زوم دو انگشتی
	if event is InputEventScreenTouch:
		var _st := event as InputEventScreenTouch
		if _st.pressed:
			_touch_positions[_st.index] = _st.position
		else:
			_touch_positions.erase(_st.index)
	if event is InputEventScreenDrag:
		var _sd := event as InputEventScreenDrag
		if _touch_positions.has(_sd.index):
			_touch_positions[_sd.index] = _sd.position
	if _touch_positions.size() == 2:
		var _keys := _touch_positions.keys()
		var _d := (_touch_positions[_keys[0]] as Vector2).distance_to(_touch_positions[_keys[1]] as Vector2)
		if not _pinch_active:
			_pinch_active = true
			_pinch_start_dist = _d
			_pinch_start_zoom = _cam_zoom
		elif _pinch_start_dist > 1.0:
			_cam_zoom = clampf(_pinch_start_zoom * (_pinch_start_dist / _d), 0.5, 2.0)
		return
	else:
		_pinch_active = false
	# زوم با چرخ ماوس
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_cam_zoom = clampf(_cam_zoom - 0.1, 0.5, 2.0)
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_cam_zoom = clampf(_cam_zoom + 0.1, 0.5, 2.0)
			return
	# زوم دو انگشتی روی موبایل
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _cam_touch_index != -1 and _pinch_touch_index == -1 and st.index != _cam_touch_index:
				_pinch_touch_index = st.index
				_pinch_start_zoom = _cam_zoom
				# فاصلهٔ اولیه محاسبه در اولین drag
		elif not st.pressed and st.index == _pinch_touch_index:
			_pinch_touch_index = -1
	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _pinch_touch_index != -1 and sd.index == _pinch_touch_index:
			# نیاز به موقعیت دوم: از viewport touches نمی‌توان خواند؛ تقریب با relative
			pass
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		_last_touch_msec = Time.get_ticks_msec()
		if st.pressed:
			if _cam_touch_index == -1 and _is_camera_zone(st.position):
				_cam_touch_index = st.index
				get_viewport().set_input_as_handled()
		elif st.index == _cam_touch_index:
			_cam_touch_index = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_last_touch_msec = Time.get_ticks_msec()
		if sd.index == _cam_touch_index:
			orbit_camera(sd.relative.x, sd.relative.y)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if Time.get_ticks_msec() - _last_touch_msec < 600:
			return
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				if _cam_mouse_button == 0 and _is_camera_zone(mb.position):
					_cam_mouse_button = mb.button_index
					get_viewport().set_input_as_handled()
			elif mb.button_index == _cam_mouse_button:
				_cam_mouse_button = 0
	elif event is InputEventMouseMotion:
		if _cam_mouse_button != 0 and _cam_touch_index == -1:
			var mm := event as InputEventMouseMotion
			orbit_camera(mm.relative.x, mm.relative.y)
			get_viewport().set_input_as_handled()
func aim_dir_2d() -> Vector2:
	if session == null:
		return Vector2.RIGHT
	var a := session.player.heading + _cam_orbit.yaw_offset
	return Vector2(cos(a), sin(a))
func aim_distance() -> float:
	var base := _camera_base()
	var elev := _cam_orbit.elevation(float(base["elevation"]))
	var t := clampf((elev - CameraOrbit.ELEVATION_MIN) / (CameraOrbit.ELEVATION_MAX - CameraOrbit.ELEVATION_MIN), 0.0, 1.0)
	return lerpf(520.0, 40.0, t)
func aim_point() -> Vector3:
	if session == null:
		return Vector3.ZERO
	var p: Vector2 = session.player.pos
	var d := aim_dir_2d() * aim_distance()
	return Vector3(p.x + d.x, 0.3, p.y + d.y)
func aim_at_enemy(e: ShipSim) -> void:
	if e == null or session == null or not e.alive:
		return
	var sim: ShipSim = session.player
	var to := e.pos - sim.pos
	var ang := atan2(to.y, to.x)
	_cam_orbit.yaw_offset = wrapf(ang - sim.heading, -PI, PI)
	var base := _camera_base()
	var dist := clampf(to.length(), 40.0, 520.0)
	var t := clampf((520.0 - dist) / (520.0 - 40.0), 0.0, 1.0)
	var elev := lerpf(CameraOrbit.ELEVATION_MIN, CameraOrbit.ELEVATION_MAX, t)
	_cam_orbit.pitch_offset = clampf(elev - float(base["elevation"]), CameraOrbit.ELEVATION_MIN - float(base["elevation"]), CameraOrbit.ELEVATION_MAX - float(base["elevation"]))
	session.set_aim_target(e)
func _update_aim() -> void:
	if session == null or session.player == null or not session.player.alive:
		return
	var aimed := session.aim_target(aim_dir_2d())
	if aimed != null:
		session.set_aim_target(aimed)
func _update_camera(delta: float, snap: bool) -> void:
	if _camera == null or _player_view == null:
		return
	var sim: ShipSim = session.player
	var base := _camera_base()
	var p := Vector3(sim.pos.x, 0.0, sim.pos.y)
	# قفل دوربین روی دشمن انتخاب‌شده
	if _cam_locked and session != null and session.player != null and session.player.alive:
		var _locked_e = session._ship_by_id(_cam_locked_enemy_id) if session.has_method("_ship_by_id") else null
		if _locked_e != null and _locked_e.alive:
			var _to: Vector2 = _locked_e.pos - session.player.pos
			_cam_orbit.yaw_offset = wrapf(atan2(_to.y, _to.x) - session.player.heading, -PI, PI)
		else:
			unlock_camera()
	# تنظیم خودکار زاویه در نبرد (فقط اگر بازیکن چرخانده نباشد)
	if _cam_reset_timer <= 0.0 and not _cam_user_orbited and not _cam_locked and session != null and session.player != null and session.player.alive:
		var _nearest = session.nearest_alive_enemy() if session.has_method("nearest_alive_enemy") else null
		if _nearest != null and is_instance_valid(_nearest):
			var _to: Vector2 = _nearest.pos - session.player.pos
			var _desired_yaw := wrapf(atan2(_to.y, _to.x) - session.player.heading, -PI, PI)
			_cam_orbit.yaw_offset = lerpf(_cam_orbit.yaw_offset, _desired_yaw, 0.03)
	# نمای هوایی در بمباران بالن
	var _base_elev := float(base["elevation"])
	if not _balloon_visuals.is_empty():
		_base_elev = maxf(_base_elev, 1.05)
	var elev := _cam_orbit.elevation(_base_elev)
	var az := float(base["azimuth"]) + _cam_orbit.yaw_offset
	var radius: float = float(base["radius"])
	var horiz_r := radius * cos(elev)
	var want := p + Vector3(cos(az) * horiz_r, radius * sin(elev), sin(az) * horiz_r)
	# نمای سینمایی برخورد دژکوب
	if _cinematic_ram_timer > 0.0:
		var _cp := _cinematic_ram_pos if _cinematic_ram_pos != Vector3.ZERO else p
		var _ang := az + 0.6
		want = _cp + Vector3(cos(_ang) * 18.0, 12.0, sin(_ang) * 18.0)
	# جلوگیری از ورود دوربین به داخل کشتی یا زیر آب
	if want.y < 0.8:
		want.y = 0.8
	var _min_dist := float(sim.length) * 0.5 + 6.0
	var _delta := want - p
	if _delta.length() < _min_dist and _delta.length() > 0.001:
		want = p + _delta.normalized() * _min_dist
	var cam_fwd := Vector3(-cos(az), 0.0, -sin(az))
	var look_ahead := float(base["ahead"]) * clampf(cos(elev), 0.25, 1.0)
	var look_want := Vector3(sim.pos.x, 0.0, sim.pos.y) + cam_fwd * look_ahead + Vector3(0.0, 0.8, 0.0)
	if snap or not _cam_ready:
		_camera.position = want
		_cam_look = look_want
		_cam_ready = true
	else:
		var k := clampf(delta * 8.0, 0.0, 1.0)
		_camera.position = _camera.position.lerp(want, k)
		_cam_look = _cam_look.lerp(look_want, k)
	_camera.look_at(_cam_look, Vector3.UP)
	if _shake > 0.001:
		var st := _time * 56.0
		_camera.position += Vector3(sin(st) * _shake * 0.55, cos(st * 1.3) * _shake * 0.4, sin(st * 0.7) * _shake * 0.55)
		_shake = maxf(0.0, _shake - delta * 1.9)
	_update_aim()
func confirm_voyage_end() -> void:
	if session != null and session.finished and not _result_sent:
		_result_sent = true
		voyage_finished.emit(session.result)

func _on_balloon_attack_started(info: Dictionary) -> void:
	start_balloon_visual(str(info.get("id", "")))


func start_balloon_visual(attack_id: String) -> void:
	if attack_id == "":
		return
	for v in _balloon_visuals:
		if str(v.get("id", "")) == attack_id:
			return
	var balloon := Node3D.new()
	balloon.name = "Balloon_" + attack_id
	# پوشش بالن
	var env := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 4.0
	sphere.height = 7.0
	sphere.radial_segments = 16
	sphere.rings = 8
	env.mesh = sphere
	var mat_env := MeshKit.material(Color(0.45, 0.12, 0.10), 0.9)
	env.material_override = mat_env
	env.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	balloon.add_child(env)
	# نوار روشن
	var band := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 4.1
	bs.height = 1.2
	bs.radial_segments = 16
	bs.rings = 4
	band.mesh = bs
	band.material_override = MeshKit.material(Color(0.82, 0.72, 0.55), 0.9)
	band.position = Vector3(0.0, 0.5, 0.0)
	balloon.add_child(band)
	# سبد
	var basket := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.1
	cyl.bottom_radius = 1.3
	cyl.height = 1.6
	cyl.radial_segments = 8
	cyl.rings = 1
	basket.mesh = cyl
	basket.material_override = MeshKit.material(Color(0.33, 0.22, 0.12), 0.95)
	basket.position = Vector3(0.0, -5.5, 0.0)
	balloon.add_child(basket)
	# طناب‌ها
	for i in 4:
		var rope := MeshInstance3D.new()
		var rc := CylinderMesh.new()
		rc.top_radius = 0.05
		rc.bottom_radius = 0.05
		rc.height = 4.0
		rc.radial_segments = 4
		rc.rings = 1
		rope.mesh = rc
		rope.material_override = MeshKit.material(Color(0.6, 0.5, 0.35), 1.0)
		var ang := float(i) * (PI * 0.5)
		rope.position = Vector3(cos(ang) * 1.8, -3.2, sin(ang) * 1.8)
		rope.rotation = Vector3(0.0, ang, 0.0)
		balloon.add_child(rope)
	# سایه روی آب
	var shadow := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 5.0
	sm.bottom_radius = 5.0
	sm.height = 0.05
	sm.radial_segments = 16
	sm.rings = 1
	shadow.mesh = sm
	var smat := MeshKit.material(Color(0.0, 0.0, 0.0, 0.35), 1.0)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.material_override = smat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	# موقعیت اولیه: دور از صحنه
	var start_pos := Vector3(-900.0, 90.0, -600.0)
	balloon.position = start_pos
	add_child(balloon)
	_balloon_visuals.append({"id": attack_id, "balloon": balloon, "shadow": shadow, "bombs": [], "state": "approach", "center": Vector3.ZERO, "exploded": false})


func _update_balloons(delta: float) -> void:
	if session == null:
		return
	var to_remove := []
	for v in _balloon_visuals:
		var attack_id: String = str(v.get("id", ""))
		var attack := _find_balloon_attack(attack_id)
		if attack == null:
			to_remove.append(v)
			continue
		var balloon: Node3D = v["balloon"]
		var shadow: MeshInstance3D = v["shadow"]
		var state: String = str(attack.get("state", "approach"))
		v["state"] = state
		var target_pos := Vector3.ZERO
		var target_sim = null
		if session != null:
			target_sim = session._ship_by_id(str(attack.get("target_id", "")))
		if target_sim != null:
			target_pos = Vector3(target_sim.pos.x, 0.0, target_sim.pos.y)
		if state == "approach":
			var dest := target_pos + Vector3(0.0, 90.0, 0.0)
			balloon.position = balloon.position.lerp(dest, clampf(delta * 0.6, 0.0, 1.0))
		elif state == "bombing":
			if v.get("center", Vector3.ZERO) == Vector3.ZERO:
				var c: Vector2 = attack.get("center", Vector2.ZERO)
				v["center"] = Vector3(c.x, 0.0, c.y)
			var center: Vector3 = v["center"]
			var hold := center + Vector3(0.0, 85.0, 0.0)
			balloon.position = balloon.position.lerp(hold, clampf(delta * 1.2, 0.0, 1.0))
			# بمب‌های جدید
			var bombs: Array = attack.get("bombs", [])
			var visuals: Array = v["bombs"]
			while visuals.size() < bombs.size():
				var idx := visuals.size()
				var bomb_node := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.9
				sm.height = 1.8
				sm.radial_segments = 8
				sm.rings = 4
				bomb_node.mesh = sm
				bomb_node.material_override = MeshKit.material(Color(0.15, 0.15, 0.15), 1.0)
				bomb_node.position = balloon.position
				add_child(bomb_node)
				visuals.append({"node": bomb_node, "bomb": bombs[idx], "start": balloon.position, "center": v["center"]})
			# به‌روزرسانی بمب‌ها
			for b in visuals:
				var node: MeshInstance3D = b["node"]
				if not is_instance_valid(node):
					continue
				var bomb: Dictionary = b["bomb"]
				var impact_time: float = float(bomb.get("impact_time", 0.0))
				# زمان نسبی: بمب در حال سقوط
				# تخمین پیشرفت بر اساس زمان جهانی
				var centerp: Vector3 = b["center"]
				var off: Vector2 = (bomb.get("offset", Vector2.ZERO) as Vector2)
				var target_pos_bomb := centerp + Vector3(off.x, 0.0, off.y)
				# پیشرفت سقوط: اگر impact_time گذشته، روی آب
				var nowr: float = session._balloon_real_elapsed
				var fall_time: float = float(attack.get("def", {}).get("bomb_fall_time", 1.0))
				var drop_time: float = impact_time - fall_time
				var p: float = clampf((nowr - drop_time) / maxf(0.01, fall_time), 0.0, 1.0)
				node.position = b["start"].lerp(Vector3(target_pos_bomb.x, 0.3, target_pos_bomb.z), p)
				node.scale = Vector3.ONE * (1.0 - 0.3 * p)
				if p >= 1.0 and not bool(b.get("exploded", false)):
					b["exploded"] = true
					_spawn_balloon_explosion(node.position)
					node.visible = false
		elif state == "done":
			# خروج بالن
			balloon.position = balloon.position.lerp(Vector3(900.0, 120.0, 600.0), clampf(delta * 0.5, 0.0, 1.0))
			if balloon.position.distance_to(Vector3(900.0, 120.0, 600.0)) < 50.0:
				to_remove.append(v)
		# سایه
		if is_instance_valid(shadow):
			shadow.position = Vector3(balloon.position.x, 0.05, balloon.position.z)
			var h: float = balloon.position.y
			var s: float = clampf(1.0 - (h - 20.0) / 120.0, 0.3, 1.0)
			shadow.scale = Vector3(s, 1.0, s)
	for v in to_remove:
		_remove_balloon_visual(v)
		_balloon_visuals.erase(v)


func _update_lod() -> void:
	if _camera == null:
		return
	for v in _ship_views:
		if not is_instance_valid(v):
			continue
		var d := (_camera.global_position - (v as Node3D).global_position).length()
		var level := 0
		if d > 500.0:
			level = 2
		elif d > 220.0:
			level = 1
		if v.has_method("set_lod_level"):
			v.set_lod_level(level)

func _update_performance(delta: float) -> void:
	_perf_timer -= delta
	if _perf_timer > 0.0:
		return
	_perf_timer = 1.0
	_perf_fps = Performance.get_monitor(Performance.TIME_FPS)
	_perf_draw_calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_perf_mesh_count = _count_meshes(self)

func _count_meshes(node: Node) -> int:
	var n := 0
	if node is MeshInstance3D:
		n += 1
	for c in node.get_children():
		n += _count_meshes(c)
	return n

func get_performance_stats() -> Dictionary:
	return {"fps": _perf_fps, "draw_calls": _perf_draw_calls, "mesh_count": _perf_mesh_count, "quality_level": (_quality.level if _quality != null else -1)}

func update_lod() -> void:
	_update_lod()

func measure_performance() -> Dictionary:
	return get_performance_stats()

func get_lod_stats() -> Dictionary:
	var out := {}
	for v in _ship_views:
		if is_instance_valid(v) and v.has_method("get"):
			out[str(v.name)] = int(v.get("_lod_level"))
	return out

func _find_balloon_attack(attack_id: String) -> Dictionary:
	if session == null:
		return {}
	for a in session.balloon_attacks:
		if str(a.get("id", "")) == attack_id:
			return a
	return {}


func _spawn_balloon_explosion(pos: Vector3) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 5
	var mat := MeshKit.emissive_material(Color(1.0, 0.6, 0.2), 2.0)
	var node := _acquire_effect_node(sphere, mat)
	node.position = pos
	_fx_root.add_child(node)
	# نور انفجار
	var boom_light := OmniLight3D.new()
	boom_light.position = pos + Vector3(0.0, 3.0, 0.0)
	boom_light.light_color = Color(1.0, 0.6, 0.2)
	boom_light.light_energy = 4.0
	boom_light.omni_range = 60.0
	boom_light.shadow_enabled = false
	add_child(boom_light)
	var lt := get_tree().create_timer(1.2)
	lt.timeout.connect(func():
		if is_instance_valid(boom_light):
			boom_light.queue_free()
	)
	# موج آب ساده
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 1.0
	rcyl.bottom_radius = 1.0
	rcyl.height = 0.1
	rcyl.radial_segments = 16
	rcyl.rings = 1
	var rmat := MeshKit.material(Color(0.9, 0.95, 1.0, 0.4), 1.0)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ripple := _acquire_effect_node(rcyl, rmat)
	ripple.position = Vector3(pos.x, 0.05, pos.z)
	_fx_root.add_child(ripple)
	# انیمیشن ساده با تایمر
	var t := get_tree().create_timer(1.2)
	t.timeout.connect(func():
		if is_instance_valid(node):
			_release_effect_node(node)
		if is_instance_valid(ripple):
			_release_effect_node(ripple)
	)
	# بزرگ شدن
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3(3.5, 3.5, 3.5), 0.6)
	tw.parallel().tween_property(node, "position:y", pos.y + 4.0, 0.6)
	var tw2 := create_tween()
	tw2.tween_property(ripple, "scale", Vector3(6.0, 1.0, 6.0), 0.8)


func _remove_balloon_visual(v: Dictionary) -> void:
	var balloon: Node3D = v.get("balloon", null)
	if is_instance_valid(balloon):
		balloon.queue_free()
	var shadow: Node3D = v.get("shadow", null)
	if is_instance_valid(shadow):
		shadow.queue_free()
	for b in v.get("bombs", []):
		var node: Node3D = b.get("node", null)
		if is_instance_valid(node):
			node.queue_free()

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
