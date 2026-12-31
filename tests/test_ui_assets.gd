extends NavTestCase

const ASSET_PATHS := [
	"res://assets/ui/schriftrolle_offen.gif",
	"res://assets/ui/icon_gold.gif",
	"res://assets/ui/icon_sulfur.gif",
	"res://assets/ui/icon_glass.gif",
	"res://assets/ui/icon_wood_15x19.gif",
	"res://assets/ui/icon_worldmap_marble.gif",
	"res://assets/ui/shield-icon1.gif",
	"res://assets/ui/shield-icon2.gif",
	"res://assets/ui/shield-icon3.gif",
	"res://assets/ui/shield-icon-report.gif",
	"res://assets/ui/y40_bombardier_faceright.gif",
	"res://assets/ui/ships/ship_steamboat.png",
	"res://assets/ui/ships/ship_ballista.png",
	"res://assets/ui/ships/ship_catapult.png",
	"res://assets/ui/ships/ship_rocketship.png",
	"res://assets/ui/ships/ship_ram.png",
]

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