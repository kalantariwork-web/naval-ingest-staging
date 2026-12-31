extends "res://scripts/ship/ship_view_base.gd"
## مدل‌های سه‌بعدی کشتی‌های بازیکن (بخار/بالستیک/منجنیق/راکتی/دژکوب و تجاری) و به‌روزرسانی نمایش.
## مرحلهٔ ۱ ناوگان: هر رده از مدل موجود با ابعاد متناسب دادهٔ FleetConfig استفاده می‌کند.

func setup(p_sim: ShipSim) -> void:
	sim = p_sim
	_build()
	_prev_heading = sim.heading
	_sink_roll = -1.0 if sim.is_player else 1.0
	_trim_anim = sim.sail_trim()
	position = Vector3(sim.pos.x, 0.0, sim.pos.y)
	rotation.y = -sim.heading
	_apply_state_visuals()


func ship_length() -> float:
	return sim.length if sim != null else 16.0


## تکانه کوتاه هنگام اصابت گلوله یا تیر (لرزش بدنه).
func flash_hit(strength := 1.0) -> void:
	_hit_recoil = maxf(_hit_recoil, 0.14 * strength)


## رد آسیب روی بدنه: یک لکهٔ سوخته/خراش تیره در نقطهٔ برخورد.
func add_scorch_mark(world_pos: Vector3) -> void:
	if _body == null or _scorch_marks.size() >= MAX_SCORCH:
		return
	var local_pos := _body.to_local(world_pos)
	# محدود به بدنه
	local_pos.y = clampf(local_pos.y, -0.6, 1.2)
	var mi := MeshInstance3D.new()
	mi.mesh = SphereMesh.new()
	(mi.mesh as SphereMesh).radius = 0.35
	(mi.mesh as SphereMesh).height = 0.18
	(mi.mesh as SphereMesh).radial_segments = 8
	(mi.mesh as SphereMesh).rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.06, 0.05, 0.85)
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = local_pos
	mi.scale = Vector3(1.0, 0.3, 1.0)
	_body.add_child(mi)
	_scorch_marks.append(mi)


## --- مدل‌ها ---

func _build() -> void:
	if _built or sim == null:
		return
	_built = true
	var cls := sim.ship_class
	if cls == "":
		cls = sim.def_key if sim.def_key != "" else "light"
	var hull_col: Color = sim.colors.get("hull", Color(0.45, 0.30, 0.18))
	var deck_col: Color = sim.colors.get("deck", Color(0.65, 0.50, 0.32))
	var sail_col: Color = sim.colors.get("sail", Color(0.92, 0.87, 0.72))
	# مرحلهٔ ۳: متریال‌های PBR با تکسچرهای Poly Haven (CC0)، 1K.
	var m_hull := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", hull_col, 1.0, 0.0, Vector3(2, 2, 1))
	var m_hull_dark := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", hull_col.darkened(0.40), 1.0, 0.0, Vector3(2, 2, 1))
	var m_deck := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", deck_col, 1.0, 0.0, Vector3(2, 2, 1))
	var m_deck_dark := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", deck_col.darkened(0.28), 1.0, 0.0, Vector3(2, 2, 1))
	var m_mast := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", Color(0.42, 0.30, 0.18), 1.0, 0.0, Vector3(2, 2, 1))
	var m_sail := MeshKit.pbr_material("res://assets/textures/pbr/fabric_diff.jpg", "res://assets/textures/pbr/fabric_nor.jpg", "res://assets/textures/pbr/fabric_rough.jpg", "", "res://assets/textures/pbr/fabric_ao.jpg", sail_col, 1.0, 0.0, Vector3(3, 3, 1))
	var m_metal := MeshKit.pbr_material("res://assets/textures/pbr/metal_diff.jpg", "res://assets/textures/pbr/metal_nor.jpg", "res://assets/textures/pbr/metal_rough.jpg", "res://assets/textures/pbr/metal_metal.jpg", "res://assets/textures/pbr/metal_ao.jpg", Color(0.75, 0.75, 0.78), 1.0, 1.0, Vector3(2, 2, 1))
	var m_gold := MeshKit.pbr_material("res://assets/textures/pbr/metal_diff.jpg", "res://assets/textures/pbr/metal_nor.jpg", "res://assets/textures/pbr/metal_rough.jpg", "res://assets/textures/pbr/metal_metal.jpg", "res://assets/textures/pbr/metal_ao.jpg", Color(0.85, 0.68, 0.28), 0.7, 1.0, Vector3(2, 2, 1))
	var m_rope := MeshKit.pbr_material("res://assets/textures/pbr/fabric_diff.jpg", "res://assets/textures/pbr/fabric_nor.jpg", "res://assets/textures/pbr/fabric_rough.jpg", "", "res://assets/textures/pbr/fabric_ao.jpg", Color(0.22, 0.18, 0.12), 1.0, 0.0, Vector3(4, 4, 1))
	var m_lantern := MeshKit.emissive_material(Color(1.0, 0.82, 0.42), 1.8)
	_flag = null
	# مرحلهٔ ۱: مدل جدید ساخته نشده؛ هر رده از مدل موجود با ابعاد متناسب خودش استفاده می‌کند.
	match cls:
		"ship_ram", "ship_rocketship", "light":
			_build_light(m_hull, m_hull_dark, m_deck, m_deck_dark, m_mast, m_sail, m_metal, m_gold, m_rope, m_lantern)
		"ship_catapult", "merchant_transport", "merchant":
			_build_merchant(m_hull, m_hull_dark, m_deck, m_deck_dark, m_mast, m_sail, m_metal, m_gold, m_rope, m_lantern)
		"ship_steamboat", "ship_ballista", "warship":
			_build_warship(m_hull, m_hull_dark, m_deck, m_deck_dark, m_mast, m_sail, m_metal, m_gold, m_rope, m_lantern)
			if bool(GameData.ship_def(cls).get("golden_shield", false)):
				_add_golden_shields(m_gold)
		"fast_rowboat":
			_build_rowboat(m_hull, m_hull_dark, m_deck, m_deck_dark, m_mast, m_sail, m_metal, m_rope, m_lantern)
		"fire_ship":
			_build_fire_ship(m_hull, m_hull_dark, m_deck, m_deck_dark, m_mast, m_sail, m_metal, m_gold, m_rope, m_lantern)
		"heavy_pirate":
			_build_pirate(m_hull, m_hull_dark, m_deck, m_deck_dark, m_mast, m_sail, m_metal, m_gold, m_rope, m_lantern)
		_:
			_build_archer(m_hull, m_hull_dark, m_deck, m_deck_dark, m_mast, m_sail, m_metal, m_rope, m_lantern)
	_build_crew(deck_col, hull_col)
	_add_weapon_visuals(m_metal, m_hull_dark, m_gold, m_rope, m_deck, m_deck_dark)
	_build_flames()
	if not sim.is_player:
		_build_health_bar()
	_hp_top = _deck_y + sim.mast_h + 1.3


## سپرهای طلایی دو طرف بدنه: نشان ردهٔ ۱ (کشتی بخار).
func _add_golden_shields(m_gold: Material) -> void:
	var len := sim.length
	var w := sim.width
	var wd := w * 0.70
	var hh := 1.2 + w * 0.24
	var radius := maxf(0.42, w * 0.085)
	for side in [-1.0, 1.0]:
		for i in 6:
			var cx := -len * 0.28 + float(i) * (len * 0.56 / 5.0)
			var sh := MeshKit.sphere(_body, radius, Vector3(cx, hh * 0.18, side * (wd * 0.5 + radius * 0.35)), m_gold, -1.0, 10)
			if sh != null:
				sh.name = "GoldenShield"
				sh.scale = Vector3(1.0, 1.0, 0.38)


## کشتی سبک: بدنهٔ کشیده و کم‌ارتفاع، یک دکل با بادبان مثلثی (لاتین) و بادبان جلویی، نوار طلایی، توپ‌های کوچک.
func _build_light(m_hull: Material, m_dark: Material, m_deck: Material, m_deck_d: Material, m_mast: Material, m_sail: Material, m_metal: Material, m_gold: Material, m_rope: Material, m_lantern: Material) -> void:
	var len := sim.length
	var w := sim.width
	var hh := 1.2 + w * 0.24
	_body = _make_hull(len, w, hh, m_hull, m_dark, m_deck, m_deck_d, 1.25, len * 0.10)
	var wd := w * 0.70
	# نوار طلایی تزئینی دور بدنه (نشانهٔ کشتی سبک)
	MeshKit.box(_body, Vector3(len * 0.70, 0.10, 0.05), Vector3(0.0, hh * 0.22, wd * 0.5 + 0.02), m_gold)
	MeshKit.box(_body, Vector3(len * 0.70, 0.10, 0.05), Vector3(0.0, hh * 0.22, -wd * 0.5 - 0.02), m_gold)
	# دکل اصلی با بادبان مثلثی لاتین
	var mh := sim.mast_h
	var mast := Node3D.new()
	mast.name = "Mast"
	_masts.append(mast)
	mast.position = Vector3(len * 0.08, _deck_y, 0.0)
	_body.add_child(mast)
	MeshKit.cylinder(mast, 0.055, 0.13, mh, Vector3(0.0, mh * 0.5, 0.0), m_mast, Vector3.ZERO, 8)
	MeshKit.cylinder(mast, 0.22, 0.26, 0.18, Vector3(0.0, mh * 0.70, 0.0), m_dark, Vector3.ZERO, 8)
	_strut(mast, Vector3(0.0, mh * 0.96, 0.0), Vector3(len * 0.46 - len * 0.08, 0.15 - _deck_y, 0.0), 0.018, m_rope)
	_strut(mast, Vector3(0.0, mh * 0.96, 0.0), Vector3(-len * 0.24, 0.15 - _deck_y, 0.0), 0.018, m_rope)
	# میلهٔ مورب بادبان لاتین
	var yard := MeshKit.cylinder(mast, 0.045, 0.045, mh * 0.95, Vector3(-mh * 0.06, mh * 0.72, 0.0), m_mast, Vector3(0.0, 0.0, 0.95), 6)
	yard.name = "LateenYard"
	var pivot := Node3D.new()
	pivot.name = "SailPivot"
	pivot.position = Vector3(-0.05, mh * 0.70, 0.0)
	mast.add_child(pivot)
	# بادبان مثلثی: PrismMesh نازک، رأس بالا
	var tri := MeshKit.prism(pivot, Vector3(0.10, mh * 0.62, w * 1.55), Vector3(-mh * 0.10, -mh * 0.02, 0.0), m_sail, Vector3(0.0, 0.0, 0.0))
	tri.name = "LateenSail"
	_sail_groups.append({"node": pivot, "sail_w": w * 1.55})
	var roll := MeshKit.cylinder(mast, 1.0, 1.0, w * 1.2, Vector3(-0.05, mh * 0.72, 0.0), m_sail, Vector3(0.0, 0.0, 0.95), 8)
	roll.name = "SailRoll"
	roll.scale = Vector3(0.08, 1.0, 0.08)
	_sail_rolls.append(roll)
	# بادبان جلویی کوچک (مثلثی) روی سینه‌گاه
	var jib := MeshKit.prism(mast, Vector3(0.06, mh * 0.55, w * 0.9), Vector3(len * 0.22, mh * 0.34, 0.0), m_sail, Vector3(0.0, PI * 0.5, 0.0))
	jib.name = "Jib"
	# پرچم و فانوس عقب
	_flag = MeshKit.box(mast, Vector3(0.40, 0.24, 0.03), Vector3(-0.24, mh + 0.10, 0.0), _flag_mat())
	MeshKit.cylinder(_body, 0.03, 0.03, 0.32, Vector3(-len * 0.40, _deck_y + 0.16, 0.0), m_mast, Vector3.ZERO, 5)
	MeshKit.sphere(_body, 0.11, Vector3(-len * 0.40, _deck_y + 0.36, 0.0), m_lantern, -1.0, 8)
	# سکان و سینه‌گاه
	_rudder = MeshKit.box(_body, Vector3(0.10, hh * 0.8, w * 0.14), Vector3(-len * 0.49, -hh * 0.25, 0.0), m_dark)
	MeshKit.cylinder(_body, 0.035, 0.07, len * 0.26, Vector3(len * 0.56, _deck_y + 0.18, 0.0), m_mast, Vector3(0.0, 0.0, -PI * 0.5 + 0.24), 6)
	_add_cannons(_body, 1, len, w, m_dark, m_metal)


## کشتی تجاری: بدنهٔ پهن و پر، دو دکل با بادبان‌های مربعی، بار و بشکه روی عرشه، عرشه عقب بلند، پرچم زرد.
func _build_merchant(m_hull: Material, m_dark: Material, m_deck: Material, m_deck_d: Material, m_mast: Material, m_sail: Material, m_metal: Material, m_gold: Material, m_rope: Material, m_lantern: Material) -> void:
	var len := sim.length
	var w := sim.width
	var hh := 1.3 + w * 0.24
	_body = _make_hull(len, w, hh, m_hull, m_dark, m_deck, m_deck_d, 0.95, 0.0)
	var wd := w * 0.70
	# عرشه عقب بلند (کشتی تجاری)
	MeshKit.box(_body, Vector3(len * 0.18, 0.85, wd * 0.94), Vector3(-len * 0.33, _deck_y + 0.42, 0.0), m_deck)
	MeshKit.box(_body, Vector3(len * 0.19, 0.08, wd * 0.98), Vector3(-len * 0.33, _deck_y + 0.88, 0.0), m_deck_d)
	# بار روی عرشه: جعبه‌های چوبی و بشکه‌ها
	var m_crate := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", Color(0.58, 0.44, 0.26), 1.0, 0.0, Vector3(2, 2, 1))
	var m_barrel := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", Color(0.46, 0.32, 0.18), 1.0, 0.0, Vector3(2, 2, 1))
	for i in 4:
		var cx := -len * 0.20 + float(i) * len * 0.12
		var s := 0.95 + 0.25 * float(i % 2)
		MeshKit.box(_body, Vector3(s, s * 0.8, s), Vector3(cx, _deck_y + s * 0.4, (wd * 0.22 if i % 2 == 0 else -wd * 0.24)), m_crate if i % 2 == 0 else m_barrel)
	MeshKit.cylinder(_body, 0.34, 0.38, 0.85, Vector3(len * 0.22, _deck_y + 0.43, wd * 0.18), m_barrel, Vector3.ZERO, 8)
	MeshKit.cylinder(_body, 0.34, 0.38, 0.85, Vector3(len * 0.22, _deck_y + 0.43, -wd * 0.18), m_barrel, Vector3.ZERO, 8)
	# دو دکل مربعی: دکل اصلی بلند و دکل جلو کوتاه‌تر
	var mh := sim.mast_h
	_add_mast(_body, -len * 0.02, mh, w * 1.42, mh * 0.42, 2, m_mast, m_sail, m_dark, m_rope, len, w)
	_add_mast(_body, len * 0.27, mh * 0.76, w * 1.05, mh * 0.30, 1, m_mast, m_sail, m_dark, m_rope, len, w, false)
	# سکان و سینه‌گاه
	_rudder = MeshKit.box(_body, Vector3(0.10, hh * 0.85, w * 0.16), Vector3(-len * 0.47, -hh * 0.25, 0.0), m_dark)
	MeshKit.cylinder(_body, 0.045, 0.085, len * 0.3, Vector3(len * 0.53, _deck_y + 0.22, 0.0), m_mast, Vector3(0.0, 0.0, -PI * 0.5 + 0.2), 6)
	# فانوس روی عرشه عقب
	MeshKit.cylinder(_body, 0.03, 0.03, 0.32, Vector3(-len * 0.40, _deck_y + 1.06, 0.0), m_mast, Vector3.ZERO, 5)
	MeshKit.sphere(_body, 0.12, Vector3(-len * 0.40, _deck_y + 1.28, 0.0), m_lantern, -1.0, 8)
	_add_cannons(_body, 2, len, w, m_dark, m_metal)


## کشتی جنگی: بدنهٔ بزرگ و سنگین، سه دکل با بادبان‌های چندطبقه، عرشه عقب و جلو بلند با توپ،
## ردیف توپ‌های سنگین دو طرف، دماغهٔ کوبنده و نوار طلایی.
func _build_warship(m_hull: Material, m_dark: Material, m_deck: Material, m_deck_d: Material, m_mast: Material, m_sail: Material, m_metal: Material, m_gold: Material, m_rope: Material, m_lantern: Material) -> void:
	var len := sim.length
	var w := sim.width
	var hh := 1.4 + w * 0.26
	_body = _make_hull(len, w, hh, m_hull, m_dark, m_deck, m_deck_d, 1.05, 0.0)
	var wd := w * 0.70
	# نوارهای طلایی دو طرف
	MeshKit.box(_body, Vector3(len * 0.72, 0.10, 0.06), Vector3(0.0, hh * 0.28, wd * 0.5 + 0.02), m_gold)
	MeshKit.box(_body, Vector3(len * 0.72, 0.10, 0.06), Vector3(0.0, hh * 0.28, -wd * 0.5 - 0.02), m_gold)
	# عرشه عقب بلند دوطبقه
	MeshKit.box(_body, Vector3(len * 0.20, 1.0, wd * 0.94), Vector3(-len * 0.32, _deck_y + 0.5, 0.0), m_deck)
	MeshKit.box(_body, Vector3(len * 0.16, 0.7, wd * 0.80), Vector3(-len * 0.34, _deck_y + 1.35, 0.0), m_deck_d)
	MeshKit.box(_body, Vector3(len * 0.17, 0.08, wd * 0.84), Vector3(-len * 0.34, _deck_y + 1.74, 0.0), m_dark)
	# عرشه جلو (سینه‌گاه) با توپ کمان
	MeshKit.box(_body, Vector3(len * 0.13, 0.62, wd * 0.86), Vector3(len * 0.30, _deck_y + 0.31, 0.0), m_deck)
	MeshKit.cylinder(_body, 0.06, 0.10, 1.0, Vector3(len * 0.40, _deck_y + 0.55, 0.0), m_metal, Vector3(0.0, 0.0, -PI * 0.5), 8)
	# فانوس‌های عقب
	MeshKit.cylinder(_body, 0.04, 0.04, 0.4, Vector3(-len * 0.40, _deck_y + 1.98, wd * 0.2), m_mast, Vector3.ZERO, 5)
	MeshKit.sphere(_body, 0.14, Vector3(-len * 0.40, _deck_y + 2.26, wd * 0.2), m_lantern, -1.0, 8)
	MeshKit.cylinder(_body, 0.04, 0.04, 0.4, Vector3(-len * 0.40, _deck_y + 1.98, -wd * 0.2), m_mast, Vector3.ZERO, 5)
	MeshKit.sphere(_body, 0.14, Vector3(-len * 0.40, _deck_y + 2.26, -wd * 0.2), m_lantern, -1.0, 8)
	# سه دکل: جلو، اصلی (بلندترین، دوطبقه)، عقب
	var mh := sim.mast_h
	_add_mast(_body, len * 0.26, mh * 0.78, w * 1.15, mh * 0.30, 2, m_mast, m_sail, m_dark, m_rope, len, w, false)
	_add_mast(_body, 0.0, mh, w * 1.50, mh * 0.38, 2, m_mast, m_sail, m_dark, m_rope, len, w)
	_add_mast(_body, -len * 0.30, mh * 0.72, w * 1.05, mh * 0.28, 1, m_mast, m_sail, m_dark, m_rope, len, w)
	# ردیف توپ‌های سنگین دو طرف + توپ‌های عرشه جلو
	_add_cannons(_body, 5, len, w, m_dark, m_metal)
	_add_cannons(_body, 1, len * 0.9, w * 0.9, m_dark, m_metal, true)
	# سکان و دماغهٔ کوبنده
	_rudder = MeshKit.box(_body, Vector3(0.12, hh * 0.9, w * 0.16), Vector3(-len * 0.47, -hh * 0.25, 0.0), m_dark)
	MeshKit.box(_body, Vector3(len * 0.06, 0.25, 0.28), Vector3(len * 0.55, 0.2, 0.0), m_metal)
	MeshKit.box(_body, Vector3(0.18, 0.8, w * 0.14), Vector3(len * 0.50, hh * 0.75, 0.0), m_gold)


## کشتی آتش‌زا: بدنهٔ چوبی قدیمی با دکل کوتاه و ظرف‌های آتش روی عرشه.
func _build_fire_ship(m_hull: Material, m_dark: Material, m_deck: Material, m_deck_d: Material, m_mast: Material, m_sail: Material, m_metal: Material, m_gold: Material, m_rope: Material, m_lantern: Material) -> void:
	var len := sim.length
	var w := sim.width
	var hh := 1.1 + w * 0.24
	_body = _make_hull(len, w, hh, m_hull, m_dark, m_deck, m_deck_d, 1.1, len * 0.06)
	var wd := w * 0.70
	var mh := sim.mast_h
	_add_mast(_body, -len * 0.06, mh, w * 1.15, mh * 0.40, 1, m_mast, m_sail, m_dark, m_rope, len, w)
	# ظرف‌های آتش روی عرشه
	var m_fire := MeshKit.emissive_material(Color(1.0, 0.45, 0.12), 2.4)
	for i in 3:
		var cx := -len * 0.18 + float(i) * len * 0.18
		var cz := (0.0 if i == 1 else (wd * 0.22 if i == 0 else -wd * 0.22))
		MeshKit.cylinder(_body, 0.16, 0.20, 0.45, Vector3(cx, _deck_y + 0.22, cz), m_metal, Vector3.ZERO, 8)
		MeshKit.cylinder(_body, 0.0, 0.14, 0.55, Vector3(cx, _deck_y + 0.55, cz), m_fire, Vector3.ZERO, 6)
	_rudder = MeshKit.box(_body, Vector3(0.09, hh * 0.75, w * 0.14), Vector3(-len * 0.49, -hh * 0.2, 0.0), m_dark)
	MeshKit.box(_body, Vector3(len * 0.06, 0.22, 0.26), Vector3(len * 0.52, _deck_y * 0.2, 0.0), m_metal)

func _build_crew(deck_col: Color, hull_col: Color) -> void:
	var n := clampi(int(ceil(float(sim.crew) / 4.0)), 3, 8)
	var len := sim.length
	var w := sim.width
	_crew_scale = clampf(w * 0.24, 0.72, 1.15)
	var shirt_col := Color(0.86, 0.83, 0.74) if sim.is_player else Color(0.52, 0.28, 0.24)
	var m_shirt := MeshKit.material(shirt_col, 0.92)
	var m_pants := MeshKit.material(hull_col.darkened(0.15), 0.92)
	var m_skin := MeshKit.material(Color(0.72, 0.52, 0.38), 0.85)
	var m_hat := MeshKit.material(Color(0.28, 0.20, 0.14), 0.9)
	var y_base := _deck_y + 0.02
	for i in n:
		var node := Node3D.new()
		node.name = "Crew%d" % i
		_body.add_child(node)
		var cs := _crew_scale
		MeshKit.cylinder(node, 0.13 * cs, 0.19 * cs, 0.46 * cs, Vector3(0.0, 0.23 * cs, 0.0), m_pants, Vector3.ZERO, 6)
		MeshKit.cylinder(node, 0.18 * cs, 0.15 * cs, 0.42 * cs, Vector3(0.0, 0.66 * cs, 0.0), m_shirt, Vector3.ZERO, 6)
		MeshKit.sphere(node, 0.14 * cs, Vector3(0.0, 1.00 * cs, 0.0), m_skin, -1.0, 8)
		MeshKit.cylinder(node, 0.15 * cs, 0.16 * cs, 0.09 * cs, Vector3(0.0, 1.11 * cs, 0.0), m_hat, Vector3.ZERO, 8)
		var zone_fore := i % 2 == 0
		var x_min := (len * 0.14) if zone_fore else (-len * 0.33)
		var x_max := (len * 0.34) if zone_fore else (-len * 0.11)
		var lane := float(i % 3) - 1.0
		var z := lane * w * 0.16
		var x := x_min + (x_max - x_min) * fposmod(float(i) * 0.37 + 0.15, 1.0)
		var dir := 1.0 if i % 2 == 0 else -1.0
		node.position = Vector3(x, y_base, z)
		_crew.append({
			"node": node, "x_min": x_min, "x_max": x_max, "z": z, "y_base": y_base,
			"speed": 0.30 + 0.08 * float(i % 4), "dir": dir, "phase": float(i) * 1.7,
			"worker": i % 3 == 2, "home": Vector3(x, y_base, z),
		})


func _build_flames() -> void:
	var m_fire := MeshKit.emissive_material(Color(1.0, 0.45, 0.10), 2.2)
	var m_core := MeshKit.emissive_material(Color(1.0, 0.85, 0.30), 2.6)
	var len := sim.length
	var w := sim.width
	var spots := [
		Vector3(-len * 0.14, _deck_y + 0.05, w * 0.12),
		Vector3(len * 0.06, _deck_y + 0.10, -w * 0.10),
		Vector3(-len * 0.28, _deck_y + 0.10, -w * 0.06),
	]
	for i in spots.size():
		var node := Node3D.new()
		node.name = "Flame%d" % i
		_body.add_child(node)
		node.position = spots[i]
		MeshKit.cylinder(node, 0.0, 0.24, 0.95, Vector3(0.0, 0.45, 0.0), m_fire, Vector3.ZERO, 6)
		MeshKit.cylinder(node, 0.0, 0.13, 0.55, Vector3(0.0, 0.30, 0.0), m_core, Vector3.ZERO, 5)
		node.visible = false
		node.scale = Vector3.ONE * (0.75 + 0.12 * float(i))
		_flames.append({"node": node, "phase": float(i) * 2.1})


func _apply_state_visuals() -> void:
	if sim == null or not _built:
		return
	var sunk := sim.sunk
	var sr := sim.component_ratio("sail")
	var trim := clampf(_trim_anim, 0.0, 1.0) if not sunk else 0.0
	var sail_visible := trim > 0.04 and sr > 0.03 and not sunk
	for g in _sail_groups:
		var node: Node3D = g["node"]
		node.visible = sail_visible
		if sail_visible:
			node.scale = Vector3(1.0, maxf(0.06, trim * (0.55 + 0.45 * sr)), 0.55 + 0.45 * sr)
	for roll in _sail_rolls:
		var rnode: MeshInstance3D = roll
		rnode.visible = sr > 0.03 and not sunk
		var r := lerpf(0.24, 0.055, trim)
		rnode.scale = Vector3(r * (0.7 + 0.3 * sr), 1.0, r * (0.7 + 0.3 * sr))
	if _rudder != null:
		_rudder.visible = sim.component_ratio("rudder") > 0.05
		_rudder.rotation.z = (1.0 - sim.component_ratio("rudder")) * 0.6
	# شکستن دکل: وقتی بادبان به‌اندازهٔ کافی آسیب دید، دکل خم می‌شود و قطعه می‌افتد.
	var sail_ratio := sim.component_ratio("sail")
	if sail_ratio <= 0.12 and not _mast_broken and not sim.sunk:
		_mast_broken = true
		_mast_fall_t = 0.0
		for m in _masts:
			if m is Node3D:
				(m as Node3D).rotation.x = 1.15
		# قطعهٔ افتاده
		var piece := MeshInstance3D.new()
		piece.mesh = BoxMesh.new()
		(piece.mesh as BoxMesh).size = Vector3(1.2, 0.25, 0.6)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.42, 0.30, 0.18)
		pmat.roughness = 0.9
		piece.material_override = pmat
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.position = Vector3(0.0, _deck_y + 1.0, 0.0)
		_body.add_child(piece)
		_falling_pieces.append({"node": piece, "vel": Vector3(0.0, 0.0, 0.0), "t": 0.0})
	# انیمیشن افتادن قطعات
	var i := 0
	while i < _falling_pieces.size():
		var fp: Dictionary = _falling_pieces[i]
		var n: Node3D = fp["node"]
		if not is_instance_valid(n):
			_falling_pieces.remove_at(i)
			continue
		fp["t"] = float(fp["t"]) + 0.016
		fp["vel"] = (fp["vel"] as Vector3) + Vector3(0, -9.8 * 0.016, 0)
		n.position += (fp["vel"] as Vector3) * 0.016
		if float(fp["t"]) > 0.6 and n.position.y < 0.5:
			# splash
			var ring := MeshInstance3D.new()
			ring.mesh = SphereMesh.new()
			(ring.mesh as SphereMesh).radius = 0.8
			(ring.mesh as SphereMesh).height = 0.15
			var rmat := StandardMaterial3D.new()
			rmat.albedo_color = Color(0.88, 0.95, 0.98, 0.6)
			rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ring.material_override = rmat
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring.position = Vector3(n.position.x, 0.1, n.position.z)
			_body.add_child(ring)
			ring.scale = Vector3(1.4, 0.12, 1.4)
			n.queue_free()
			_falling_pieces.remove_at(i)
			continue
		i += 1
	# خم شدن دکل در صورت آسیب متوسط
	if sail_ratio <= 0.5 and sail_ratio > 0.12:
		for m in _masts:
			if m is Node3D:
				(m as Node3D).rotation.x = lerpf(0.0, 0.6, 1.0 - sail_ratio * 2.0)
	# سلاح‌ها: نمای آسیب‌دیده و از کارافتادگی (خم/افتاده) و پنهان‌سازی در نابودی
	var weapon_ratio := sim.component_ratio("weapon")
	var has_weapon := sim.max_component_hp("weapon") > 0.0
	for entry in _weapon_nodes:
		var node: Node3D = entry["root"]
		var cls: String = str(entry.get("class", ""))
		if not sim.alive:
			node.visible = false
			continue
		if not has_weapon:
			# دژکوب سلاح شلیک ندارد؛ نوک همیشه سالم
			node.visible = true
			node.rotation.x = 0.0
			continue
		if weapon_ratio <= 0.05:
			# نابودشده: افتاده و شکسته
			node.visible = true
			node.rotation.x = 1.35
			node.position.y = _deck_y - 0.15
		else:
			node.visible = true
			node.position.y = _deck_y
			if weapon_ratio <= 0.5:
				node.rotation.x = (0.5 - weapon_ratio) * 1.1
			else:
				node.rotation.x = 0.0
	# طناب پاره: طناب‌های نگه‌دارنده کج/پنهان
	var rope_ratio := sim.component_ratio("rope")
	for rn in _rope_nodes:
		if rn is MeshInstance3D:
			var rnode := rn as MeshInstance3D
			rnode.visible = sim.alive and rope_ratio > 0.05
			if rope_ratio <= 0.5 and rope_ratio > 0.05:
				rnode.scale.y = 0.5 + rope_ratio
		# دکل کج/شکسته بر اساس آسیب دکل
	var mast_ratio := sim.component_ratio("mast")
	for m in _masts:
		if m is Node3D:
			(m as Node3D).visible = mast_ratio > 0.05
			if mast_ratio <= 0.05:
				continue
			var tilt := (1.0 - mast_ratio) * 0.7
			(m as Node3D).rotation.x = tilt
	for c in _crew:
		(c["node"] as Node3D).visible = sim.alive
	var burning := (sim.fire_active or sim.burn_time_left > 0.0) and sim.alive
	for f in _flames:
		(f["node"] as Node3D).visible = burning


func _process(delta: float) -> void:
	if sim == null:
		return
	_phase += delta
	position = Vector3(sim.pos.x, 0.0, sim.pos.y)
	rotation.y = -sim.heading
	var trim_target := sim.sail_trim() if sim.alive else 0.0
	_trim_anim = lerpf(_trim_anim, trim_target, clampf(delta * 3.5, 0.0, 1.0))
	_hit_recoil = maxf(0.0, _hit_recoil - delta * 0.9)
	_update_health_bar()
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
	_body.position.y = 0.55 + sin(_phase * 1.7 + sim.pos.x * 0.06) * bob
	_body.rotation.x = sin(_phase * 1.4 + sim.pos.y * 0.05) * bob * 0.9 - _turn_lean + sin(_phase * 42.0) * _hit_recoil
	_body.rotation.z = sin(_phase * 1.1 + sim.pos.x * 0.04) * bob * 0.6 + sin(_phase * 37.0) * _hit_recoil * 0.6
	for g in _sail_groups:
		var node: Node3D = g["node"]
		if node.visible:
			node.rotation.y = sin(_phase * 1.9 + sim.pos.x * 0.1) * 0.035 * sim.sail_trim()
	if _flag != null:
		_flag.rotation.y = sin(_phase * 3.2 + sim.pos.x * 0.2) * 0.18
		_flag.position.z = sin(_phase * 2.6 + sim.pos.x * 0.15) * 0.05
	_update_crew(delta)
	_update_flames()
	_update_weapons(delta)
	_apply_state_visuals()


func _update_crew(delta: float) -> void:
	if not sim.alive:
		return
	for c in _crew:
		var node: Node3D = c["node"]
		var ph: float = float(c["phase"]) + _phase * 2.2
		var yb: float = float(c["y_base"])
		if bool(c["worker"]):
			node.position.y = yb + absf(sin(ph)) * 0.05
			node.rotation.z = sin(ph * 0.9) * 0.16
			node.rotation.y = PI * 0.5 * float(c["dir"])
		else:
			var x: float = node.position.x + float(c["dir"]) * float(c["speed"]) * delta
			var x_min: float = c["x_min"]
			var x_max: float = c["x_max"]
			if x > x_max:
				x = x_max
				c["dir"] = -1.0
			elif x < x_min:
				x = x_min
				c["dir"] = 1.0
			node.position = Vector3(x, yb + absf(sin(ph)) * 0.045, float(c["z"]))
			node.rotation.y = PI * 0.5 if float(c["dir"]) > 0.0 else -PI * 0.5
			node.rotation.z = 0.0


func _update_weapons(delta: float) -> void:
	if not sim.alive:
		return
	for entry in _weapon_nodes:
		var root: Node3D = entry["root"]
		var arm: Node3D = entry.get("arm", null)
		var cls: String = str(entry.get("class", ""))
		# هدف‌گیری: چرخش سلاح به سمت هدف با محدودیت زاویه
		if sim.target != null and sim.target.alive:
			var world_angle := atan2(sim.target.pos.x - sim.pos.x, sim.target.pos.y - sim.pos.y)
			var rel := wrapf(world_angle - sim.heading, -PI, PI)
			rel = clampf(rel, -0.65, 0.65)
			root.rotation.y = lerpf(root.rotation.y, rel, clampf(delta * 4.0, 0.0, 1.0))
		# بارگذاری: پیشرفت بر اساس زمان بارگذاری داده (با اثر آسیب)
		var progress := 0.0
		if sim.weapons.size() > 0:
			var pr := sim.weapon_reload_progress(0)
			progress = float(pr.get("ratio", 0.0))
		if cls == "ship_catapult" and arm != null:
			arm.rotation.z = lerpf(0.9, 0.35, progress)
		elif cls == "ship_ballista":
			# کشیدن بازوی بالستیک: چرخش بازوها با پیشرفت
			for ch in root.get_children():
				if ch.name == "BallistaArms":
					ch.rotation.x = lerpf(0.6, 0.0, progress)
		elif cls == "ship_rocketship":
			# پر شدن لانچر: راکت‌ها با پیشرفت بارگذاری بزرگ می‌شوند
			var rlist: Array = entry.get("rockets", [])
			for rnode in rlist:
				if rnode is Node3D:
					var rr: Node3D = rnode
					rr.scale.y = lerpf(0.35, 1.0, progress)
					rr.visible = progress > 0.05


func _update_flames() -> void:
	if not sim.alive or sim.burn_time_left <= 0.0:
		return
	for f in _flames:
		var node: Node3D = f["node"]
		var ph: float = float(f["phase"]) + _phase * 9.0
		node.scale.y = 0.85 + 0.28 * sin(ph)
		node.rotation.y = _phase * 1.5 + float(f["phase"])


## سلاح‌های روی عرشه: مدل سه‌بعدی با جای ثابت و گرهٔ هدف‌گیری.
func _add_weapon_visuals(m_metal: Material, m_dark: Material, m_gold: Material, m_rope: Material, m_deck: Material, m_deck_d: Material) -> void:
	if _body == null or sim == null:
		return
	var len := sim.length
	var w := sim.width
	var wd := w * 0.70
	var cls := sim.ship_class
	var m_wood := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", Color(0.52, 0.36, 0.22), 1.0, 0.0, Vector3(2, 2, 1))
	var m_wood_dark := MeshKit.pbr_material("res://assets/textures/pbr/wood_diff.jpg", "res://assets/textures/pbr/wood_nor.jpg", "res://assets/textures/pbr/wood_rough.jpg", "", "res://assets/textures/pbr/wood_ao.jpg", Color(0.34, 0.24, 0.14), 1.0, 0.0, Vector3(2, 2, 1))
	var m_iron := MeshKit.pbr_material("res://assets/textures/pbr/metal_diff.jpg", "res://assets/textures/pbr/metal_nor.jpg", "res://assets/textures/pbr/metal_rough.jpg", "res://assets/textures/pbr/metal_metal.jpg", "res://assets/textures/pbr/metal_ao.jpg", Color(0.55, 0.55, 0.58), 1.0, 1.0, Vector3(2, 2, 1))
	var m_brass := MeshKit.pbr_material("res://assets/textures/pbr/metal_diff.jpg", "res://assets/textures/pbr/metal_nor.jpg", "res://assets/textures/pbr/metal_rough.jpg", "res://assets/textures/pbr/metal_metal.jpg", "res://assets/textures/pbr/metal_ao.jpg", Color(0.78, 0.62, 0.28), 0.6, 1.0, Vector3(2, 2, 1))
	var root := Node3D.new()
	root.name = "WeaponSystem"
	_body.add_child(root)
	root.position = Vector3(0.0, _deck_y, 0.0)
	var arm: Node3D = null
	var rockets: Array = []
	match cls:
		"ship_steamboat":
			# چهار توپ سنگین روی عرشه با گاری چوبی و لولهٔ فلزی
			for side in [-1.0, 1.0]:
				for i in 2:
					var cx: float = -len * 0.12 + float(i) * len * 0.22
					var cz: float = float(side) * wd * 0.30
					var carriage := MeshKit.box(root, Vector3(1.1, 0.22, 0.75), Vector3(cx, 0.11, cz), m_wood)
					carriage.name = "CannonCarriage"
					var wheel1 := MeshKit.cylinder(root, 0.16, 0.16, 0.06, Vector3(cx - 0.32, 0.05, cz + 0.32), m_wood_dark, Vector3(PI * 0.5, 0.0, 0.0), 8)
					wheel1.name = "Wheel"
					var wheel2 := MeshKit.cylinder(root, 0.16, 0.16, 0.06, Vector3(cx + 0.32, 0.05, cz + 0.32), m_wood_dark, Vector3(PI * 0.5, 0.0, 0.0), 8)
					wheel2.name = "Wheel"
					var wheel3 := MeshKit.cylinder(root, 0.16, 0.16, 0.06, Vector3(cx - 0.32, 0.05, cz - 0.32), m_wood_dark, Vector3(PI * 0.5, 0.0, 0.0), 8)
					wheel3.name = "Wheel"
					var wheel4 := MeshKit.cylinder(root, 0.16, 0.16, 0.06, Vector3(cx + 0.32, 0.05, cz - 0.32), m_wood_dark, Vector3(PI * 0.5, 0.0, 0.0), 8)
					wheel4.name = "Wheel"
					var barrel := MeshKit.cylinder(root, 0.10, 0.15, 1.5, Vector3(cx, 0.30, cz + side * 0.15), m_iron, Vector3(PI * 0.5, 0.0, 0.0), 10)
					barrel.name = "SteamCannon"
					MeshKit.cylinder(root, 0.12, 0.12, 0.2, Vector3(cx, 0.30, cz + side * 0.95), m_brass, Vector3(PI * 0.5, 0.0, 0.0), 8)
			# زوبین سنگین مرکزی
			var harp_base := MeshKit.box(root, Vector3(0.9, 0.28, 0.9), Vector3(0.0, 0.14, 0.0), m_wood)
			harp_base.name = "HarpoonBase"
			var harp_arm := MeshKit.cylinder(root, 0.05, 0.08, 2.4, Vector3(0.0, 0.40, 0.0), m_iron, Vector3(PI * 0.5, 0.0, 0.0), 8)
			harp_arm.name = "HeavyHarpoon"
		"ship_ballista":
			var base_b := MeshKit.box(root, Vector3(2.0, 0.40, 0.6), Vector3(0.0, 0.20, 0.0), m_wood)
			base_b.name = "BallistaBase"
			MeshKit.box(root, Vector3(0.4, 0.25, 0.4), Vector3(-0.6, 0.45, 0.0), m_wood_dark)
			MeshKit.box(root, Vector3(0.4, 0.25, 0.4), Vector3(0.6, 0.45, 0.0), m_wood_dark)
			var arms := Node3D.new()
			arms.name = "BallistaArms"
			root.add_child(arms)
			arms.position = Vector3(0.0, 0.45, 0.0)
			MeshKit.cylinder(arms, 0.04, 0.06, 1.6, Vector3(0.0, 0.0, 0.5), m_wood_dark, Vector3(0.0, 0.0, 0.0), 6)
			MeshKit.cylinder(arms, 0.04, 0.06, 1.6, Vector3(0.0, 0.0, -0.5), m_wood_dark, Vector3(0.0, 0.0, 0.0), 6)
			var bolt := MeshKit.cylinder(root, 0.05, 0.09, 2.6, Vector3(0.0, 0.42, 0.0), m_iron, Vector3(PI * 0.5, 0.0, 0.0), 8)
			bolt.name = "BallistaBolt"
			# طناب کشش
			var r1 := MeshKit.cylinder(root, 0.012, 0.012, 1.2, Vector3(-0.7, 0.30, 0.0), m_rope, Vector3(0.0, 0.0, 0.35), 5)
			var r2 := MeshKit.cylinder(root, 0.012, 0.012, 1.2, Vector3(0.7, 0.30, 0.0), m_rope, Vector3(0.0, 0.0, -0.35), 5)
			_rope_nodes.append(r1)
			_rope_nodes.append(r2)
		"ship_catapult":
			var base_c := MeshKit.box(root, Vector3(1.0, 0.30, 1.6), Vector3(0.0, 0.15, 0.0), m_wood)
			base_c.name = "CatapultBase"
			MeshKit.box(root, Vector3(0.3, 0.4, 0.3), Vector3(-0.35, 0.35, 0.6), m_wood_dark)
			MeshKit.box(root, Vector3(0.3, 0.4, 0.3), Vector3(0.35, 0.35, 0.6), m_wood_dark)
			MeshKit.box(root, Vector3(0.3, 0.4, 0.3), Vector3(-0.35, 0.35, -0.6), m_wood_dark)
			MeshKit.box(root, Vector3(0.3, 0.4, 0.3), Vector3(0.35, 0.35, -0.6), m_wood_dark)
			arm = Node3D.new()
			arm.name = "CatapultArm"
			root.add_child(arm)
			arm.position = Vector3(0.0, 0.30, 0.0)
			var beam := MeshKit.cylinder(arm, 0.09, 0.13, 3.0, Vector3(0.0, 0.7, 0.0), m_wood_dark, Vector3(0.0, 0.0, 0.35), 8)
			beam.name = "CatapultBeam"
			# کاسهٔ پرتاب
			MeshKit.box(arm, Vector3(0.5, 0.12, 0.5), Vector3(0.0, 2.0, 0.0), m_wood)
			# طناب کشش
			var cr1 := MeshKit.cylinder(arm, 0.015, 0.015, 1.6, Vector3(-0.4, 1.2, 0.0), m_rope, Vector3(0.0, 0.0, 0.3), 5)
			var cr2 := MeshKit.cylinder(arm, 0.015, 0.015, 1.6, Vector3(0.4, 1.2, 0.0), m_rope, Vector3(0.0, 0.0, -0.3), 5)
			_rope_nodes.append(cr1)
			_rope_nodes.append(cr2)
		"ship_rocketship":
			for i in 2:
				for j in 2:
					var lx := -len * 0.08 + float(i) * len * 0.16
					var lz := -wd * 0.12 + float(j) * wd * 0.24
					var launcher := MeshKit.box(root, Vector3(1.0, 0.28, 0.30), Vector3(lx, 0.14, lz), m_wood)
					launcher.name = "RocketLauncher"
					# ریل فلزی
					MeshKit.box(root, Vector3(1.0, 0.04, 0.06), Vector3(lx, 0.30, lz - 0.10), m_iron)
					MeshKit.box(root, Vector3(1.0, 0.04, 0.06), Vector3(lx, 0.30, lz + 0.10), m_iron)
					# راکت درون لانچر
					var rocket := MeshKit.cylinder(root, 0.04, 0.06, 0.7, Vector3(lx, 0.32, lz), m_iron, Vector3(PI * 0.5, 0.0, 0.0), 6)
					rocket.name = "Rocket"
					rockets.append(rocket)
		"ship_ram":
			# نوک فلزی تقویت‌شده روی دماغه (روی بدنه)
			var ram_base := MeshKit.box(root, Vector3(0.6, 0.5, 0.7), Vector3(len * 0.52, -_deck_y + 0.25, 0.0), m_iron)
			ram_base.name = "RamBase"
			var ram_tip := MeshKit.box(root, Vector3(0.25, 0.35, 0.45), Vector3(len * 0.58, -_deck_y + 0.30, 0.0), m_iron)
			ram_tip.name = "RamTip"
			MeshKit.box(root, Vector3(0.12, 0.12, 0.30), Vector3(len * 0.55, -_deck_y + 0.55, 0.0), m_brass)
		_:
			pass
	_weapon_nodes.append({"root": root, "arm": arm, "class": cls, "rockets": rockets})
	if arm != null:
		arm.rotation.z = 0.35
