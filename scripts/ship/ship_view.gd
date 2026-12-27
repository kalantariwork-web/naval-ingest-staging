extends Node3D
## نمایش سه‌بعدی کشتی. بدنه، دکل، بادبان و سکان از مش‌های ساده ساخته می‌شوند
## و ظاهر آن‌ها با آسیب اجزای کشتی (ShipSim) عوض می‌شود.

var sim: ShipSim = null
var _body: Node3D = null
var _mast_pivot: Node3D = null
var _sail_pivot: Node3D = null
var _sail: MeshInstance3D = null
var _rudder: MeshInstance3D = null
var _built := false
var _phase := 0.0
var _turn_lean := 0.0
var _prev_heading := 0.0
var _sink_t := 0.0
var _sink_roll := 1.0


func setup(p_sim: ShipSim) -> void:
	sim = p_sim
	_build()
	_prev_heading = sim.heading
	_sink_roll = -1.0 if sim.is_player else 1.0
	position = Vector3(sim.pos.x, 0.0, sim.pos.y)
	rotation.y = -sim.heading
	_apply_state_visuals()


func ship_length() -> float:
	return sim.length if sim != null else 16.0


func _build() -> void:
	if _built or sim == null:
		return
	_built = true
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)

	var len := sim.length
	var w := sim.width
	var mh := sim.mast_h
	var hull_col: Color = sim.colors.get("hull", Color(0.45, 0.30, 0.18))
	var deck_col: Color = sim.colors.get("deck", Color(0.65, 0.50, 0.32))
	var sail_col: Color = sim.colors.get("sail", Color(0.92, 0.87, 0.72))
	var flag_col: Color = sim.colors.get("flag", Color(0.70, 0.15, 0.10))
	var m_hull := MeshKit.material(hull_col, 0.92)
	var m_deck := MeshKit.material(deck_col, 0.90)
	var m_dark := MeshKit.material(hull_col.darkened(0.35), 0.95)
	var m_mast := MeshKit.material(Color(0.42, 0.30, 0.18), 0.90)
	var m_sail := MeshKit.material(sail_col, 0.95)
	var m_flag := MeshKit.material(flag_col, 0.85)

	var depth := w * 0.40

	# بدنه: استوانه ۱۲ ضلعی که محورش به سمت دماغه (+X) است؛ دم پهن، دماغه باریک.
	var hull_mesh := CylinderMesh.new()
	hull_mesh.height = len
	hull_mesh.top_radius = w * 0.16
	hull_mesh.bottom_radius = w * 0.50
	hull_mesh.radial_segments = 12
	hull_mesh.rings = 1
	var hull := MeshInstance3D.new()
	hull.name = "Hull"
	hull.mesh = hull_mesh
	hull.material_override = m_hull
	hull.rotation = Vector3(0.0, 0.0, -PI * 0.5)
	hull.scale = Vector3(depth / w, 0.88, 1.0)
	hull.position = Vector3(0.0, -depth * 0.5, 0.0)
	_body.add_child(hull)

	# عرشه و نرده‌ها
	MeshKit.box(_body, Vector3(len * 0.80, 0.10, w * 0.60), Vector3(0.0, 0.04, 0.0), m_deck)
	MeshKit.box(_body, Vector3(len * 0.74, 0.16, 0.08), Vector3(0.0, 0.14, w * 0.34), m_dark)
	MeshKit.box(_body, Vector3(len * 0.74, 0.16, 0.08), Vector3(0.0, 0.14, -w * 0.34), m_dark)

	# عرشه عقب
	var castle_h := 0.34
	if sim.ship_class in ["merchant", "warship", "heavy_pirate"]:
		castle_h = 0.55
	MeshKit.box(_body, Vector3(len * 0.16, castle_h, w * 0.52), Vector3(-len * 0.34, 0.10 + castle_h * 0.5, 0.0), m_deck)

	# سکان
	_rudder = MeshKit.box(_body, Vector3(0.10, depth * 0.85, w * 0.16), Vector3(-len * 0.45, -depth * 0.5, 0.0), m_dark)

	# سینه‌گاه مورب جلوی کشتی
	MeshKit.cylinder(_body, 0.04, 0.07, len * 0.24, Vector3(len * 0.50, 0.25, 0.0), m_mast, Vector3(0.0, 0.0, -PI * 0.5 + 0.22), 6)

	# دکل، بادبان و پرچم روی محور دکل (برای خم شدن با آسیب دکل)
	_mast_pivot = Node3D.new()
	_mast_pivot.name = "MastPivot"
	_mast_pivot.position = Vector3(len * 0.04, 0.06, 0.0)
	_body.add_child(_mast_pivot)
	MeshKit.cylinder(_mast_pivot, 0.07, 0.13, mh, Vector3(0.0, mh * 0.5, 0.0), m_mast, Vector3.ZERO, 8)
	# میله افقی بادبان در امتداد عرض کشتی
	MeshKit.cylinder(_mast_pivot, 0.05, 0.05, w * 1.35, Vector3(0.16, mh * 0.80, 0.0), m_mast, Vector3(PI * 0.5, 0.0, 0.0), 6)
	# بادبان: صفحه‌ای در صفحه YZ؛ محور مقیاس در پایین بادبان است تا با آسیب کوچک شود
	_sail_pivot = Node3D.new()
	_sail_pivot.name = "SailPivot"
	_sail_pivot.position = Vector3(0.20, mh * 0.24, 0.0)
	_mast_pivot.add_child(_sail_pivot)
	var sail_mesh := BoxMesh.new()
	sail_mesh.size = Vector3(0.05, mh * 0.52, w * 1.22)
	_sail = MeshInstance3D.new()
	_sail.name = "Sail"
	_sail.mesh = sail_mesh
	_sail.material_override = m_sail
	_sail.position = Vector3(0.0, mh * 0.26, 0.0)
	_sail_pivot.add_child(_sail)
	# پرچم بالای دکل
	MeshKit.box(_mast_pivot, Vector3(0.42, 0.24, 0.03), Vector3(-0.24, mh + 0.10, 0.0), m_flag)


func _apply_state_visuals() -> void:
	if sim == null:
		return
	var sunk := sim.sunk
	if _sail_pivot != null:
		var sr := sim.component_ratio("sail")
		_sail_pivot.visible = sr > 0.03 and not sunk
		_sail_pivot.scale = Vector3(1.0, maxf(0.10, sr), 0.55 + 0.45 * sr)
	if _mast_pivot != null:
		_mast_pivot.rotation.z = -(1.0 - sim.component_ratio("mast")) * 0.5
	if _rudder != null:
		_rudder.visible = sim.component_ratio("rudder") > 0.05


func _process(delta: float) -> void:
	if sim == null:
		return
	_phase += delta
	position = Vector3(sim.pos.x, 0.0, sim.pos.y)
	rotation.y = -sim.heading
	if not sim.alive:
		_sink_t += delta
		_body.position.y = -minf(_sink_t * 0.75, 7.0)
		_body.rotation.x = _sink_roll * minf(_sink_t * 0.35, 0.75)
		_body.rotation.z = sin(_phase * 0.9) * 0.04
		visible = _sink_t < 2.6
		_apply_state_visuals()
		return
	var speed_ratio := clampf(sim.speed_kn / maxf(sim.base_speed_kn, 1.0), 0.0, 1.2)
	var bob := 0.03 + 0.05 * speed_ratio
	var heading_delta := wrapf(sim.heading - _prev_heading, -PI, PI)
	_prev_heading = sim.heading
	var want_lean := 0.0
	if delta > 0.0:
		want_lean = clampf(heading_delta / delta * 0.10, -0.26, 0.26)
	_turn_lean = lerpf(_turn_lean, want_lean, clampf(delta * 4.0, 0.0, 1.0))
	_body.position.y = 0.62 + sin(_phase * 1.7 + sim.pos.x * 0.06) * bob
	# چرخش دور محور طول کشتی (X): رول موج و تکیه در پیچ
	_body.rotation.x = sin(_phase * 1.4 + sim.pos.y * 0.05) * bob * 0.9 - _turn_lean
	# بالا و پایین رفتن دماغه
	_body.rotation.z = sin(_phase * 1.1 + sim.pos.x * 0.04) * bob * 0.6
	_apply_state_visuals()
