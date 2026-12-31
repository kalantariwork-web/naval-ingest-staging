extends NavTestCase

func test_six_workers_with_distinct_paths() -> void:
	var port := preload("res://scenes/port/Port.tscn").instantiate()
	port._ready()
	check(port._workers.size() == 6, "six workers created")
	var signatures: Array = []
	for w in port._workers:
		var sig := ""
		for p in w["path"]:
			sig += str(p) + ";"
		check(w["path"].size() > 1, "worker has a path")
		signatures.append(sig)
	for i in signatures.size():
		for j in range(i + 1, signatures.size()):
			check(signatures[i] != signatures[j], "worker paths differ")

func test_workers_stay_in_harbor_after_60_seconds() -> void:
	var port := preload("res://scenes/port/Port.tscn").instantiate()
	port._ready()
	var dt := 1.0 / 60.0
	for i in 3600:
		port._process(dt)
	var min_dist := 999.0
	for i in port._workers.size():
		var a: Vector3 = port._workers[i]["node"].position
		check(a.x >= -95.0 and a.x <= 95.0, "worker x inside harbor")
		check(a.z >= 5.0 and a.z <= 70.0, "worker z inside harbor")
		check(a.y >= 0.0 and a.y <= 30.0, "worker y inside harbor")
		for j in range(i + 1, port._workers.size()):
			var b: Vector3 = port._workers[j]["node"].position
			var d := Vector2(a.x - b.x, a.z - b.z).length()
			if d < min_dist:
				min_dist = d
	check(min_dist > 0.5, "workers do not overlap")

func test_port_draw_call_budget() -> void:
	var port := preload("res://scenes/port/Port.tscn").instantiate()
	port._ready()
	var count := 0
	var stack: Array = [port]
	while stack.size() > 0:
		var n = stack.pop_back()
		if not is_instance_valid(n):
			continue
		if n is MeshInstance3D:
			count += 1
		for c in n.get_children():
			stack.append(c)
	check(count < 150, "port mesh nodes %d < 150" % count)