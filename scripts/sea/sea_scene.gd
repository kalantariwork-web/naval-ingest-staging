extends "res://scripts/sea/sea_fx_base.gd"
var settlement: Dictionary = {}
var _camera: Camera3D = null
var _env: WorldEnvironment = null
var _sun: DirectionalLight3D = null
var _water_mat: ShaderMaterial = null
var _current_weather := ""
var _result_sent := false
var _cam_ready := false
var _cam_orbit := CameraOrbit.new()
var _cam_look := Vector3.ZERO
var _cam_touch_index := -1
var _cam_mouse_button := 0
var _last_touch_msec := -100000
var _time := 0.0
var _clouds: Array = []
func setup(p_session: VoyageSession) -> void:
	session = p_session
	_fx_rng.seed = 12345
	_build_environment()
	_build_water()
	_build_route()
	_build_clouds()
	_build_ships()
	_build_fx()
	_build_camera()
	_apply_weather_visuals(session.weather.weather_key, true)
	session.shot_fired.connect(_on_shot_fired)
func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_curve = 0.14
	sm.ground_curve = 0.08
	sm.sun_angle_max = 24.0
	sm.sun_curve = 0.12
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.0004
	_env = WorldEnvironment.new()
	_env.name = "WorldEnvironment"
	_env.environment = env
	add_child(_env)
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-48.0, -40.0, 0.0)
	_sun.shadow_enabled = true
	add_child(_sun)
	var fill := DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.rotation_degrees = Vector3(-25.0, 140.0, 0.0)
	fill.light_energy = 0.22
	fill.light_color = Color(0.70, 0.82, 0.95)
	fill.shadow_enabled = false
	add_child(fill)
func _build_water() -> void:
	var water := WaterPlane.create(session.weather.weather_key, session.weather.wind_strength, 3200.0)
	_water_mat = water.material_override as ShaderMaterial
	add_child(water)
func _build_route() -> void:
	var m_stone := MeshKit.material(Color(0.50, 0.49, 0.45), 0.95)
	var m_stone_dark := MeshKit.material(Color(0.36, 0.35, 0.33), 0.95)
	var m_red := MeshKit.material(Color(0.75, 0.22, 0.18), 0.80)
	var m_green := MeshKit.material(Color(0.20, 0.60, 0.35), 0.80)
	var m_wood := MeshKit.material(Color(0.48, 0.35, 0.22), 0.95)
	var m_wood_dark := MeshKit.material(Color(0.33, 0.24, 0.15), 0.95)
	var m_sand := MeshKit.material(Color(0.82, 0.74, 0.56), 1.0)
	var m_sand_wet := MeshKit.material(Color(0.70, 0.62, 0.46), 1.0)
	var m_grass := MeshKit.material(Color(0.30, 0.44, 0.22), 0.95)
	var m_wall := MeshKit.material(Color(0.88, 0.83, 0.72), 0.95)
	var m_roof := MeshKit.material(Color(0.64, 0.30, 0.21), 0.90)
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
	var m_rock := MeshKit.material(Color(0.42, 0.40, 0.37), 0.98)
	var m_rock_dark := MeshKit.material(Color(0.30, 0.29, 0.28), 0.98)
	var m_snow := MeshKit.material(Color(0.92, 0.94, 0.96), 0.85)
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
	mesh.radial_segments = 10
	mesh.rings = 4
	var clusters := [
		Vector3(-380.0, 150.0, -620.0), Vector3(420.0, 165.0, -540.0), Vector3(-620.0, 140.0, 180.0),
		Vector3(680.0, 158.0, 260.0), Vector3(-120.0, 175.0, 760.0), Vector3(340.0, 150.0, 880.0),
	]
	for c in clusters:
		var node := Node3D.new()
		node.name = "Cloud"
		add_child(node)
		node.position = c
		var s := 34.0
		for i in 4:
			var puff := MeshInstance3D.new()
			puff.mesh = mesh
			puff.material_override = mat
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			puff.position = Vector3((i - 1.5) * s * 0.9, sin(float(i) * 1.8) * 5.0, float(i % 2) * s * 0.4)
			puff.scale = Vector3(s * (1.0 + 0.2 * float(i % 2)), s * 0.42, s * 0.8)
			node.add_child(puff)
		_clouds.append({"node": node, "speed": 1.2 + 0.4 * float(_clouds.size() % 3)})
func _build_ships() -> void:
	_player_view = SHIP_SCENE.instantiate()
	add_child(_player_view)
	_player_view.setup(session.player)
	for e in session.enemies:
		var v = SHIP_SCENE.instantiate()
		add_child(v)
		v.setup(e)
		_enemy_views.append(v)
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
	var top := Color(0.16, 0.42, 0.76)
	var horizon := Color(0.76, 0.85, 0.92)
	var ground := Color(0.10, 0.24, 0.32)
	var sun_energy := 1.20
	var sun_color := Color(1.0, 0.94, 0.82)
	var fog_density := 0.0004
	var fog_color := Color(0.72, 0.82, 0.90)
	var ambient := 0.95
	match key:
		"cloudy":
			top = Color(0.34, 0.44, 0.54)
			horizon = Color(0.70, 0.75, 0.80)
			sun_energy = 0.78
			sun_color = Color(0.92, 0.93, 0.95)
			fog_density = 0.0008
			fog_color = Color(0.70, 0.75, 0.80)
			ambient = 0.88
		"fog":
			top = Color(0.62, 0.67, 0.70)
			horizon = Color(0.74, 0.77, 0.78)
			sun_energy = 0.50
			sun_color = Color(0.90, 0.92, 0.92)
			fog_density = 0.0055
			fog_color = Color(0.76, 0.79, 0.80)
			ambient = 0.82
		"storm":
			top = Color(0.10, 0.13, 0.17)
			horizon = Color(0.26, 0.30, 0.34)
			sun_energy = 0.40
			sun_color = Color(0.75, 0.80, 0.88)
			fog_density = 0.0030
			fog_color = Color(0.26, 0.30, 0.34)
			ambient = 0.62
	sm.sky_top_color = top
	sm.sky_horizon_color = horizon
	sm.ground_horizon_color = horizon
	sm.ground_bottom_color = ground
	_sun.light_energy = sun_energy
	_sun.light_color = sun_color
	_sun.shadow_enabled = key == "clear" or key == "cloudy"
	env.fog_light_color = fog_color
	env.fog_density = fog_density
	env.ambient_light_energy = ambient
	WaterPlane.apply_weather(_water_mat, key, session.weather.wind_strength)
func _process(delta: float) -> void:
	if session == null:
		return
	_time += delta
	if not session.finished:
		session.update(delta)
	_apply_weather_visuals(session.weather.weather_key)
	_update_projectiles(delta)
	_update_effects(delta)
	_update_clouds(delta)
	_update_camera(delta, false)
func _update_clouds(delta: float) -> void:
	for c in _clouds:
		var node: Node3D = c["node"]
		node.position.x += float(c["speed"]) * delta
		if node.position.x > 900.0:
			node.position.x = -900.0
func _camera_base() -> Dictionary:
	var sim: ShipSim = session.player
	var slen: float = float(_player_view.ship_length())
	var fwd := Vector3(cos(sim.heading), 0.0, sin(sim.heading))
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	var dist := 24.0 + slen * 0.68
	var height := 13.0 + slen * 0.48
	var side := 5.0 + slen * 0.12
	var base_h := -fwd * dist + right * side
	var horiz := Vector2(base_h.x, base_h.z).length()
	return {
		"fwd": fwd, "offset": base_h + Vector3(0.0, height, 0.0), "height": height,
		"horiz": horiz, "elevation": atan2(height, horiz), "radius": sqrt(horiz * horiz + height * height),
		"azimuth": atan2(base_h.z, base_h.x), "ahead": 18.0 + slen * 1.1,
	}
func orbit_camera(dx: float, dy: float) -> void:
	if _player_view == null or session == null:
		return
	_cam_orbit.orbit(dx, dy, float(_camera_base()["elevation"]))
func reset_camera() -> void:
	_cam_orbit.reset()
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
	var elev := _cam_orbit.elevation(float(base["elevation"]))
	var az := float(base["azimuth"]) + _cam_orbit.yaw_offset
	var radius: float = float(base["radius"])
	var horiz_r := radius * cos(elev)
	var want := p + Vector3(cos(az) * horiz_r, radius * sin(elev), sin(az) * horiz_r)
	var cam_fwd := Vector3(-cos(az), 0.0, -sin(az))
	var look_want := Vector3(sim.pos.x, 0.0, sim.pos.y) + cam_fwd * float(base["ahead"]) + Vector3(0.0, 0.4, 0.0)
	if snap or not _cam_ready:
		_camera.position = want
		_cam_look = look_want
		_cam_ready = true
	else:
		var k := clampf(delta * 3.0, 0.0, 1.0)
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