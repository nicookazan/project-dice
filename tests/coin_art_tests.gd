extends RefCounted
## Arte de monedas y medallas: las de un uso y los paquetes en ficha esmaltada (TX9, D17) y las pasivas como medallas
## («insignias», 28/11/2026). Cada hoja sigue el orden de Coins.DATA.
const CoinArt = preload("res://scripts/coin_art.gd")
const Coins = preload("res://scripts/coins.gd")

static func _icon(id: String) -> CoinArt:
	var icon := CoinArt.new()
	icon.coin_id = id
	icon._ready()
	return icon

static func run(check: Callable) -> void:
	_medals(check)
	# Desde vendor_gift (C58) las pasivas son posteriores a la hoja de fichas y solo existen como medalla.
	var expected: Array = Coins.DATA.keys().filter(func(id): return CoinArt.on_chip_sheet(id))
	expected.append_array(["pack_small", "pack_large"])
	check.call(CoinArt.ALL_IDS == expected, "TX9: ALL_IDS sigue el orden de Coins.DATA más los dos paquetes (%d ids)" % CoinArt.ALL_IDS.size())
	var seen: Dictionary = {}
	for id in CoinArt.ALL_IDS: seen[id] = true
	check.call(seen.size() == CoinArt.ALL_IDS.size(), "TX9: ningún id se repite en la hoja")
	var sheet: Texture2D = CoinArt.SHEET
	check.call(sheet.get_width() == CoinArt.COLUMNS * 32 and sheet.get_height() == CoinArt.ROWS * 32, "TX9: la hoja mide %d × %d px (celdas de 32)" % [CoinArt.COLUMNS * 32, CoinArt.ROWS * 32])
	check.call(CoinArt.COLUMNS * CoinArt.ROWS >= CoinArt.ALL_IDS.size(), "TX9: la hoja tiene lugar para todas las celdas")
	var image: Image = sheet.get_image()
	var empty: Array = []
	var no_corner: Array = []
	for index in range(CoinArt.ALL_IDS.size()):
		var id: String = CoinArt.ALL_IDS[index]
		var icon := _icon(id)
		if not CoinArt.is_medal(id):
			var atlas := icon.texture as AtlasTexture
			var expected_region := Rect2(Vector2(index % CoinArt.COLUMNS, index / CoinArt.COLUMNS) * 32.0, Vector2(32, 32))
			check.call(atlas != null and atlas.atlas == sheet and atlas.region == expected_region and not icon.has_node("Provisional"), "TX9: %s toma su celda y no cae en la ficha provisional" % id)
		var cell_x: int = (index % CoinArt.COLUMNS) * 32
		var cell_y: int = (index / CoinArt.COLUMNS) * 32
		var opaque := 0
		for y in range(32):
			for x in range(32):
				if image.get_pixel(cell_x + x, cell_y + y).a > 0: opaque += 1
		if opaque <= 150: empty.append(id)
		if not (image.get_pixel(cell_x, cell_y).a == 0 and image.get_pixel(cell_x + 31, cell_y + 31).a == 0): no_corner.append(id)
		icon.free()
	check.call(empty.is_empty(), "TX9: toda celda tiene dibujo (vacías: %s)" % str(empty))
	check.call(no_corner.is_empty(), "TX9: toda celda tiene las esquinas transparentes (sin: %s)" % str(no_corner))
	var unknown := _icon("no_existe")
	check.call(unknown.texture == null, "TX9: un id fuera del catálogo no toma ninguna celda")
	unknown.free()

## Las pasivas son medallas: todas tienen celda propia en medallas-v1.png y se dibujan a escala entera.
static func _medals(check: Callable) -> void:
	var expected: Array = Coins.DATA.keys().filter(func(id): return id in Coins.PASSIVES)
	check.call(CoinArt.MEDAL_IDS == expected, "Medallas: MEDAL_IDS son las pasivas en el orden de Coins.DATA (%d)" % CoinArt.MEDAL_IDS.size())
	check.call(Coins.CONSUMABLES.all(func(id): return not CoinArt.is_medal(id) and id in CoinArt.ALL_IDS), "Medallas: las de un uso siguen como monedas")
	var sheet: Texture2D = CoinArt.MEDAL_SHEET
	var rows := ceili(CoinArt.MEDAL_IDS.size() / float(CoinArt.MEDAL_COLUMNS))
	check.call(sheet.get_width() == CoinArt.MEDAL_COLUMNS * 32 and sheet.get_height() == rows * 36, "Medallas: la hoja tiene celdas de 32 × 36 px")
	var image: Image = sheet.get_image()
	var cells: Dictionary = {}
	var empty: Array = []
	for id in CoinArt.MEDAL_IDS:
		var cell := image.get_region(Rect2i(CoinArt.medal_region(id)))
		if cell.is_invisible() or cell.get_pixel(0, 0).a != 0: empty.append(id)
		cells[cell.get_data()] = true
		var icon := _icon(id)
		check.call(icon.texture == null and not icon.has_node("Provisional"), "Medallas: %s se dibuja con su insignia" % id)
		icon.free()
	check.call(empty.is_empty(), "Medallas: toda celda tiene dibujo y esquina transparente (fallan: %s)" % str(empty))
	check.call(cells.size() == CoinArt.MEDAL_IDS.size(), "Medallas: no hay dos medallas con el mismo dibujo")
	var sizes := {58.0: Vector2(64, 72), 52.0: Vector2(64, 72), 80.0: Vector2(64, 72), 91.0: Vector2(96, 108), 96.0: Vector2(96, 108)}
	check.call(sizes.keys().all(func(side): return CoinArt.medal_rect(Vector2(side, side)).size == sizes[side]), "Medallas: 2× en el inventario y 3× en el maletín y la colección")
	check.call(Coins.noun("full") == "medalla" and Coins.noun("boost") == "moneda", "Medallas: las pasivas se llaman medallas y las de un uso, monedas")

