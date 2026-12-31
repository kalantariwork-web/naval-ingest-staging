extends NavTestCase

func test_captain_level_progression() -> void:
	var gs := GameState.new_game()
	check_eq(gs.captain_level(), 1, "سطح اولیه")
	gs.add_xp(100)
	check_eq(gs.captain_level(), 2, "سطح ۲ با ۱۰۰ XP")
	check(gs.captain_power_mult() > 1.0, "اثر قدرت")
	check(gs.xp_to_next_level() >= 0, "XP تا سطح بعد")
	check(GameData.captain_level_for_xp(0) == 1, "XP صفر = سطح ۱")
	var d := gs.to_dict()
	var gs2 := GameState.from_dict(d)
	check_eq(gs2.captain_level(), gs.captain_level(), "ذخیره/بازیابی سطح")