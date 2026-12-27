extends SceneTree
## دود-تست صحنه اصلی بدون نمایشگر: بندر → شروع سفر → اجرای چند ثانیه → غرق شدن → بازگشت به بندر.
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

	main._ui.voyage_requested.emit("msn_calm_coast", main.state.active_ship_id)
	for i in 5:
		await process_frame
	var sea = main._world
	var session: VoyageSession = sea.session
	print("[SMOKE] voyage started: world=%s ui=%s phase=%s loaded=%s" % [str(sea.name), str(main._ui.name), session.phase, str(session.supplies_loaded)])

	# حدود ۴ ثانیه واقعی با گام ثابت ۶۰ فریم بر ثانیه
	for i in 240:
		await process_frame
	print("[SMOKE] after 240 frames: phase=%s finished=%s pos=%s speed=%.1f dist_turn=%d" % [
		session.phase, str(session.finished), str(session.player.pos), session.player.speed_kn, int(session.player.pos.distance_to(session.turnaround))])

	session.player.apply_damage_to("hull", 99999.0)
	for i in 10:
		await process_frame
	print("[SMOKE] after sink: finished=%s outcome=%s overlay=%s" % [str(session.finished), session.outcome, str(main._ui._overlay != null)])

	sea.confirm_voyage_end()
	for i in 10:
		await process_frame
	print("[SMOKE] back at port: in_port=%s world=%s ui=%s hull=%s" % [
		str(main._in_port), str(main._world.name), str(main._ui.name), str(main.state.ships[main.state.active_ship_id]["components"]["hull"])])

	# تعمیر و ذخیره
	main._ui._repair_ship(main.state.active_ship_id)
	for i in 5:
		await process_frame
	var saved := SaveManager.load_state(SAVE_PATH)
	print("[SMOKE] repaired+loaded save: %s" % str(saved != null))
	SaveManager.delete_save(SAVE_PATH)
	print("[SMOKE] DONE")
	quit(0)
