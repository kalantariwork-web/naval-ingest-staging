extends NavTestCase

const ASSET_PATHS := [
	"res://assets/ui/icon_glass.png",
	"res://assets/ui/icon_gold.png",
	"res://assets/ui/icon_sulfur.png",
	"res://assets/ui/icon_wood_15x19.png",
	"res://assets/ui/icon_worldmap_marble.png",
	"res://assets/ui/schriftrolle_offen.png",
	"res://assets/ui/shield-icon1.png",
	"res://assets/ui/shield-icon2.png",
	"res://assets/ui/shield-icon3.png",
	"res://assets/ui/shield-icon-report.png",
	"res://assets/ui/y40_bombardier_faceright.png",
	"res://assets/ui/ships/ship_steamboat.png",
	"res://assets/ui/ships/ship_ballista.png",
	"res://assets/ui/ships/ship_catapult.png",
	"res://assets/ui/ships/ship_rocketship.png",
	"res://assets/ui/ships/ship_ram.png",
]

const ALLOWED_UI_FILES := {
	"res://assets/ui": ["icon_glass.png", "icon_gold.png", "icon_sulfur.png", "icon_wood_15x19.png", "icon_worldmap_marble.png", "schriftrolle_offen.png", "shield-icon1.png", "shield-icon2.png", "shield-icon3.png", "shield-icon-report.png", "y40_bombardier_faceright.png"],
	"res://assets/ui/ships": ["ship_ballista.png", "ship_catapult.png", "ship_ram.png", "ship_rocketship.png", "ship_steamboat.png"],
}

const EXPECTED_CRC := {
	"res://assets/ui/icon_glass.png": 0x206a87dc,
	"res://assets/ui/icon_gold.png": 0x1c53e02d,
	"res://assets/ui/icon_sulfur.png": 0xa1781362,
	"res://assets/ui/icon_wood_15x19.png": 0xae2edfa8,
	"res://assets/ui/icon_worldmap_marble.png": 0x46d4b91c,
	"res://assets/ui/schriftrolle_offen.png": 0xb8a59897,
	"res://assets/ui/shield-icon-report.png": 0x72e54114,
	"res://assets/ui/shield-icon1.png": 0xcaad9e01,
	"res://assets/ui/shield-icon2.png": 0xf954f3f1,
	"res://assets/ui/shield-icon3.png": 0x2dcc29c7,
	"res://assets/ui/y40_bombardier_faceright.png": 0xe5020d94,
	"res://assets/ui/ships/ship_ballista.png": 0x5a71807e,
	"res://assets/ui/ships/ship_catapult.png": 0x84626690,
	"res://assets/ui/ships/ship_ram.png": 0x16da5f22,
	"res://assets/ui/ships/ship_rocketship.png": 0xb923351c,
	"res://assets/ui/ships/ship_steamboat.png": 0x90c31af2,
}

func test_ui_assets_exist() -> void:
	for p in ASSET_PATHS:
		check(FileAccess.file_exists(p), "asset exists: " + p)

func test_ui_images_load() -> void:
	var png_paths := [
		"res://assets/ui/schriftrolle_offen.png",
		"res://assets/ui/icon_gold.png",
		"res://assets/ui/ships/ship_steamboat.png",
	]
	for p in png_paths:
		check(ResourceLoader.exists(p), "image resource exists: " + p)
		check(load(p) != null, "image loads: " + p)

func test_no_travel_time_text_in_port_ui() -> void:
	var gs = GameState.new_game()
	var ui = load("res://scenes/ui/PortUI.tscn").instantiate()
	ui.setup(gs, {})
	var bad := false
	var stack: Array = [ui]
	while stack.size() > 0:
		var n = stack.pop_back()
		if n is Label and str(n.text).contains("زمان سفر"):
			bad = true
		for c in n.get_children():
			stack.append(c)
	check(not bad, "no travel time text in port UI")

func test_icons_load_without_mipmaps() -> void:
	var pngs := [
		"res://assets/ui/icon_gold.png",
		"res://assets/ui/ships/ship_steamboat.png",
	]
	for p in pngs:
		var tex := load(p) as Texture2D
		check(tex != null, "icon loads: " + p)
		if tex == null:
			continue
		var img := tex.get_image()
		check(img != null, "icon image: " + p)
		if img == null:
			continue
		check(img.get_mipmap_count() == 0, "no mipmaps: " + p)

func test_real_icon_sizes() -> void:
	var expected := {
		"res://assets/ui/icon_gold.png": Vector2i(68, 76),
		"res://assets/ui/icon_sulfur.png": Vector2i(100, 76),
		"res://assets/ui/icon_glass.png": Vector2i(100, 100),
		"res://assets/ui/icon_wood_15x19.png": Vector2i(76, 60),
		"res://assets/ui/icon_worldmap_marble.png": Vector2i(96, 80),
		"res://assets/ui/schriftrolle_offen.png": Vector2i(63, 72),
		"res://assets/ui/shield-icon1.png": Vector2i(64, 64),
		"res://assets/ui/shield-icon2.png": Vector2i(64, 64),
		"res://assets/ui/shield-icon3.png": Vector2i(64, 64),
		"res://assets/ui/shield-icon-report.png": Vector2i(64, 64),
		"res://assets/ui/y40_bombardier_faceright.png": Vector2i(160, 160),
	}
	for p in expected:
		var tex := load(p) as Texture2D
		check(tex != null, "icon loads: " + p)
		if tex == null:
			continue
		check(tex.get_width() == expected[p].x and tex.get_height() == expected[p].y, "real icon size: " + p)

func test_ui_png_crc_matches_real_art() -> void:
	for p in EXPECTED_CRC:
		check(FileAccess.file_exists(p), "file exists: " + p)
		if not FileAccess.file_exists(p):
			continue
		var bytes := FileAccess.get_file_as_bytes(p)
		check(_crc32(bytes) == EXPECTED_CRC[p], "CRC unchanged: " + p)

func _crc32(data: PackedByteArray) -> int:
	var crc := 0xFFFFFFFF
	for b in data:
		crc ^= int(b)
		for i in 8:
			if crc & 1:
				crc = (crc >> 1) ^ 0xEDB88320
			else:
				crc >>= 1
	return crc ^ 0xFFFFFFFF

func test_only_allowed_ui_files() -> void:
	for d in ALLOWED_UI_FILES:
		var da := DirAccess.open(d)
		check(da != null, "dir opens: " + d)
		if da == null:
			continue
		da.list_dir_begin()
		var name := da.get_next()
		while name != "":
			if not name.ends_with(".import") and name != "." and name != ".." and not da.current_is_dir():
				check(ALLOWED_UI_FILES[d].has(name), "unexpected UI file: " + d + "/" + name)
			name = da.get_next()
		da.list_dir_end()

func test_resource_icon_stable() -> void:
	var a = ResourceIcons.chip("coin", 5)
	var b = ResourceIcons.chip("coin", 99)
	var ia = a.find_child("Icon", true, false) as TextureRect
	var ib = b.find_child("Icon", true, false) as TextureRect
	check(ia != null and ib != null, "icons exist")
	check(ia.texture == ib.texture, "icon unchanged")
	var la = a.find_child("Amount", true, false) as Label
	var lb = b.find_child("Amount", true, false) as Label
	check(la.text == "5" and lb.text == "99", "amount changes")