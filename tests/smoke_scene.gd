extends SceneTree
## دود-تست صحنه اصلی بدون نمایشگر: بندر (آموزش با دکمهٔ ؟ و پیش‌نمایش کشتی) → شروع سفر بدون آموزش خودکار →
## نبرد و نمایش تیر/افکت و نشانه‌گیری → غرق شدن → بازگشت به بندر → تعمیر و ذخیره.
## اجرا: godot --headless --fixed-fps 60 --path . -s res://tests/smoke_scene.gd

const SAVE_PATH := "user://naval_save.json"


func _initialize() -> void:
	_run()


func _run() -> void:
	SaveManager.delete_save(SAVE_PATH)
	var packed: PackedScene = load("res://scenes/main/Main.tscn")
	var main = packed.instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var probe := Label.new()
	root.add_child(probe)
	var font := probe.get_theme_font("font")
	print("[SMOKE] port ready: world=%s ui=%s ships=%d font=%s" % [str(main._world.name), str(main._ui.name), main.state.ships.size(), font.get_class() if font != null else "null"])
	probe.queue_free()

	# آیکون منابع انبار بالای صفحه: چهار منبع آیکون‌دار با تصویر و تعداد، سه منبع با متن
	var strip: HBoxContainer = main._ui._warehouse_row
	var icon_ok := 0
	var text_ok := 0
	var amounts_ok := true
	if strip != null:
		for c in strip.get_children():
			var icon := c.find_child("Icon", true, false) as TextureRect
			if icon != null:
				if icon.texture != null:
					icon_ok += 1
				var key := str(c.name).trim_prefix("ResIcon_")
				var amt := c.find_child("Amount", true, false) as Label
				if amt == null or amt.text != str(main.state.harbor.get_amount(key)):
					amounts_ok = false
			elif c is Label:
				text_ok += 1
	print("[SMOKE] port warehouse icons: icons=%d text=%d amounts_ok=%s" % [icon_ok, text_ok, str(amounts_ok)])
	if strip == null or icon_ok != 4 or text_ok != 3 or not amounts_ok:
		print("[SMOKE] FAIL: warehouse resource icons are missing or wrong")
		quit(1)
		return

	# صفحهٔ اول: دکمهٔ «؟» آموزش را باز می‌کند و پیش‌نمایش مدل کشتی ساخته شده است
	main._ui._open_guide()
	await process_frame
	var guide_open: bool = main._ui.is_guide_open()
	var has_preview: bool = main._ui._preview_pivot != null
	print("[SMOKE] port guide: open=%s | ship_preview=%s" % [str(guide_open), str(has_preview)])
	if not guide_open:
		print("[SMOKE] FAIL: port guide did not open")
		quit(1)
		return
	if not has_preview:
		print("[SMOKE] FAIL: ship preview missing in port")
		quit(1)
		return
	main._ui._close_guide()
	await process_frame
	if main._ui.is_guide_open():
		print("[SMOKE] FAIL: port guide did not close")
		quit(1)
		return

	main._ui.voyage_requested.emit("msn_calm_coast", main.state.active_ship_id)
	for i in 5:
		await process_frame
	var sea = main._world
	var session: VoyageSession = sea.session
	print("[SMOKE] voyage started: world=%s ui=%s phase=%s loaded=%s modal=%s paused=%s" % [
		str(sea.name), str(main._ui.name), session.phase, str(session.supplies_loaded), str(main._ui.is_modal_open()), str(session.paused)])
	# آموزش دیگر خودکار در شروع سفر باز نمی‌شود
	if main._ui.is_modal_open() or session.paused:
		print("[SMOKE] FAIL: tutorial modal opened automatically on voyage start")
		quit(1)
		return
	# نشانگر هدف و جوی‌استیک تمام‌نیمه
	var jw: float = main._ui._joystick.size.x
	var vpw: float = main._ui._root.size.x
	print("[SMOKE] hud: reticle=%s joystick_w=%.0f half_w=%.0f" % [str(main._ui._reticle != null), jw, vpw * 0.5])
	if main._ui._reticle == null or absf(jw - vpw * 0.5) > 2.0:
		print("[SMOKE] FAIL: reticle missing or joystick does not cover left half")
		quit(1)
		return

	# دکمهٔ خروج از سفر، «؟» کوچک کنار صفحه، پنل پر شدن توپ‌ها و دو فلش بالای کشتی
	var hud = main._ui
	var has_exit: bool = hud._btn_exit != null and not hud._btn_exit.disabled and hud._buttons_panel.is_ancestor_of(hud._btn_exit)
	var help_small: bool = hud._btn_help != null and hud._btn_help.text == "؟" and hud._btn_help.size.x <= 64.0 and hud._btn_help.size.y <= 52.0 and hud._btn_help.get_parent() == hud._root
	var reload_rows: int = hud._reload_rows.size()
	var arrows_ok: bool = hud._dock_arrow != null and hud._enemy_arrow != null and hud._dock_arrow.visible and hud._dock_arrow.position.x > 0.0
	print("[SMOKE] hud controls: exit_btn=%s help_small=%s help_size=%s reload_rows=%d arrows=%s" % [str(has_exit), str(help_small), str(hud._btn_help.size) if hud._btn_help != null else "null", reload_rows, str(arrows_ok)])
	if not has_exit or not help_small or reload_rows < 1 or not arrows_ok:
		print("[SMOKE] FAIL: new HUD controls are missing or wrong")
		quit(1)
		return
	# «؟» کوچک همان راهنما را باز می‌کند و بازی را متوقف/ادامه می‌کند
	hud._open_help()
	await process_frame
	var help_open: bool = hud.is_modal_open() and session.paused
	hud._close_modal()
	await process_frame
	print("[SMOKE] help small: open_paused=%s closed_resumed=%s" % [str(help_open), str(not hud.is_modal_open() and not session.paused)])
	if not help_open or hud.is_modal_open() or session.paused:
		print("[SMOKE] FAIL: small help button modal did not open/close correctly")
		quit(1)
		return

	# حدود ۴ ثانیه واقعی با گام ثابت ۶۰ فریم بر ثانیه
	for i in 240:
		await process_frame
	print("[SMOKE] after 240 frames: phase=%s finished=%s pos=%s speed=%.1f dist_turn=%d" % [
		session.phase, str(session.finished), str(session.player.pos), session.player.speed_kn, int(session.player.pos.distance_to(session.turnaround))])

	# نشانهٔ مقصد: نام مقصد و فاصله روی HUD
	print("[SMOKE] nav: %s | %s | arrow=%.2f" % [main._ui._lbl_nav_dest.text, main._ui._lbl_nav_dist.text, main._ui._lbl_nav_arrow.rotation])
	if not main._ui._lbl_nav_dest.text.begins_with("مقصد:"):
		print("[SMOKE] FAIL: destination label missing")
		quit(1)
		return
	if not main._ui._lbl_nav_dist.text.contains("فاصله:"):
		print("[SMOKE] FAIL: destination distance missing")
		quit(1)
		return

	# چرخش دوربین: نباید جهت یا سرعت کشتی را عوض کند و با دکمه برمی‌گردد
	var head_before: float = session.player.heading
	var speed_before: float = session.player.speed_kn
	sea.orbit_camera(180.0, 40.0)
	for i in 20:
		await process_frame
	var view_off: float = absf(sea.cam_forward_angle() - (session.player.heading))
	print("[SMOKE] camera orbit: yaw=%.3f pitch=%.3f view_offset=%.2f heading_delta=%.4f" % [sea._cam_orbit.yaw_offset, sea._cam_orbit.pitch_offset, view_off, absf(session.player.heading - head_before)])
	if absf(sea._cam_orbit.yaw_offset) < 0.1:
		print("[SMOKE] FAIL: camera did not orbit")
		quit(1)
		return
	if absf(session.player.heading - head_before) > 0.01:
		print("[SMOKE] FAIL: camera orbit changed ship heading")
		quit(1)
		return
	if absf(session.player_turn_input) > 0.01:
		print("[SMOKE] FAIL: camera orbit set turn input")
		quit(1)
		return
	main._ui._reset_camera()
	for i in 20:
		await process_frame
	print("[SMOKE] camera reset: yaw=%.3f pitch=%.3f default=%s" % [sea._cam_orbit.yaw_offset, sea._cam_orbit.pitch_offset, str(sea._cam_orbit.is_default())])
	if not sea._cam_orbit.is_default():
		print("[SMOKE] FAIL: camera reset did not restore default")
		quit(1)
		return

	# محدودهٔ تنگ بالا/پایین دوربین و داخل قاب ماندن کشتی در دو انتهای زاویه و چرخش‌های مختلف
	var base_elev: float = float(sea._camera_base()["elevation"])
	sea.orbit_camera(0.0, 100000.0)
	for i in 8:
		await process_frame
	var frame_high: bool = sea.player_in_frame(8.0)
	var elev_high: float = sea._cam_orbit.elevation(base_elev)
	sea.orbit_camera(0.0, -100000.0)
	for i in 8:
		await process_frame
	var frame_low: bool = sea.player_in_frame(8.0)
	var elev_low: float = sea._cam_orbit.elevation(base_elev)
	var frame_sides := true
	var failed_angles := []
	for ang in [90.0, 180.0, 270.0]:
		sea._cam_orbit.yaw_offset = deg_to_rad(ang)
		for i in 70:
			await process_frame
		if not sea.player_in_frame(8.0):
			frame_sides = false
			failed_angles.append(ang)
	print("[SMOKE] camera frame: high=%.3f(%s) low=%.3f(%s) sides=%s failed=%s fov=%.0f" % [elev_high, str(frame_high), elev_low, str(frame_low), str(frame_sides), str(failed_angles), sea._camera.fov])
	if not frame_high or not frame_low or not frame_sides:
		print("[SMOKE] FAIL: player ship left the camera frame")
		quit(1)
		return
	if elev_high - elev_low > 0.61 or sea._camera.fov < 64.0:
		print("[SMOKE] FAIL: camera range is not tight or field of view is not wider")
		quit(1)
		return
	main._ui._reset_camera()
	for i in 12:
		await process_frame

	# نزدیک مقصد: نشانه باید «رسیدی» بنویسد
	# دشمنان را دور می‌کنیم تا کشتی بخار (ردهٔ ۱) در این ۳ فریم آن‌ها را غرق نکند و سفر به مرحلهٔ بازگشت نرود.
	for e in session.enemies:
		e.pos = Vector2(-2500.0, 1200.0)
	session.player.pos = session.turnaround + Vector2(-VoyageSession.NAV_REACHED_RADIUS + 5.0, 0.0)
	for i in 3:
		await process_frame
	print("[SMOKE] nav near: %s | %s" % [main._ui._lbl_nav_dest.text, main._ui._lbl_nav_dist.text])
	if not main._ui._lbl_nav_dist.text.contains("رسیدی"):
		print("[SMOKE] FAIL: destination guide did not switch to reached")
		quit(1)
		return

	# نبرد نزدیک برای بررسی رویداد شلیک، تیر در حال پرواز و افکت برخورد/خطا
	session.player.pos = session.turnaround + Vector2(0.0, -15.0)
	session.player.heading = 0.0
	session.player.target = session.enemies[0]
	session.enemies[0].pos = session.turnaround + Vector2(0.0, 45.0)
	session.enemies[0].target = session.player
	# کشتی بخار (ردهٔ ۱) با یک شلیک دشمن را غرق می‌کند؛ بارگذاری سلاح‌های بازیکن در این بخش
	# آزمایشی طولانی می‌شود تا دشمن تا پایان بررسی نشانه‌گیری و افکت‌ها زنده بماند.
	for i in session.player.cooldowns.size():
		session.player.cooldowns[i] = 60.0
	# یک فریم تا صحنهٔ دریا جای دشمن را به‌روز کند، بعد نشانه‌گیری
	await process_frame
	# نشانه‌گیری: نشانگر را روی دشمن ببر (دشمن در راستای +Z است)
	sea.aim_at_enemy(session.enemies[0])
	for i in 3:
		await process_frame
	var aimed_now = session.aim_target(sea.aim_dir_2d())
	print("[SMOKE] aim: target=%s aimed=%s dir=%s dist=%.0f reticle=%s" % [
		str(session.player.target.name_fa if session.player.target != null else ""),
		str(aimed_now != null), str(sea.aim_dir_2d()), sea.aim_distance(), main._ui._lbl_reticle.text])
	if aimed_now == null or session.player.target != session.enemies[0]:
		print("[SMOKE] FAIL: aiming at enemy did not select it as target")
		quit(1)
		return
	# «هدف بعدی» نشانگر/دوربین را روی دشمن بعدی می‌برد
	for i in 90:
		await process_frame
	print("[SMOKE] combat fx: phase=%s shots=%d projectiles=%d effects=%d enemy_shots=%d enemy_hits=%d player_hits=%d" % [
		session.phase, session.shots_fired_total, sea.projectiles_spawned_total, sea.effects_spawned_total,
		session.enemy_shots, session.enemy_hits, session.player_hits])
	if sea.projectiles_spawned_total <= 0:
		print("[SMOKE] FAIL: no projectile visuals were spawned")
		quit(1)
		return
	if sea.effects_spawned_total <= 0:
		print("[SMOKE] FAIL: no impact/splash effects were spawned")
		quit(1)
		return

	session.player.apply_damage_to("hull", 99999.0)
	for i in 10:
		await process_frame
	print("[SMOKE] after sink: finished=%s outcome=%s overlay=%s settlement=%s" % [str(session.finished), session.outcome, str(main._ui._overlay != null), str(not sea.settlement.is_empty())])
	if main._ui._overlay == null:
		print("[SMOKE] FAIL: result overlay did not open")
		quit(1)
		return
	if sea.settlement.is_empty():
		print("[SMOKE] FAIL: settlement report not available for result overlay")
		quit(1)
		return

	sea.confirm_voyage_end()
	for i in 10:
		await process_frame
	print("[SMOKE] back at port: in_port=%s world=%s ui=%s hull=%s xp=%s" % [
		str(main._in_port), str(main._world.name), str(main._ui.name), str(main.state.ships[main.state.active_ship_id]["components"]["hull"]), str(main.state.player.get("xp", 0))])

	# تعمیر و ذخیره
	main._ui._repair_ship(main.state.active_ship_id)
	for i in 5:
		await process_frame
	var saved := SaveManager.load_state(SAVE_PATH)
	print("[SMOKE] repaired+loaded save: %s" % str(saved != null))
	if saved == null:
		print("[SMOKE] FAIL: save could not be loaded")
		quit(1)
		return
	# انتخاب کشتی و مأموریت با کلیک روی خود کارت (بدون دکمهٔ جدا)
	var port = main._ui
	var other_sid := ""
	for sid in main.state.ship_ids():
		if str(sid) != port.selected_ship_id:
			other_sid = str(sid)
			break
	var other_mk := ""
	for mk in GameData.MISSION_ORDER:
		if str(mk) != port.selected_mission_id:
			other_mk = str(mk)
			break
	port._select_ship(other_sid)
	await process_frame
	var ship_pick_ok: bool = port.selected_ship_id == other_sid
	port._select_mission(other_mk)
	await process_frame
	var mission_pick_ok: bool = port.selected_mission_id == other_mk
	var ship_card = port._root.find_child("ShipCard_%s" % other_sid, true, false)
	var mission_card = port._root.find_child("MissionCard_%s" % other_mk, true, false)
	var no_old_buttons: bool = true
	for card in [ship_card, mission_card]:
		if card != null:
			for b in card.find_children("*", "Button", true, false):
				var bt := b as Button
				if bt != null and (bt.text.begins_with("انتخاب") or bt.text == "مأموریت انتخاب‌شده"):
					no_old_buttons = false
	print("[SMOKE] port card select: ship=%s mission=%s cards=%s,%s old_select_buttons=%s" % [
		str(ship_pick_ok), str(mission_pick_ok), str(ship_card != null), str(mission_card != null), str(no_old_buttons)])
	if not ship_pick_ok or not mission_pick_ok or ship_card == null or mission_card == null or not no_old_buttons:
		print("[SMOKE] FAIL: port card selection is not click-based")
		quit(1)
		return

	# خروج از سفر وسط بازی: تأیید کوتاه، لغو، و تأیید نهایی با قواعد رها شدن
	port.voyage_requested.emit("msn_calm_coast", main.state.active_ship_id)
	for i in 5:
		await process_frame
	var sea2 = main._world
	var session2: VoyageSession = sea2.session
	var hud2 = main._ui
	hud2._open_exit_confirm()
	await process_frame
	var confirm_open: bool = hud2.is_modal_open() and session2.paused and hud2._modal.name == "Modal_exit"
	hud2._close_modal()
	await process_frame
	var cancel_ok: bool = not hud2.is_modal_open() and not session2.paused and not session2.finished
	for i in 60:
		await process_frame
	hud2._open_exit_confirm()
	await process_frame
	hud2._confirm_exit()
	for i in 10:
		await process_frame
	var exit_report: Dictionary = main._ui.get("_report") if main._ui.get("_report") != null else {}
	var exit_cons: Dictionary = exit_report.get("consumption", {})
	var exit_ok: bool = confirm_open and cancel_ok and main._in_port and main._ui.has_method("_on_sail_pressed")
	exit_ok = exit_ok and str(exit_report.get("outcome", "")) == "retreat" and int(exit_report.get("coin_gained", 0)) == 0 and int(exit_report.get("xp_gained", 0)) == 0
	exit_ok = exit_ok and int(exit_cons.get("food", 0)) > 0 and int(exit_cons.get("water", 0)) > 0
	print("[SMOKE] exit voyage: confirm=%s cancel=%s back_in_port=%s outcome=%s coin=%s xp=%s consumed=%s" % [
		str(confirm_open), str(cancel_ok), str(main._in_port), str(exit_report.get("outcome", "")),
		str(exit_report.get("coin_gained", 0)), str(exit_report.get("xp_gained", 0)), str(exit_cons)])
	if not exit_ok:
		print("[SMOKE] FAIL: exit voyage flow is wrong")
		quit(1)
		return

	SaveManager.delete_save(SAVE_PATH)
	print("[SMOKE] DONE")
	quit(0)