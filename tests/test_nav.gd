extends NavTestCase
## نشانهٔ مقصد (عقربه، فاصله، «رسیدی»)، چرخش دوربین (محدوده، حفظ زاویه، بازگشت، بدون اثر روی کشتی)
## و روشن بودن گزینهٔ Import ETC2 ASTC برای خروجی اندروید.


func _state_with_ship(ship_class: String) -> GameState:
	var gs := GameState.new_game()
	for sid in gs.ship_ids():
		if str(gs.ships[sid]["class"]) == GameData.resolve_ship_class(ship_class):
			gs.active_ship_id = str(sid)
	return gs


func _start_session(ship_class: String, mission_key: String, seed_value: int) -> VoyageSession:
	var gs := _state_with_ship(ship_class)
	var sid := gs.active_ship_id
	gs.load_supplies(sid, mission_key)
	var session := VoyageSession.new()
	session.start(mission_key, gs, sid, seed_value)
	return session


func test_nav_destination_comes_from_mission_data() -> void:
	var seen_x := {}
	for mk in GameData.MISSION_ORDER:
		var m: Dictionary = GameData.MISSIONS[mk]
		check(str(m.get("dest_fa", "")) != "", "مأموریت %s نام مقصد دارد" % mk)
		var session := _start_session("warship", str(mk), 5)
		check_near(session.turnaround.x, float(m["distance"]), 0.001, "مقصد مأموریت %s از فاصلهٔ دادهٔ مأموریت می‌آید" % mk)
		var nav := session.nav_destination()
		check_eq(str(nav["kind"]), "mission", "نوع مقصد در رفت")
		check((nav["pos"] as Vector2).is_equal_approx(session.turnaround), "مقصد همان منطقهٔ نبرد مأموریت است")
		check_eq(str(nav["name_fa"]), str(m["dest_fa"]), "نام مقصد از دادهٔ مأموریت")
		check_near(float(nav["distance"]), session.player.pos.distance_to(session.turnaround), 0.01, "فاصله تا مقصد")
		check(not bool(nav["reached"]), "در ابتدای سفر به مقصد نرسیده‌ای")
		seen_x[str(m["distance"])] = true
	check(seen_x.size() >= 2, "مأموریت‌ها مقصدهای متفاوت دارند (عدد ثابت نیست)")


func test_nav_reached_near_destination_zone() -> void:
	var session := _start_session("light", "msn_calm_coast", 3)
	session.player.pos = session.turnaround + Vector2(-VoyageSession.NAV_REACHED_RADIUS - 5.0, 0.0)
	check(not bool(session.nav_destination()["reached"]), "بیرون از شعاع رسیدن: نرسیده")
	session.player.pos = session.turnaround + Vector2(-VoyageSession.NAV_REACHED_RADIUS + 1.0, 0.0)
	check(bool(session.nav_destination()["reached"]), "نزدیک مقصد: رسیدی")
	session.player.pos = session.turnaround
	check(bool(session.nav_destination()["reached"]), "روی مقصد: رسیدی")


func test_nav_returning_points_to_port() -> void:
	var session := _start_session("light", "msn_calm_coast", 3)
	session.phase = "returning"
	session.player.pos = session.route_origin + Vector2(200.0, 0.0)
	var nav := session.nav_destination()
	check_eq(str(nav["kind"]), "port", "در بازگشت مقصد بندر است")
	check((nav["pos"] as Vector2).is_equal_approx(session.route_origin), "مقصد بازگشت همان نقطهٔ شروع سفر است")
	check_eq(str(nav["name_fa"]), VoyageSession.PORT_NAME_FA, "نام مقصد بازگشت")
	check_near(float(nav["distance"]), 200.0, 0.01, "فاصله تا بندر")
	check(not bool(nav["reached"]), "در فاصلهٔ ۲۰۰ متری هنوز نرسیده")
	session.player.pos = session.route_origin + Vector2(VoyageSession.ARRIVE_RADIUS * 0.5, 0.0)
	check(bool(session.nav_destination()["reached"]), "نزدیک بندر: رسیدی")


func test_nav_arrow_rotation_follows_view_angle() -> void:
	var session := _start_session("light", "msn_calm_coast", 3)
	session.player.pos = session.route_origin
	session.phase = "outbound"
	# مقصد در سمت +X است (heading شروع ۰).
	check_near(session.nav_arrow_rotation(0.0), 0.0, 0.001, "مقصد جلو: عقربه به بالا")
	check_near(session.nav_arrow_rotation(PI * 0.5), -PI * 0.5, 0.001, "دوربین رو به +Z: مقصد (+X) سمت چپ صفحه")
	check_near(session.nav_arrow_rotation(-PI * 0.5), PI * 0.5, 0.001, "دوربین رو به -Z: مقصد (+X) سمت راست صفحه")
	check_near(absf(session.nav_arrow_rotation(PI)), PI, 0.001, "مقصد پشت سر: عقربه پایین")
	# روی مقصد: بدون چرخش
	session.player.pos = session.turnaround
	check_near(session.nav_arrow_rotation(1.2), 0.0, 0.0001, "روی مقصد عقربه نمی‌چرخد")


func test_camera_orbit_limits_and_reset() -> void:
	var base := 0.5
	var o := CameraOrbit.new()
	check(o.is_default(), "در شروع حالت پیش‌فرض")
	check_near(o.elevation(base), base, 0.0001, "زاویهٔ ارتفاع پایه")
	o.orbit(100.0, 0.0, base)
	check_near(o.yaw_offset, -100.0 * CameraOrbit.YAW_SENSITIVITY, 0.0001, "چرخش افقی متناسب با جابه‌جایی افقی")
	check(absf(o.yaw_offset) > 0.0, "کشیدن افقی دوربین را می‌چرخاند")
	# چرخش افقی در بازهٔ -PI..PI می‌ماند
	for i in 500:
		o.orbit(120.0, 0.0, base)
	check(o.yaw_offset >= -PI - 0.0001 and o.yaw_offset <= PI + 0.0001, "چرخش افقی در بازهٔ مجاز می‌ماند")
	# بالا/پایین محدود است
	var o2 := CameraOrbit.new()
	o2.orbit(0.0, -100000.0, base)
	check_near(o2.elevation(base), CameraOrbit.ELEVATION_MIN, 0.0001, "حد پایین زاویهٔ دوربین")
	check_near(o2.pitch_offset, CameraOrbit.ELEVATION_MIN - base, 0.0001, "جابه‌جایی عمودی به حد پایین می‌رسد")
	o2.orbit(0.0, 100000.0, base)
	check_near(o2.elevation(base), CameraOrbit.ELEVATION_MAX, 0.0001, "حد بالای زاویهٔ دوربین")
	check_near(o2.pitch_offset, CameraOrbit.ELEVATION_MAX - base, 0.0001, "جابه‌جایی عمودی به حد بالا می‌رسد")
	check(CameraOrbit.ELEVATION_MIN > 0.0 and CameraOrbit.ELEVATION_MAX < PI * 0.5, "محدودهٔ بالا/پایین منطقی است")
	# پس از رها کردن انگشت زاویه همان‌جا می‌ماند
	var o3 := CameraOrbit.new()
	o3.orbit(70.0, 30.0, base)
	var yaw_kept := o3.yaw_offset
	var pitch_kept := o3.pitch_offset
	check_near(o3.yaw_offset, yaw_kept, 0.0001, "زاویهٔ افقی بعد از رها کردن حفظ می‌شود")
	check_near(o3.elevation(base), base + pitch_kept, 0.0001, "زاویهٔ عمودی بعد از رها کردن حفظ می‌شود")
	# بازگشت به حالت پیش‌فرض
	o3.reset()
	check(o3.is_default(), "دکمهٔ بازگشت: نمای پیش‌فرض پشت کشتی")
	check_near(o3.yaw_offset, 0.0, 0.0001, "چرخش افقی صفر شد")
	check_near(o3.elevation(base), base, 0.0001, "زاویهٔ ارتفاع به پایه برگشت")


func test_camera_orbit_does_not_steer_ship() -> void:
	var session := _start_session("light", "msn_calm_coast", 3)
	session.player.heading = 0.4
	session.player.speed_kn = 8.0
	session.player_turn_input = 0.0
	var heading_before := session.player.heading
	var orbit := CameraOrbit.new()
	orbit.orbit(320.0, 70.0, 0.5)
	# چرخش دوربین فقط زاویهٔ دید را عوض می‌کند (cam_forward_angle = heading + yaw_offset)
	check(absf(session.player.heading + orbit.yaw_offset - heading_before) > 0.1, "زاویهٔ دید دوربین تغییر کرد")
	for i in 20:
		session.update(0.05)
	check_near(session.player.heading, heading_before, 0.0001, "چرخش دوربین جهت کشتی را تغییر نمی‌دهد")
	check_near(session.player_turn_input, 0.0, 0.0001, "چرخش دوربین فرمان چرخش کشتی را تغییر نمی‌دهد")


func test_etc2_astc_import_enabled() -> void:
	var cf := ConfigFile.new()
	check_eq(cf.load("res://project.godot"), OK, "project.godot خوانده شد")
	check_eq(str(cf.get_value("rendering", "textures/vram_compression/import_etc2_astc", false)), "true", "گزینهٔ Import ETC2 ASTC روشن است")