extends Node3D
signal voyage_finished(result: Dictionary)
const SHIP_SCENE := preload("res://scenes/ships/Ship.tscn")
const SHOT_SPEED := 85.0
const SHOT_MIN_TIME := 0.20
const SHOT_MAX_TIME := 0.95
const FX_GRAVITY := 10.0
const FX_MAX_LIFETIME := 2.0

var session: VoyageSession = null
var _player_view = null
var _enemy_views: Array = []
var _ship_views: Array = []
var _audio = null
var _shake := 0.0
var _fx_root: Node3D = null
var _proj_root: Node3D = null
var _projectiles: Array = []
var _effects: Array = []
var _effect_pool: Array = []
const EFFECT_POOL_CAP := 256
var _proj_meshes := {}
var _fx_mats := {}
var projectiles_spawned_total := 0
var effects_spawned_total := 0
var _fx_rng := RandomNumberGenerator.new()

func ship_views() -> Array:
	var out := []
	if _player_view != null:
		out.append(_player_view)
	for v in _enemy_views:
		out.append(v)
	return out
func _view_for_id(sim_id: String):
	for v in ship_views():
		if v.sim != null and v.sim.id == sim_id:
			return v
	return null

func _fx_material(color: Color, emissive := false) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), str(emissive)]
	if _fx_mats.has(key):
		return _fx_mats[key]
	var m := MeshKit.material(color, 0.6, 0.0)
	if emissive:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 2.0
	_fx_mats[key] = m
	return m


func _acquire_effect_node(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var node: MeshInstance3D = null
	if not _effect_pool.is_empty():
		node = _effect_pool.pop_back()
	if node == null or not is_instance_valid(node):
		node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = true
	return node


func _release_effect_node(node: MeshInstance3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.visible = false
	if _effect_pool.size() < EFFECT_POOL_CAP:
		_effect_pool.append(node)
	else:
		node.queue_free()

func _on_shot_fired(info: Dictionary) -> void:
	if _proj_root == null or session == null:
		return
	var from2: Vector2 = info.get("from", Vector2.ZERO)
	var to2: Vector2 = info.get("to", from2)
	var target_sim: ShipSim = null
	var target_id := str(info.get("target", ""))
	for e in session.enemies:
		if e.id == target_id:
			target_sim = e
	if session.player != null and session.player.id == target_id:
		target_sim = session.player
	var from := Vector3(from2.x, 2.2, from2.y)
	var to := Vector3(to2.x, 1.4, to2.y)
	var hit := bool(info.get("hit", false))
	if not hit:
		var off := _fx_rng.randf_range(3.0, 8.0)
		var ang := _fx_rng.randf_range(0.0, TAU)
		to = Vector3(to2.x + cos(ang) * off, 0.15, to2.y + sin(ang) * off)
	var weapon_key := str(info.get("weapon_key", "bow"))
	var is_player := bool(info.get("is_player", true))
	if _audio != null:
		_audio.play_sfx("cannon" if weapon_key in ["cannon", "catapult", "boulder", "heavy_harpoon"] else "shoot")
		if hit:
			_audio.play_sfx("hit_wood")
	var node := _make_projectile_node(weapon_key, is_player, float(info.get("damage", 0.0)))
	_proj_root.add_child(node)
	node.position = from
	var dist := from.distance_to(to)
	var dur := clampf(dist / SHOT_SPEED + 0.12, SHOT_MIN_TIME, SHOT_MAX_TIME)
	var arc := 0.0
	if weapon_key in ["catapult", "fire_pot", "boulder"]:
		arc = 2.5 + dist * 0.035
	elif not (weapon_key in ["harpoon", "heavy_harpoon"]):
		arc = 0.5 + dist * 0.008
	_projectiles.append({
		"node": node, "from": from, "to": to, "last_to": to, "t": 0.0, "dur": dur, "arc": arc,
		"info": info, "target_sim": target_sim, "target_view": _view_for_id(target_id), "started": from,
	})
	projectiles_spawned_total += 1
	_spawn_smoke_burst(from, 4, 0.55, 1.0, 14.0)
	# شعلهٔ دهانهٔ سلاح
	var flash := _acquire_effect_node(_proj_meshes["sphere"], _fx_material(Color(1.0, 0.85, 0.45), true))
	flash.position = from
	flash.scale = Vector3.ONE * 0.6
	_proj_root.add_child(flash)
	_effects.append({"node": flash, "vel": Vector3.ZERO, "life": 0.18, "max_life": 0.18, "size": 0.6, "grow": 2.0, "gravity": 0.0, "kind": "ring"})
	effects_spawned_total += 1
	# نور لحظه‌ای
	var fl := OmniLight3D.new()
	fl.position = from
	fl.light_color = Color(1.0, 0.75, 0.35)
	fl.light_energy = 3.0
	fl.omni_range = 25.0
	fl.shadow_enabled = false
	_proj_root.add_child(fl)
	var ft := get_tree().create_timer(0.15)
	ft.timeout.connect(func():
		if is_instance_valid(fl):
			fl.queue_free()
	)
func _spawn_smoke_burst(pos: Vector3, count: int, size: float, life: float, drift: float) -> void:
	count = maxi(1, int(round(float(count) * QualitySettings.new().effect_scale())))
	var mat := _fx_material(Color(0.62, 0.62, 0.62))
	for i in count:
		var mi := _acquire_effect_node(_proj_meshes["sphere"], mat)
		var s := size * _fx_rng.randf_range(0.7, 1.4)
		mi.scale = Vector3.ONE * s
		mi.position = pos + Vector3(_fx_rng.randf_range(-0.4, 0.4), _fx_rng.randf_range(-0.1, 0.4), _fx_rng.randf_range(-0.4, 0.4))
		_fx_root.add_child(mi)
		_effects.append({
			"node": mi, "vel": Vector3(_fx_rng.randf_range(-drift, drift) * 0.25, _fx_rng.randf_range(1.4, 3.0), _fx_rng.randf_range(-drift, drift) * 0.25),
			"life": life * _fx_rng.randf_range(0.7, 1.25), "max_life": life, "size": s, "grow": 1.0,
			"gravity": -0.4, "kind": "smoke",
		})
		effects_spawned_total += 1
func _spawn_dust_burst(pos: Vector3, count: int, size: float, life: float) -> void:
	count = maxi(1, int(round(float(count) * QualitySettings.new().effect_scale())))
	var mat := _fx_material(Color(0.66, 0.54, 0.38))
	for i in count:
		var mi := _acquire_effect_node(_proj_meshes["sphere"], mat)
		var s := size * _fx_rng.randf_range(0.7, 1.4)
		mi.scale = Vector3.ONE * s
		mi.position = pos + Vector3(_fx_rng.randf_range(-0.5, 0.5), _fx_rng.randf_range(0.0, 0.4), _fx_rng.randf_range(-0.5, 0.5))
		_fx_root.add_child(mi)
		_effects.append({
			"node": mi, "vel": Vector3(_fx_rng.randf_range(-2.6, 2.6), _fx_rng.randf_range(1.0, 2.6), _fx_rng.randf_range(-2.6, 2.6)),
			"life": life * _fx_rng.randf_range(0.7, 1.3), "max_life": life, "size": s, "grow": 1.0,
			"gravity": 2.2, "kind": "dust",
		})
		effects_spawned_total += 1
func _make_projectile_node(weapon_key: String, is_player: bool, damage: float) -> Node3D:
	var node := Node3D.new()
	node.name = "Shot"
	var sphere: Mesh = _proj_meshes["sphere"]
	var box: Mesh = _proj_meshes["box"]
	var cyl: Mesh = _proj_meshes["cyl"]
	var mat_wood := _fx_material(Color(0.40, 0.28, 0.16) if is_player else Color(0.42, 0.16, 0.12))
	var mat_iron := _fx_material(Color(0.30, 0.32, 0.35), false)
	if weapon_key in ["catapult", "boulder"] or (not is_player and damage >= 100.0):
		var rock := MeshInstance3D.new()
		rock.mesh = sphere
		rock.material_override = _fx_material(Color(0.32, 0.31, 0.30))
		rock.scale = Vector3.ONE * 0.75
		node.add_child(rock)
	elif weapon_key == "fire_pot":
		var pot := MeshInstance3D.new()
		pot.mesh = sphere
		pot.material_override = _fx_material(Color(1.0, 0.45, 0.10), true)
		pot.scale = Vector3.ONE * 0.66
		node.add_child(pot)
	else:
		var long_shot := weapon_key in ["harpoon", "heavy_harpoon"]
		var length := 2.0 if long_shot else 1.15
		var thick := 0.11 if long_shot else 0.085
		var shaft := MeshInstance3D.new()
		shaft.mesh = cyl
		shaft.material_override = mat_wood
		shaft.scale = Vector3(thick, length, thick)
		shaft.position = Vector3(0.0, -length * 0.5, 0.0)
		node.add_child(shaft)
		var tip := MeshInstance3D.new()
		tip.mesh = sphere
		tip.material_override = mat_iron if long_shot else mat_wood
		tip.scale = Vector3(thick * 1.8, thick * 3.0, thick * 1.8)
		tip.position = Vector3(0.0, 0.10, 0.0)
		node.add_child(tip)
		if not long_shot:
			var fletch := MeshInstance3D.new()
			fletch.mesh = box
			fletch.material_override = _fx_material(Color(0.86, 0.84, 0.78) if is_player else Color(0.65, 0.20, 0.16))
			fletch.scale = Vector3(0.16, 0.28, 0.03)
			fletch.position = Vector3(0.0, -length * 0.92, 0.0)
			node.add_child(fletch)
	return node
func _update_projectiles(delta: float) -> void:
	if _projectiles.is_empty():
		return
	var keep := []
	for p in _projectiles:
		var node: Node3D = p["node"]
		if not is_instance_valid(node):
			continue
		var target_sim: ShipSim = p["target_sim"]
		if target_sim != null and target_sim.alive:
			if bool(p["info"].get("hit", false)):
				p["to"] = Vector3(target_sim.pos.x, 1.4, target_sim.pos.y)
		p["t"] = float(p["t"]) + delta
		var dur: float = float(p["dur"])
		var u := clampf(float(p["t"]) / dur, 0.0, 1.0)
		var a: Vector3 = p["from"]
		var b: Vector3 = p["to"]
		var pos := a.lerp(b, u) + Vector3(0.0, sin(u * PI) * float(p["arc"]), 0.0)
		var prev := node.position
		node.position = pos
		var dir := pos - prev
		if dir.length_squared() > 0.000001:
			node.quaternion = Quaternion(Vector3.UP, dir.normalized())
		var hit_obs := WorldLayout.obstacle_at(session.obstacles, pos)
		if not hit_obs.is_empty():
			_spawn_rock_impact(pos)
			node.queue_free()
			continue
		if u >= 1.0:
			_spawn_impact(p)
			node.queue_free()
		else:
			keep.append(p)
	_projectiles = keep
func _spawn_rock_impact(pos: Vector3) -> void:
	_spawn_dust_burst(pos, 5, 0.45, 0.9)
	_spawn_smoke_burst(pos, 3, 0.6, 0.8, 8.0)
	_spawn_spark_burst(pos, Color(1.0, 0.85, 0.55), 4, 6.0, 0.35, 0.16)
	var player_pos := Vector3(session.player.pos.x, 0.0, session.player.pos.y)
	if pos.distance_to(player_pos) < 90.0:
		_shake = maxf(_shake, 0.10)
func _spawn_impact(p: Dictionary) -> void:
	var info: Dictionary = p["info"]
	var hit := bool(info.get("hit", false))
	var end_pos: Vector3 = p["to"]
	var is_player := bool(info.get("is_player", true))
	var player_pos := Vector3(session.player.pos.x, 0.0, session.player.pos.y)
	var near_player := end_pos.distance_to(player_pos) < 110.0
	if hit:
		var view = p["target_view"]
		if view != null and is_instance_valid(view) and view.has_method("flash_hit"):
			view.flash_hit()
		if view != null and is_instance_valid(view) and view.has_method("add_scorch_mark"):
			view.add_scorch_mark(end_pos)
		_spawn_spark_burst(end_pos, Color(1.0, 0.80, 0.35), 6, 7.0, 0.45, 0.22)
		_spawn_spark_burst(end_pos, Color(1.0, 0.95, 0.80), 3, 4.0, 0.30, 0.16)
		_spawn_dust_burst(end_pos, 4, 0.42, 0.9)
		_spawn_smoke_burst(end_pos, 4, 0.65, 1.3, 12.0)
		_spawn_spark_burst(end_pos, Color(1.0, 0.50, 0.12), 3, 4.5, 0.55, 0.26)
		# تراشهٔ چوب
		_spawn_wood_chips(end_pos, 6)
		if bool(info.get("burn", false)):
			_spawn_spark_burst(end_pos, Color(1.0, 0.40, 0.10), 7, 5.0, 0.75, 0.30)
			_spawn_smoke_burst(end_pos, 5, 0.8, 1.6, 10.0)
		if bool(info.get("explosion", false)):
			_spawn_spark_burst(end_pos, Color(1.0, 0.50, 0.12), 14, 11.0, 0.9, 0.45)
			_spawn_spark_burst(end_pos, Color(0.25, 0.24, 0.24), 6, 6.0, 1.1, 0.55)
			_spawn_smoke_burst(end_pos, 9, 1.0, 2.0, 14.0)
			# ستون آب
			var ccyl := CylinderMesh.new()
			ccyl.top_radius = 2.0
			ccyl.bottom_radius = 3.5
			ccyl.height = 1.0
			ccyl.radial_segments = 12
			ccyl.rings = 1
			var cmat := MeshKit.material(Color(0.85, 0.92, 0.98, 0.6), 1.0)
			cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var col := _acquire_effect_node(ccyl, cmat)
			col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			col.position = Vector3(end_pos.x, 0.5, end_pos.z)
			_fx_root.add_child(col)
			_effects.append({"node": col, "vel": Vector3(0.0, 6.0, 0.0), "life": 0.9, "max_life": 0.9, "size": 1.0, "grow": 0.0, "gravity": 8.0, "kind": "ring"})
			effects_spawned_total += 1
			# نور لحظه‌ای انفجار
			var el := OmniLight3D.new()
			el.position = end_pos + Vector3(0.0, 4.0, 0.0)
			el.light_color = Color(1.0, 0.7, 0.3)
			el.light_energy = 6.0
			el.omni_range = 80.0
			el.shadow_enabled = false
			_fx_root.add_child(el)
			var et := get_tree().create_timer(0.6)
			et.timeout.connect(func():
				if is_instance_valid(el):
					el.queue_free()
			)
			_shake = maxf(_shake, 0.55)
		elif near_player or not is_player:
			_shake = maxf(_shake, 0.28)
		else:
			_shake = maxf(_shake, 0.08)
	else:
		_spawn_splash(Vector3(end_pos.x, 0.12, end_pos.z))
		if near_player:
			_shake = maxf(_shake, 0.06)
func _spawn_wood_chips(pos: Vector3, count: int) -> void:
	count = maxi(1, int(round(float(count) * QualitySettings.new().effect_scale())))
	var mat := _fx_material(Color(0.55, 0.38, 0.22))
	for i in count:
		var mi := _acquire_effect_node(_proj_meshes["box"], mat)
		var s := _fx_rng.randf_range(0.12, 0.28)
		mi.scale = Vector3(s * 1.6, s * 0.4, s * 0.9)
		mi.position = pos + Vector3(_fx_rng.randf_range(-0.4, 0.4), _fx_rng.randf_range(0.0, 0.6), _fx_rng.randf_range(-0.4, 0.4))
		_fx_root.add_child(mi)
		var dir := Vector3(_fx_rng.randf_range(-1.0, 1.0), _fx_rng.randf_range(0.5, 1.5), _fx_rng.randf_range(-1.0, 1.0)).normalized()
		_effects.append({
			"node": mi, "vel": dir * _fx_rng.randf_range(3.0, 6.0), "life": _fx_rng.randf_range(0.6, 1.1), "max_life": 1.0,
			"size": s, "grow": 0.0, "gravity": FX_GRAVITY * 1.2, "kind": "spark",
		})
		effects_spawned_total += 1

func _spawn_spark_burst(pos: Vector3, color: Color, count: int, speed: float, life: float, size: float) -> void:
	count = maxi(1, int(round(float(count) * QualitySettings.new().effect_scale())))
	var mesh: Mesh = _proj_meshes["box"] if count > 5 else _proj_meshes["sphere"]
	var mat := _fx_material(color, color.r > 0.55)
	for i in count:
		var mi := _acquire_effect_node(mesh, mat)
		var s := size * _fx_rng.randf_range(0.7, 1.3)
		mi.scale = Vector3.ONE * s
		mi.position = pos + Vector3(_fx_rng.randf_range(-0.3, 0.3), _fx_rng.randf_range(-0.2, 0.3), _fx_rng.randf_range(-0.3, 0.3))
		_fx_root.add_child(mi)
		var dir := Vector3(_fx_rng.randf_range(-1.0, 1.0), _fx_rng.randf_range(0.2, 1.2), _fx_rng.randf_range(-1.0, 1.0)).normalized()
		_effects.append({
			"node": mi, "vel": dir * speed * _fx_rng.randf_range(0.55, 1.15), "life": life * _fx_rng.randf_range(0.7, 1.25),
			"max_life": life, "size": s, "grow": 0.0, "gravity": FX_GRAVITY * 0.55, "kind": "spark",
		})
		effects_spawned_total += 1
func _spawn_splash(pos: Vector3) -> void:
	var ring := _acquire_effect_node(_proj_meshes["sphere"], _fx_material(Color(0.88, 0.95, 0.98)))
	ring.position = pos
	ring.scale = Vector3(1.4, 0.12, 1.4)
	_fx_root.add_child(ring)
	_effects.append({"node": ring, "vel": Vector3.ZERO, "life": 0.55, "max_life": 0.55, "size": 1.4, "grow": 3.2, "gravity": 0.0, "kind": "ring"})
	effects_spawned_total += 1
	for i in maxi(1, int(round(5.0 * QualitySettings.new().effect_scale()))):
		var drop := MeshInstance3D.new()
		drop.mesh = _proj_meshes["sphere"]
		drop.material_override = _fx_material(Color(0.90, 0.96, 0.99))
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := _fx_rng.randf_range(0.14, 0.26)
		drop.scale = Vector3.ONE * s
		drop.position = pos + Vector3(_fx_rng.randf_range(-0.5, 0.5), 0.0, _fx_rng.randf_range(-0.5, 0.5))
		_fx_root.add_child(drop)
		var dir := Vector3(_fx_rng.randf_range(-0.7, 0.7), _fx_rng.randf_range(0.8, 1.5), _fx_rng.randf_range(-0.7, 0.7)).normalized()
		_effects.append({
			"node": drop, "vel": dir * _fx_rng.randf_range(3.0, 5.0), "life": 0.5, "max_life": 0.5,
			"size": s, "grow": 0.0, "gravity": FX_GRAVITY, "kind": "drop",
		})
		effects_spawned_total += 1
func _update_effects(delta: float) -> void:
	if _effects.is_empty():
		return
	var keep := []
	for e in _effects:
		var node: MeshInstance3D = e["node"]
		if not is_instance_valid(node):
			continue
		e["life"] = float(e["life"]) - delta
		if float(e["life"]) <= 0.0:
			_release_effect_node(node)
			continue
		var vel: Vector3 = e["vel"]
		vel.y -= float(e["gravity"]) * delta
		e["vel"] = vel
		node.position += vel * delta
		if node.position.y < 0.05 and float(e["gravity"]) > 0.0:
			vel.y = absf(vel.y) * 0.25
			e["vel"] = vel
			node.position.y = 0.05
		var u := clampf(float(e["life"]) / maxf(float(e["max_life"]), 0.01), 0.0, 1.0)
		if str(e["kind"]) == "smoke" or str(e["kind"]) == "dust":
			var grow_k := 0.7 + 1.4 * (1.0 - u)
			node.scale = Vector3.ONE * maxf(0.02, float(e["size"]) * grow_k * minf(1.0, u * 3.0))
		elif float(e["grow"]) > 0.0:
			var sc: float = float(e["size"]) + float(e["grow"]) * (1.0 - u)
			node.scale = Vector3(sc, 0.12 + 0.05 * (1.0 - u), sc)
		else:
			node.scale = Vector3.ONE * maxf(0.02, float(e["size"]) * u)
		keep.append(e)
	_effects = keep