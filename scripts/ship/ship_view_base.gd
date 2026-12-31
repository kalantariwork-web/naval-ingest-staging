extends Node3D
const MeshBatcher = preload("res://scripts/core/mesh_batcher.gd")
## پایهٔ نمایش سه‌بعدی کشتی: متغیرها، ساخت بدنه/دکل/توپ مشترک، مدل‌های دشمن و نوار خون.
## ship_view.gd از این اسکریپت ارث می‌برد و مدل‌های بازیکن و منطق به‌روزرسانی را دارد.

var sim: ShipSim = null
var _body: Node3D = null
var _sail_groups: Array = []
var _sail_rolls: Array = []
var _rudder: MeshInstance3D = null
var _masts: Array = []
var _flag: MeshInstance3D = null
var batch_static_meshes_enabled := false
var _crew: Array = []
var _flames: Array = []
var _weapon_nodes: Array = []
var _rope_nodes: Array = []
var _hp_bg: MeshInstance3D = null
var _hp_fill: MeshInstance3D = null
var _hp_mat_fill: StandardMaterial3D = null
var _hp_top := 10.0
var _built := false
var _phase := 0.0
var _turn_lean := 0.0
var _prev_heading := 0.0
var _sink_t := 0.0
var _sink_roll := 1.0
var _trim_anim := 1.0
var _hit_recoil := 0.0
var _scorch_marks: Array = []
const MAX_SCORCH := 8
var _mast_broken := false
var _mast_fall_t := 0.0
var _falling_pieces: Array = []
var _crew_scale := 1.0
var _deck_y := 1.0
var _lod_level := 0

func set_lod_level(level: int) -> void:
	_lod_level = clampi(level, 0, 2)
	if _body == null:
		return
	var show_crew := (_lod_level == 0)
	for c in _crew:
		if c.has("node") and is_instance_valid(c["node"]):
			(c["node"] as Node3D).visible = show_crew and (sim == null or sim.alive)
	var show_flames := (_lod_level <= 1)
	for f in _flames:
		if f.has("node") and is_instance_valid(f["node"]):
			(f["node"] as Node3D).visible = show_flames
	if _hp_bg != null:
		_hp_bg.visible = (_lod_level <= 1) and (_hp_bg.visible)
	if _hp_fill != null:
		_hp_fill.visible = (_lod_level <= 1) and (_hp_fill.visible)


func _strut(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var dir := b - a
	var length := dir.length()
	if length <= 0.001:
		return null
	var mi := MeshKit.cylinder(parent, radius, radius, length, (a + b) * 0.5, mat, Vector3.ZERO, 5)
	mi.quaternion = Quaternion(Vector3.UP, dir.normalized())
	if mi != null:
		_rope_nodes.append(mi)
	return mi


## --- ساخت بدنه مشترک ---

## بدنهٔ اصلی: جعبه + دماغهٔ نوک‌تیز + دماغهٔ پشتی، نرده و تخته‌های عرشه.
## خروجی: Node3D بدنه که همهٔ اجزا روی آن سوار می‌شوند.
func batch_static_meshes() -> void:
	if _body == null:
		return
	var excluded := func(n: Node) -> bool:
		var p := n.get_parent()
		while p != null and p != _body:
			if p.name == "SailPivot" or p.name == "SailRoll":
				return true
			p = p.get_parent()
		var nm := str(n.name)
		return nm.begins_with("Sail") or nm.begins_with("Flag") or nm.begins_with("Jib")
	var batcher := MeshBatcher.new()
	batcher.batch_subtree(_body, _body, excluded)
	for g in _sail_groups:
		var pivot: Node3D = g["node"]
		if is_instance_valid(pivot):
			var sb := MeshBatcher.new()
			sb.batch_subtree(pivot, pivot, Callable())

func _make_hull(len: float, w: float, hull_h: float, m_hull: Material, m_hull_dark: Material, m_deck: Material, m_deck_dark: Material, bow_sharp := 1.0, aft_tip := 0.0) -> Node3D:
	var body := Node3D.new()
	body.name = "Body"
	add_child(body)
	var wd := w * 0.70
	# بدنهٔ میانی
	MeshKit.box(body, Vector3(len * 0.76, hull_h, wd), Vector3(0.0, 0.0, 0.0), m_hull)
	# نوار تیره خط آب‌خور پایین بدنه
	MeshKit.box(body, Vector3(len * 0.78, 0.20, wd * 1.02), Vector3(0.0, -hull_h * 0.5 + 0.12, 0.0), m_hull_dark)
	# دماغه جلو: مثلثی که نوکش به +X است
	var bow_len := len * 0.26 * bow_sharp
	var bow := MeshKit.prism(body, Vector3(hull_h, bow_len, wd), Vector3(len * 0.38 + bow_len * 0.5, 0.0, 0.0), m_hull, Vector3(0.0, 0.0, -PI * 0.5))
	bow.name = "Bow"
	# دماغه عقب: اگر aft_tip > 0 باریک‌تر و کشیده، وگرنه صاف
	if aft_tip > 0.0:
		MeshKit.prism(body, Vector3(hull_h, aft_tip, wd), Vector3(-len * 0.38 - aft_tip * 0.5, 0.0, 0.0), m_hull, Vector3(0.0, 0.0, PI * 0.5))
	else:
		MeshKit.box(body, Vector3(len * 0.045, hull_h, wd * 0.98), Vector3(-len * 0.40, 0.0, 0.0), m_hull_dark)
	# نرده/لبهٔ چوبی دور عرشه
	var rail_y := hull_h * 0.5 + 0.10
	MeshKit.box(body, Vector3(len * 0.74, 0.14, 0.10), Vector3(0.0, rail_y, wd * 0.5), m_hull_dark)
	MeshKit.box(body, Vector3(len * 0.74, 0.14, 0.10), Vector3(0.0, rail_y, -wd * 0.5), m_hull_dark)
	# عرشه و تخته‌های چوبی
	var deck_y := hull_h * 0.5 + 0.03
	MeshKit.box(body, Vector3(len * 0.76, 0.08, wd * 0.94), Vector3(0.0, deck_y, 0.0), m_deck)
	for i in 4:
		var pz := -wd * 0.34 + float(i) * wd * 0.226
		MeshKit.box(body, Vector3(len * 0.74, 0.015, 0.05), Vector3(0.0, deck_y + 0.045, pz), m_deck_dark)
	_deck_y = deck_y + 0.05
	_add_hull_details(body, len, w, hull_h, m_hull_dark, deck_y)
	return body

func _add_hull_details(body: Node3D, len: float, w: float, hull_h: float, m_dark: Material, deck_y: float) -> void:
	var wd := w * 0.70
	# نوارهای فلزی دور بدنه
	for y in [-hull_h * 0.15, 0.0, hull_h * 0.25]:
		MeshKit.box(body, Vector3(len * 0.76, 0.05, wd * 1.01), Vector3(0.0, y, 0.0), m_dark)
	# میخ‌ها/پرچ‌ها روی نوارها
	var rivet_mesh := SphereMesh.new()
	rivet_mesh.radius = 0.035
	rivet_mesh.height = 0.07
	rivet_mesh.radial_segments = 6
	rivet_mesh.rings = 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = rivet_mesh
	var count := 18
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m_dark
	body.add_child(mmi)
	for i in count:
		var x := -len * 0.34 + float(i) * (len * 0.68 / float(count - 1))
		var y := -hull_h * 0.15
		var z := wd * 0.5 + 0.02
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
	# سوراخ‌های توپ در دو طرف
	for side in [-1.0, 1.0]:
		for i in 3:
			var x := -len * 0.12 + float(i) * len * 0.18
			MeshKit.box(body, Vector3(0.12, 0.16, 0.06), Vector3(x, 0.0, side * (wd * 0.5 + 0.01)), MeshKit.material(Color(0.05, 0.05, 0.06), 0.9))
	# نردهٔ جانبی ساده
	MeshKit.box(body, Vector3(len * 0.74, 0.08, 0.06), Vector3(0.0, hull_h * 0.5 + 0.12, wd * 0.5), m_dark)
	MeshKit.box(body, Vector3(len * 0.74, 0.08, 0.06), Vector3(0.0, hull_h * 0.5 + 0.12, -wd * 0.5), m_dark)
	# سکان‌بان ساده روی عرشه عقب
	MeshKit.cylinder(body, 0.18, 0.26, 0.9, Vector3(-len * 0.32, deck_y + 0.45, 0.0), m_dark, Vector3.ZERO, 6)
	MeshKit.sphere(body, 0.16, Vector3(-len * 0.32, deck_y + 1.0, 0.0), MeshKit.material(Color(0.72, 0.52, 0.38), 0.85), -1.0, 6)


## افزودن یک دکل با بادبان‌های مربعی (چند طبقه) و ذخیره برای انیمیشن.
func _add_mast(body: Node3D, x: float, mh: float, sail_w: float, sail_h: float, tiers: int, m_mast: Material, m_sail: Material, m_dark: Material, m_rope: Material, len: float, w: float, stay_back := true) -> Node3D:
	var base_y := _deck_y
	var mast := Node3D.new()
	mast.name = "Mast"
	_masts.append(mast)
	mast.position = Vector3(x, base_y, 0.0)
	body.add_child(mast)
	MeshKit.cylinder(mast, 0.06 + mh * 0.006, 0.14 + mh * 0.008, mh, Vector3(0.0, mh * 0.5, 0.0), m_mast, Vector3.ZERO, 8)
	# سکوی دیده‌بانی
	MeshKit.cylinder(mast, 0.26, 0.30, 0.22, Vector3(0.0, mh * 0.74, 0.0), m_dark, Vector3.ZERO, 8)
	# طناب‌های نگه‌دارنده
	if stay_back:
		_strut(mast, Vector3(0.0, mh * 0.96, 0.0), Vector3(-len * 0.20 - x, -base_y + 0.2, 0.0), 0.02, m_rope)
	_strut(mast, Vector3(0.0, mh * 0.96, 0.0), Vector3(minf(len * 0.46 - x, len * 0.40), 0.15 - base_y, 0.0), 0.02, m_rope)
	_strut(mast, Vector3(0.0, mh * 0.72, 0.0), Vector3(0.0, 0.18 - base_y, w * 0.34), 0.018, m_rope)
	_strut(mast, Vector3(0.0, mh * 0.72, 0.0), Vector3(0.0, 0.18 - base_y, -w * 0.34), 0.018, m_rope)
	for t in tiers:
		var y_frac := 0.80 if tiers == 1 else (0.54 + 0.28 * float(t) / float(maxi(tiers - 1, 1)))
		var sy := mh * y_frac
		MeshKit.cylinder(mast, 0.05, 0.05, sail_w, Vector3(0.10, sy, 0.0), m_mast, Vector3(PI * 0.5, 0.0, 0.0), 6)
		var pivot := Node3D.new()
		pivot.name = "SailPivot"
		pivot.position = Vector3(0.10, sy - 0.03, 0.0)
		mast.add_child(pivot)
		var seg := sail_w / 3.0
		for i in 3:
			var panel := MeshKit.box(pivot, Vector3(0.05, sail_h, seg * 0.96), Vector3(0.0 if i == 1 else -0.05, -sail_h * 0.5, (float(i) - 1.0) * seg), m_sail)
			panel.name = "SailPanel%d" % i
		var roll := MeshKit.cylinder(mast, 1.0, 1.0, sail_w * 1.02, Vector3(0.10, sy - 0.04, 0.0), m_sail, Vector3(PI * 0.5, 0.0, 0.0), 8)
		roll.name = "SailRoll"
		roll.scale = Vector3(0.08, 1.0, 0.08)
		_sail_groups.append({"node": pivot, "sail_w": sail_w})
		_sail_rolls.append(roll)
	# پرچم بالای دکل
	var flag := MeshKit.box(mast, Vector3(0.46, 0.26, 0.03), Vector3(-0.27, mh + 0.12, 0.0), _flag_mat())
	flag.name = "Flag"
	if _flag == null:
		_flag = flag
	return mast


var _flag_color := Color(0.70, 0.15, 0.10)
func _flag_mat() -> Material:
	if sim != null and sim.colors.has("flag"):
		_flag_color = sim.colors["flag"]
	return MeshKit.material(_flag_color, 0.85)


## توپ‌ها: ردیفی از توپ‌ها روی دو طرف بدنه (با دریچهٔ سیاه زیرشان).
func _add_cannons(body: Node3D, per_side: int, len: float, w: float, m_dark: Material, m_metal: Material, deck_mounted := false) -> void:
	if per_side <= 0:
		return
	var wd := w * 0.70
	var hh := _deck_y - 0.05
	for side in [-1.0, 1.0]:
		for i in per_side:
			var cx := 0.0
			if per_side == 1:
				cx = len * 0.06
			else:
				cx = -len * 0.26 + float(i) * (len * 0.52 / float(per_side - 1))
			var cy := 0.12 if deck_mounted else hh * 0.18
			var zside: float = side * (wd * 0.5 + 0.08)
			# دریچهٔ سیاه توپ
			MeshKit.box(body, Vector3(0.40, 0.34, 0.06), Vector3(cx, cy, side * (wd * 0.5 + 0.01)), m_dark)
			# خود توپ
			var barrel := MeshKit.cylinder(body, 0.055, 0.095, 0.66, Vector3(cx, cy, zside + side * 0.18), m_metal, Vector3(PI * 0.5, 0.0, 0.0), 8)
			barrel.name = "Cannon"


## قایق پارویی سریع دشمن: کوچک، بدون بادبان، پاروهای دو طرف، دکل کوتاه با پرچم.
func _build_rowboat(m_hull: Material, m_dark: Material, m_deck: Material, m_deck_d: Material, m_mast: Material, m_sail: Material, m_metal: Material, m_rope: Material, m_lantern: Material) -> void:
	var len := sim.length
	var w := sim.width
	var hh := 0.9 + w * 0.22
	_body = _make_hull(len, w, hh, m_hull, m_dark, m_deck, m_deck_d, 1.3, len * 0.12)
	# پاروهای دو طرف
	for side in [-1.0, 1.0]:
		for i in 5:
			var ox := -len * 0.28 + float(i) * len * 0.14
			var oar := MeshKit.cylinder(_body, 0.035, 0.045, len * 0.30, Vector3(ox, _deck_y + 0.05, side * (w * 0.44 + len * 0.10)), m_mast, Vector3(side * 0.45, 0.0, 0.0), 5)
			oar.name = "Oar"
	# دکل کوتاه با پرچم
	var mh := sim.mast_h
	var row_mast := MeshKit.cylinder(_body, 0.045, 0.08, mh, Vector3(0.0, _deck_y + mh * 0.5, 0.0), m_mast, Vector3.ZERO, 6)
	_masts.append(row_mast)
	_flag = MeshKit.box(_body, Vector3(0.42, 0.22, 0.03), Vector3(-0.25, _deck_y + mh + 0.08, 0.0), _flag_mat())
	_rudder = MeshKit.box(_body, Vector3(0.08, hh * 0.7, w * 0.14), Vector3(-len * 0.50, -hh * 0.2, 0.0), m_dark)


## قایق کماندار دشمن: یک دکل با بادبان مربعی کوچک، سینه‌گاه کمانداران، توپ‌های سبک.
func _build_archer(m_hull: Material, m_dark: Material, m_deck: Material, m_deck_d: Material, m_mast: Material, m_sail: Material, m_metal: Material, m_rope: Material, m_lantern: Material) -> void:
	var len := sim.length
	var w := sim.width
	var hh := 1.0 + w * 0.24
	_body = _make_hull(len, w, hh, m_hull, m_dark, m_deck, m_deck_d, 1.15, len * 0.08)
	var wd := w * 0.70
	# سینه‌گاه کمانداران جلو
	MeshKit.box(_body, Vector3(len * 0.14, 0.45, wd * 0.84), Vector3(len * 0.30, _deck_y + 0.22, 0.0), m_deck_d)
	var mh := sim.mast_h
	_add_mast(_body, -len * 0.04, mh, w * 1.35, mh * 0.48, 1, m_mast, m_sail, m_dark, m_rope, len, w)
	_rudder = MeshKit.box(_body, Vector3(0.09, hh * 0.8, w * 0.15), Vector3(-len * 0.48, -hh * 0.22, 0.0), m_dark)
	_add_cannons(_body, 1, len, w, m_dark, m_metal)


## کشتی سنگین دزدان: بدنهٔ بزرگ تیره، بادبان‌های تیره، سه دکل، توپ‌های زیاد، پرچم سیاه با نشان سفید.
func _build_pirate(m_hull: Material, m_dark: Material, m_deck: Material, m_deck_d: Material, m_mast: Material, m_sail: Material, m_metal: Material, m_gold: Material, m_rope: Material, m_lantern: Material) -> void:
	var len := sim.length
	var w := sim.width
	var hh := 1.4 + w * 0.25
	_body = _make_hull(len, w, hh, m_hull, m_dark, m_deck, m_deck_d, 1.0, 0.0)
	var wd := w * 0.70
	# عرشه عقب بلند و تیره
	MeshKit.box(_body, Vector3(len * 0.20, 0.95, wd * 0.94), Vector3(-len * 0.32, _deck_y + 0.48, 0.0), m_deck_d)
	MeshKit.box(_body, Vector3(len * 0.17, 0.07, wd * 0.98), Vector3(-len * 0.32, _deck_y + 0.98, 0.0), m_dark)
	# عرشه جلو
	MeshKit.box(_body, Vector3(len * 0.13, 0.58, wd * 0.86), Vector3(len * 0.30, _deck_y + 0.29, 0.0), m_deck_d)
	# سه دکل با بادبان تیره
	var mh := sim.mast_h
	_add_mast(_body, len * 0.26, mh * 0.76, w * 1.12, mh * 0.30, 2, m_mast, m_sail, m_dark, m_rope, len, w, false)
	_add_mast(_body, 0.0, mh, w * 1.46, mh * 0.38, 2, m_mast, m_sail, m_dark, m_rope, len, w)
	_add_mast(_body, -len * 0.30, mh * 0.70, w * 1.0, mh * 0.26, 1, m_mast, m_sail, m_dark, m_rope, len, w)
	_add_cannons(_body, 5, len, w, m_dark, m_metal)
	_rudder = MeshKit.box(_body, Vector3(0.12, hh * 0.9, w * 0.16), Vector3(-len * 0.47, -hh * 0.25, 0.0), m_dark)
	# فانوس‌های سبز دزدان دریایی
	MeshKit.cylinder(_body, 0.04, 0.04, 0.4, Vector3(-len * 0.40, _deck_y + 1.20, 0.0), m_mast, Vector3.ZERO, 5)
	MeshKit.sphere(_body, 0.14, Vector3(-len * 0.40, _deck_y + 1.48, 0.0), MeshKit.emissive_material(Color(0.4, 1.0, 0.5), 1.6), -1.0, 8)


## نوار خون بالای کشتی دشمن: پس‌زمینهٔ تیره + نوار رنگی که با کم شدن جان کوتاه می‌شود.
func _build_health_bar() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(6.0, 0.55)
	_hp_bg = MeshInstance3D.new()
	_hp_bg.name = "HpBarBg"
	_hp_bg.mesh = quad
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.05, 0.05, 0.06, 0.85)
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.billboard_keep_scale = true
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.no_depth_test = true
	_hp_bg.material_override = bg_mat
	_hp_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bg.top_level = true
	add_child(_hp_bg)
	var qf := QuadMesh.new()
	qf.size = Vector2(5.7, 0.36)
	_hp_fill = MeshInstance3D.new()
	_hp_fill.name = "HpBarFill"
	_hp_fill.mesh = qf
	_hp_mat_fill = StandardMaterial3D.new()
	_hp_mat_fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hp_mat_fill.albedo_color = Color(0.45, 0.82, 0.55)
	_hp_mat_fill.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_mat_fill.billboard_keep_scale = true
	_hp_mat_fill.no_depth_test = true
	_hp_fill.material_override = _hp_mat_fill
	_hp_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_fill.top_level = true
	add_child(_hp_fill)


func _update_health_bar() -> void:
	if _hp_bg == null or _hp_fill == null:
		return
	var show := sim != null and not sim.is_player and sim.alive and not sim.sunk
	_hp_bg.visible = show
	_hp_fill.visible = show
	if not show:
		return
	var ratio := clampf(sim.hull_ratio(), 0.0, 1.0)
	var base := Vector3(sim.pos.x, _hp_top, sim.pos.y)
	_hp_bg.global_position = base
	var cam := get_viewport().get_camera_3d()
	var right := Vector3(1.0, 0.0, 0.0)
	if cam != null:
		right = cam.global_transform.basis.x.normalized()
	# نوار از سمت چپ پر می‌شود: مرکز نوار کوتاه‌شده را جابه‌جا می‌کنیم
	var full_w := 6.0
	var fill_w := 5.7 * ratio
	_hp_fill.scale = Vector3(maxf(ratio, 0.001), 1.0, 1.0)
	_hp_fill.global_position = base + right * (-full_w * 0.5 + 0.15 + fill_w * 0.5)
	if ratio > 0.5:
		_hp_mat_fill.albedo_color = Color(0.45, 0.82, 0.55)
	elif ratio > 0.25:
		_hp_mat_fill.albedo_color = Color(0.95, 0.78, 0.35)
	else:
		_hp_mat_fill.albedo_color = Color(0.93, 0.40, 0.36)
