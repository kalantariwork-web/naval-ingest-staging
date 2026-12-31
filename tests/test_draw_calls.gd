extends NavTestCase

func test_port_mesh_nodes() -> void:
	var port := preload("res://scenes/port/Port.tscn").instantiate()
	port._ready()
	var count := 0
	var mm_count := 0
	var stack: Array = [port]
	while stack.size() > 0:
		var n = stack.pop_back()
		if not is_instance_valid(n):
			continue
		if n is MeshInstance3D:
			count += 1
		if n is MultiMeshInstance3D:
			mm_count += 1
		for c in n.get_children():
			stack.append(c)
	check(count < 150, "port mesh nodes %d < 150" % count)
	check(mm_count > 0, "port uses MultiMesh")
	print("PORT MESH NODES: %d, MULTIMESH: %d" % [count, mm_count])

func test_sea_mesh_nodes() -> void:
	var GameState = load("res://scripts/game/game_state.gd")
	var VoyageSession = load("res://scripts/game/voyage_session.gd")
	var gs = GameState.new_game()
	var sid := str(gs.ship_ids()[0])
	gs.load_supplies(sid, "msn_calm_coast", 10, 10)
	var session = VoyageSession.new()
	session.start("msn_calm_coast", gs, sid)
	var sea := preload("res://scenes/sea/Sea.tscn").instantiate()
	sea.setup(session)
	var count := 0
	var mm_count := 0
	var stack: Array = [sea]
	while stack.size() > 0:
		var n = stack.pop_back()
		if not is_instance_valid(n):
			continue
		if n is MeshInstance3D:
			count += 1
		if n is MultiMeshInstance3D:
			mm_count += 1
		for c in n.get_children():
			stack.append(c)
	check(count < 120, "sea mesh nodes %d < 120" % count)
	check(mm_count > 0, "sea uses MultiMesh")
	print("SEA MESH NODES: %d, MULTIMESH: %d" % [count, mm_count])