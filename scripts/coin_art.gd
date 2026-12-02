extends TextureRect
## Arte de las monedas y las medallas (28/11/2026):
## - Las pasivas son medallas («insignias»): la silueta y el color dicen el grupo, el borde de metal la rareza. Hoja
##   medallas-v1.png, celdas de 32 × 36 px lógicos en el orden de MEDAL_IDS (tools/art/make_medallas_v1.py). Se dibujan
##   centradas a escala entera, y pueden sobresalir unos píxeles del rectángulo pedido.
## - Las de un uso y los paquetes siguen como ficha esmaltada (TX9, D17): coins-v4.png, celdas de 32 × 32
##   (tools/art/make_coins_v4.py). ALL_IDS es el orden de esa hoja, que conserva las celdas viejas de las pasivas.
## Una prueba compara los dos órdenes con Coins.DATA: una moneda nueva hace fallar la suite hasta que tenga celda.
## Desde C58 las pasivas solo existen como medalla: la hoja de fichas tiene las de un uso y las pasivas C01–C57.
const SHEET = preload("res://assets/art/pixel-v3/coins-v4.png")
const COLUMNS := 11
const ROWS := 8
const ALL_IDS = [
	"full", "straight", "generala", "poker", "even", "odd", "pair_mult", "twopair_mult", "trio_mult", "pair_pts",
	"twopair_pts", "trio_pts", "straight_pts", "full_pts", "poker_pts", "generala_pts", "flat_mult", "spent", "gold",
	"extra_roll_perm", "free_renewal", "metal", "elemental", "gems", "straight4", "wildcard", "free_reroll",
	"pair_double", "num_1", "num_2", "num_3", "num_4", "num_5", "num_6", "sixes", "first_roll", "unused_rolls",
	"last_roll", "second_hand", "thermos", "collection", "interest", "pocket", "pocket_small", "discount",
	"tempered_gem", "jeweler", "veteran", "accumulated", "streak", "bosshunter", "reserve_roll", "collector",
	"level_veteran", "served", "leftovers", "extra_hand", "boost", "roll", "boost_25", "boost_36", "double_mult",
	"free_renewal_use", "repair_gem", "free_reroll_use", "mult_plus2", "points_bag", "two_rolls", "quick_cash",
	"visit_discount", "repair_all", "even_boost", "reroll_all", "flip_die", "boss_shield", "downpour", "clod", "file_up", "tip",
	"infusion", "lent_sticker", "wild_once", "double_or_nothing", "set_six", "second_chance", "pack_small", "pack_large"]
const MEDAL_SHEET = preload("res://assets/art/pixel-v3/medallas-v1.png")
const MEDAL_COLUMNS := 10
const MEDAL_CELL := Vector2(32, 36)
const MEDAL_IDS = [
	"full", "straight", "generala", "poker", "even", "odd", "pair_mult", "twopair_mult", "trio_mult", "pair_pts",
	"twopair_pts", "trio_pts", "straight_pts", "full_pts", "poker_pts", "generala_pts", "flat_mult", "spent", "gold",
	"extra_roll_perm", "free_renewal", "metal", "elemental", "gems", "straight4", "wildcard", "free_reroll",
	"pair_double", "num_1", "num_2", "num_3", "num_4", "num_5", "num_6", "sixes", "first_roll", "unused_rolls",
	"last_roll", "second_hand", "thermos", "collection", "interest", "pocket", "pocket_small", "discount",
	"tempered_gem", "jeweler", "veteran", "accumulated", "streak", "bosshunter", "reserve_roll", "collector",
	"level_veteran", "served", "leftovers", "extra_hand", "vendor_gift", "fire_brazier", "water_sudestada", "earth_terruno",
	"wind_pampero", "electric_storm", "iron_forge", "copper_wire", "gold_fever", "wood_quebracho", "aces", "lucky_number", "long_brew",
	"yerba", "fans", "counterpower", "on_credit", "all_or_nothing", "napa", "eternal_brewer", "full_moon", "the_house", "orbit",
	"instant", "all_seeing_eye", "icon_debut", "icon_elements", "icon_materials", "icon_electrician", "icon_mixed",
	"syn_affinity", "syn_forge", "syn_cable", "syn_goldsmith", "syn_carpenter", "syn_stove", "syn_cistern", "syn_rod", "syn_furrow",
	"syn_whirl", "syn_chain", "syn_alchemist",
	"mastery_pair", "mastery_twopair", "mastery_trio", "mastery_straight", "mastery_full", "mastery_poker", "mastery_generala", "skull"]
const Coins = preload("res://scripts/coins.gd")
## Brillo de las icónicas (01/12/2026): una franja de luz las cruza cada tanto. No brillan en silueta (bloqueadas en
## Colecciones) ni con «Movimiento reducido» (main.gd copia la preferencia en `reduced_motion`).
const SHINE = preload("res://scripts/iconic_shine.gdshader")
const ICONIC_ORDER = ["icon_debut", "icon_elements", "icon_materials", "icon_electrician", "icon_mixed"]
static var reduced_motion := false
var shine := true
const TINTS = {"common": Color("b9864a"), "rare": Color("6e9bd1"), "epic": Color("a76bd4"), "legendary": Color("e0b13c"), "iconic": Color("8fd0f0")}
var coin_id := "full"

## La moneda tiene celda en la hoja de fichas (coins-v4.png).
static func on_chip_sheet(id: String) -> bool:
	var code: String = Coins.DATA.get(id, {}).get("code", "")
	return code.begins_with("U") or (code.begins_with("C") and int(code.substr(1)) <= 57)

static func is_medal(id: String) -> bool:
	return id in MEDAL_IDS

static func medal_region(id: String) -> Rect2:
	var index: int = MEDAL_IDS.find(id)
	return Rect2(Vector2(index % MEDAL_COLUMNS, int(index / float(MEDAL_COLUMNS))) * MEDAL_CELL, MEDAL_CELL)

## Dónde cae la medalla para un rectángulo pedido: centrada, a la escala entera más grande que se pasa como mucho 12 px.
## Con los rectángulos del juego da 2× en el inventario (64 × 72 en pantalla) y 3× en el maletín y la colección.
static func medal_rect(area: Vector2) -> Rect2:
	var factor := maxf(1.0, floorf((minf(area.x, area.y) + 12.0) / MEDAL_CELL.x))
	var drawn := MEDAL_CELL * factor
	return Rect2(((area - drawn) / 2.0).round(), drawn)

func _draw() -> void:
	if is_medal(coin_id): draw_texture_rect_region(MEDAL_SHEET, medal_rect(size), medal_region(coin_id))

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_medal(coin_id):
		if shines(): _apply_shine()
		queue_redraw()
		return
	var index: int = ALL_IDS.find(coin_id)
	if index < 0:
		_provisional()
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = SHEET
	var cell := Vector2(SHEET.get_width() / float(COLUMNS), SHEET.get_height() / float(ROWS))
	atlas.region = Rect2(Vector2(index % COLUMNS, int(index / float(COLUMNS))) * cell, cell)
	texture = atlas
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

func shines() -> bool:
	return shine and not reduced_motion and is_medal(coin_id) and Coins.iconic(coin_id)

func _apply_shine() -> void:
	var shader_material := ShaderMaterial.new()
	shader_material.shader = SHINE
	# Cada icónica arranca su pasada en otro momento, así no brillan todas juntas.
	shader_material.set_shader_parameter("phase", ICONIC_ORDER.find(coin_id) * 0.7)
	shader_material.set_shader_parameter("art_pixels", MEDAL_CELL)
	material = shader_material
	_fit_shine()
	resized.connect(_fit_shine)

func _fit_shine() -> void:
	var drawn := medal_rect(size)
	(material as ShaderMaterial).set_shader_parameter("art_rect", Vector4(drawn.position.x, drawn.position.y, drawn.size.x, drawn.size.y))

## Solo para ids que no están en ninguna hoja (no debería pasar con el catálogo actual): ficha lisa con la abreviatura.
func _provisional() -> void:
	if Coins.DATA.has(coin_id) and not has_node("Provisional"):
		var badge := Control.new()
		badge.name = "Provisional"
		badge.set_anchors_preset(Control.PRESET_FULL_RECT)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.draw.connect(func():
			var center: Vector2 = badge.size / 2.0
			var radius: float = minf(badge.size.x, badge.size.y) * 0.46
			badge.draw_circle(center, radius, TINTS[Coins.rarity_of(coin_id)].darkened(0.45))
			badge.draw_circle(center, radius * 0.86, TINTS[Coins.rarity_of(coin_id)])
			var text: String = Coins.SHORT.get(coin_id, "?")
			var size := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
			badge.draw_string(ThemeDB.fallback_font, center + Vector2(-size.x / 2.0, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("2a1a0a")))
		add_child(badge)
