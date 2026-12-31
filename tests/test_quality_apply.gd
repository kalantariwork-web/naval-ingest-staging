extends NavTestCase

func test_quality_apply_values() -> void:
	var q0 := QualityManager.new()
	q0.current_level = 0
	var env0 := Environment.new()
	var sun0 := DirectionalLight3D.new()
	q0.apply_to_environment(env0, sun0)
	var q4 := QualityManager.new()
	q4.current_level = 4
	var env4 := Environment.new()
	var sun4 := DirectionalLight3D.new()
	q4.apply_to_environment(env4, sun4)
	check(env0.ambient_light_energy < env4.ambient_light_energy, "ambient changes")
	check(sun0.directional_shadow_max_distance < sun4.directional_shadow_max_distance, "shadow distance changes")
	check(sun0.shadow_blur < sun4.shadow_blur, "shadow blur changes")
