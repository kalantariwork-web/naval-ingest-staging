extends NavTestCase

func test_overlay_hidden_by_default() -> void:
	var o = load("res://scripts/ui/debug_overlay.gd").new()
	check(not o.visible, "overlay hidden by default")
	check(not o.enabled, "overlay disabled by default")

func test_overlay_toggle_and_labels() -> void:
	var o = load("res://scripts/ui/debug_overlay.gd").new()
	o.toggle()
	check(o.visible, "overlay visible after toggle")
	check(o.enabled, "overlay enabled after toggle")
	o.update_stats()
	check(o.fps_label != null and o.fps_label.text != "", "fps label populated")
	check(o.draw_calls_label != null and o.draw_calls_label.text != "", "draw calls label populated")
	check(o.mesh_count_label != null and o.mesh_count_label.text != "", "mesh label populated")
	check(o.memory_label != null and o.memory_label.text != "", "memory label populated")
	check(o.quality_label != null and o.quality_label.text != "", "quality label populated")
	o.hide_overlay()
	check(not o.visible, "overlay hidden")