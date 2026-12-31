extends NavTestCase

func test_back_button_closes_panel() -> void:
	var main = load("res://scenes/main/Main.tscn").instantiate()
	main._ready()
	main._ui._open_settings()
	main.handle_back_button()
	check(main._ui.close_top_panel() == false, "panel closed by back")

func test_back_button_quit_dialog() -> void:
	var main = load("res://scenes/main/Main.tscn").instantiate()
	main._ready()
	main.handle_back_button()
	check(main._quit_dialog != null, "quit dialog opened")
	main.handle_back_button()
	check(main._quit_dialog == null, "quit dialog closed by back")

func test_pause_resume_state() -> void:
	var main = load("res://scenes/main/Main.tscn").instantiate()
	main._ready()
	main._pause_for_background()
	check(main._system_paused, "paused")
	main._resume_from_background()
	check(not main._system_paused, "resumed")

func test_fps_cap_persists() -> void:
	var qm = QualityManager.new()
	qm.set_fps_cap(30)
	check_eq(Engine.max_fps, 30, "fps cap applied")
	var qm2 = QualityManager.new()
	qm2.load_settings()
	check_eq(qm2.fps_cap, 30, "fps cap persisted")
