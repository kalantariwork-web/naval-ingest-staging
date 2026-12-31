extends NavTestCase
## آیکون منابع انبار: وجود فایل GIF و PNG، نگاشت منبع به آیکون، خانهٔ آیکون+تعداد و متن برای منابع بدون آیکون.


func test_icon_files_exist_for_all_sent_icons() -> void:
	for name in ["gold", "sulfur", "glass", "wood", "marble"]:
		check(FileAccess.file_exists("res://assets/icons/%s.gif" % name), "فایل GIF آیکون %s در assets/icons هست" % name)
		check(ResourceLoader.exists("res://assets/icons/%s.png" % name), "تصویر PNG آیکون %s برای Godot import شده است" % name)


func test_icon_mapping_matches_game_resources() -> void:
	check_eq(ResourceIcons.icon_file("coin"), "icon_gold", "سکه با آیکون طلا")
	check_eq(ResourceIcons.icon_file("sulfur"), "icon_sulfur", "گوگرد با آیکون گوگرد")
	check_eq(ResourceIcons.icon_file("crystal"), "icon_glass", "کریستال با آیکون شیشه")
	check_eq(ResourceIcons.icon_file("wood"), "icon_wood_15x19", "چوب با آیکون چوب")
	for r in ["coin", "sulfur", "crystal", "wood"]:
		var tex := ResourceIcons.texture(str(r))
		check(tex != null, "بافت آیکون منبع %s بارگذاری شد" % str(r))
		if tex != null:
			check(tex.get_width() > 0 and tex.get_height() > 0, "اندازهٔ بافت آیکون %s معتبر است" % str(r))
	# منابعی که آیکون ندارند فعلاً با متن می‌مانند
	for r in ["cloth", "food", "water", "marble"]:
		check(not ResourceIcons.has_icon(str(r)), "منبع %s آیکون ندارد و با متن می‌ماند" % str(r))
		check(ResourceIcons.icon_path(str(r)) == "", "مسیر آیکون برای %s خالی است" % str(r))


func test_chip_shows_icon_and_amount_or_text() -> void:
	var chip := ResourceIcons.chip("wood", 42)
	check(chip is PanelContainer, "خانهٔ منبع آیکون‌دار یک قاب روشن است")
	check_eq(str(chip.name), "ResIcon_wood", "نام خانهٔ آیکون")
	var icon := chip.find_child("Icon", true, false) as TextureRect
	check(icon != null and icon.texture != null, "خانهٔ چوب آیکون دارد")
	var amount := chip.find_child("Amount", true, false) as Label
	check(amount != null and amount.text == "42", "عدد ۴۲ کنار آیکون نوشته شد")
	chip.free()
	var text_chip := ResourceIcons.chip("cloth", 7)
	check(not (text_chip is PanelContainer), "منبع بدون آیکون قاب آیکون ندارد")
	check(text_chip.find_child("Icon", true, false) == null, "منبع بدون آیکون TextureRect ندارد")
	check(text_chip is Label and (text_chip as Label).text == "پارچه 7", "منبع بدون آیکون با متن و تعداد دیده می‌شود")
	text_chip.free()


func test_warehouse_strip_has_all_resources_in_order() -> void:
	var stock := {"coin": 160, "wood": 30, "crystal": 4, "sulfur": 25, "cloth": 30, "food": 20, "water": 12}
	var strip := ResourceIcons.warehouse_strip(stock, GameData.RESOURCES)
	check_eq(strip.get_child_count(), GameData.RESOURCES.size(), "همهٔ منابع در نوار انبار هستند")
	var icon_count := 0
	var text_count := 0
	var order := []
	for c in strip.get_children():
		order.append(str(c.name))
		if c.find_child("Icon", true, false) != null:
			icon_count += 1
			var key := str(c.name).trim_prefix("ResIcon_")
			var amount := c.find_child("Amount", true, false) as Label
			check(amount != null and amount.text == str(int(stock.get(key, 0))), "عدد منبع %s درست است" % key)
		else:
			text_count += 1
	check_eq(icon_count, 4, "چهار منبع آیکون‌دار در نوار انبار")
	check_eq(text_count, 3, "سه منبع بدون آیکون با متن در نوار انبار")
	check_eq(order, ["ResIcon_coin", "ResIcon_wood", "ResIcon_crystal", "ResIcon_sulfur", "ResText_cloth", "ResText_food", "ResText_water"], "ترتیب منابع نوار انبار")
	strip.free()