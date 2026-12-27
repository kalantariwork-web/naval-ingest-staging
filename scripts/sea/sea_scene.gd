extends Node3D
## صحنه دریایی: آب با شیدر موج، آسمان و مه بر اساس آب‌وهوا، مسیر دریایی با شناورها،
## کشتی بازیکن و دشمنان، و دوربین سوم‌شخص پشت کشتی.

signal voyage_finished(result: Dictionary)

const SHIP_SCENE := preload("res://scenes/ships/Ship.tscn")

var session: VoyageSession = null
var _player_view = null
var _enemy_views: Array = []
var _camera: Camera3D = null
var _env: WorldEnvironment = null
var _sun: DirectionalLight3D = null
var _water_mat: ShaderMaterial = null
var _current_weather := ""
var _result_sent := false
var _cam_ready := false
var _time := 0.0


func setup(p_session: VoyageSession) -> void:
	session = p_session
	_build_environment()
	_build_water()
	_build_route()
	_build_ships()
	_build_camera()
	_apply_weather_visuals(session.weather.weather_key, true)


func ship_views() -> Array:
	var out := []
	if _player_view != null:
		out.append(_player_view)
	for v in _enemy_views:
		out.append(v)
	return out


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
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


func _build_water() -> void:
	var water := WaterPlane.create(session.weather.weather_key, session.weather.wind_strength, 5200.0)
	_water_mat = water.material_override as ShaderMaterial
	add_child(water)


func _build_route() -> void:
	var m_stone := MeshKit.material(Color(0.55, 0.53, 0.48), 0.95)
	var m_red := MeshKit.material(Color(0.75, 0.22, 0.18), 0.80)
	var m_green := MeshKit.material(Color(0.20, 0.60, 0.35), 0.80)
	var m_wood := MeshKit.material(Color(0.48, 0.35, 0.22), 0.95)
	var m_sand := MeshKit.material(Color(0.80, 0.72, 0.55), 1.0)

	# اسکله بندر شروع
	MeshKit.box(self, Vector3(26.0, 1.2, 10.0), Vector3(-16.0, 1.2, 0.0), m_wood)
	for i in 4:
		MeshKit.cylinder(self, 0.4, 0.5, 4.5, Vector3(-26.0 + i * 7.0, -0.6, 4.5), m_wood, Vector3.ZERO, 8)
	MeshKit.box(self, Vector3(12.0, 5.0, 9.0), Vector3(-36.0, 2.8, 0.0), m_sand)

	# شناورهای مسیر دریایی
	var n := 8
	for i in range(1, n):
		var x: float = session.turnaround.x * float(i) / float(n)
		var mat: Material = m_red if i % 2 == 0 else m_green
		var base := Vector3(x, 0.0, 15.0 if i % 2 == 0 else -15.0)
		MeshKit.cylinder(self, 0.35, 0.45, 2.2, base + Vector3(0.0, 0.6, 0.0), m_wood, Vector3.ZERO, 8)
		MeshKit.sphere(self, 0.8, base + Vector3(0.0, 2.0, 0.0), mat, -1.0, 10)

	# جزیره و نشانگر منطقه نبرد در انتهای مسیر
	var t := session.turnaround
	MeshKit.cylinder(self, 9.0, 16.0, 5.0, Vector3(t.x, 1.0, t.y + 70.0), m_sand, Vector3.ZERO, 12)
	MeshKit.cylinder(self, 3.0, 7.0, 9.0, Vector3(t.x + 20.0, 4.0, t.y + 78.0), m_stone, Vector3.ZERO, 8)
	MeshKit.cylinder(self, 0.25, 0.35, 12.0, Vector3(t.x, 8.0, t.y), m_wood, Vector3.ZERO, 8)
	MeshKit.box(self, Vector3(3.2, 2.0, 0.12), Vector3(t.x + 1.8, 13.2, t.y), m_red)


func _build_ships() -> void:
	_player_view = SHIP_SCENE.instantiate()
	add_child(_player_view)
	_player_view.setup(session.player)
	for e in session.enemies:
		var v = SHIP_SCENE.instantiate()
		add_child(v)
		v.setup(e)
		_enemy_views.append(v)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.fov = 62.0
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
	var top := Color(0.20, 0.46, 0.74)
	var horizon := Color(0.72, 0.83, 0.90)
	var ground := Color(0.08, 0.20, 0.28)
	var sun_energy := 1.15
	var sun_color := Color(1.0, 0.95, 0.85)
	var fog_density := 0.0004
	var fog_color := Color(0.72, 0.82, 0.90)
	var ambient := 0.9
	match key:
		"cloudy":
			top = Color(0.36, 0.46, 0.56)
			horizon = Color(0.70, 0.75, 0.80)
			sun_energy = 0.75
			sun_color = Color(0.92, 0.93, 0.95)
			fog_density = 0.0008
			fog_color = Color(0.70, 0.75, 0.80)
			ambient = 0.85
		"fog":
			top = Color(0.62, 0.67, 0.70)
			horizon = Color(0.74, 0.77, 0.78)
			sun_energy = 0.50
			sun_color = Color(0.90, 0.92, 0.92)
			fog_density = 0.0055
			fog_color = Color(0.76, 0.79, 0.80)
			ambient = 0.80
		"storm":
			top = Color(0.12, 0.15, 0.19)
			horizon = Color(0.28, 0.32, 0.36)
			sun_energy = 0.40
			sun_color = Color(0.75, 0.80, 0.88)
			fog_density = 0.0030
			fog_color = Color(0.26, 0.30, 0.34)
			ambient = 0.60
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
	if _water_mat != null and _current_weather == "clear":
		WaterPlane.apply_weather(_water_mat, _current_weather, session.weather.wind_strength)
	_update_camera(delta, false)


func _update_camera(delta: float, snap: bool) -> void:
	if _camera == null or _player_view == null:
		return
	var sim: ShipSim = session.player
	var fwd := Vector3(cos(sim.heading), 0.0, sin(sim.heading))
	var p := Vector3(sim.pos.x, 0.0, sim.pos.y)
	var slen: float = float(_player_view.ship_length())
	var dist := 11.0 + slen * 0.60
	var height := 5.5 + slen * 0.26
	var want := p - fwd * dist + Vector3(0.0, height, 0.0)
	if snap or not _cam_ready:
		_camera.position = want
		_cam_ready = true
	else:
		_camera.position = _camera.position.lerp(want, clampf(delta * 3.0, 0.0, 1.0))
	_camera.look_at(p + fwd * 12.0 + Vector3(0.0, 1.5, 0.0), Vector3.UP)


## پس از پایان سفر، با فشردن دکمه «بازگشت به بندر» در HUD صدا زده می‌شود.
func confirm_voyage_end() -> void:
	if session != null and session.finished and not _result_sent:
		_result_sent = true
		voyage_finished.emit(session.result)
