extends Control
## Colecciones · Medallas y monedas (D20): estantes de madera con todo el catálogo, de a páginas, con flechas a los
## costados (y las flechas del teclado). Al pasar el mouse o hacer clic en una moneda, abajo se lee su nombre, su
## rareza y lo que hace. Solo presentación: no toca la partida.
## Las bloqueadas (Coins.LOCKED) que la partida guardada en uso todavía no desbloqueó se ven en silueta, con el logro
## que las desbloquea en la ficha (tema 4). La vitrina de logros (achievement_shelf.gd) usa el mismo mueble.

const Coins = preload("res://scripts/coins.gd")
const CoinArt = preload("res://scripts/coin_art.gd")
const Tip = preload("res://scripts/item_tooltip.gd")
const Achievements = preload("res://scripts/achievements.gd")
const UiSkin = preload("res://scripts/ui_skin.gd")

signal closed

const PANEL := Rect2(150, 70, 1140, 760)
const SHELVES := 3
const PER_SHELF := 6
const PER_PAGE := SHELVES * PER_SHELF
## Zona de los estantes dentro del panel, entre las dos flechas.
const SHELF_AREA := Rect2(130, 84, 880, 456)
const COIN_SIZE := 84.0
const MEDAL_SIZE := Vector2(96, 108)
const GOLD := Color("f0c850")
const CREAM := Color("fff0c7")
const DIM := Color("b7a98c")
## Madera de los estantes: canto claro, frente y sombra.
const WOOD_TOP := Color("b07a45")
const WOOD_FRONT := Color("7a4a26")
const WOOD_DARK := Color("3f2614")
## Pared de tablones del fondo, con la paleta de la pared de la tienda (`tienda-v3.png`).
const PLANK_SEAM := Color("2a160c")
const PLANK_SHADES := [Color("43240f"), Color("5e3414"), Color("7c4a1c")]
const PLANK_LIGHT := Color("9a6228")

var ids: Array = []
var page := 0
var selected := ""
var panel: Panel
var page_label: Label
var name_label: Label
var meta_label: Label
var description_label: Label
var left_arrow: Button
var right_arrow: Button
var shelf_layer: Control
## Partida guardada en uso: lo bloqueado que ya desbloqueó y los jefes vencidos (para el progreso de las legendarias).
var unlocked: Array = []
var bosses_defeated: Array = []
## Sinergias activadas alguna vez (tema 7), para el progreso de los logros de sinergias.
var synergies_seen: Array = []
## Datos de la partida guardada (tema 8): grupos anotados, derrotas y salvadas, para el progreso de esos logros.
var profile_data: Dictionary = {}
## Silueta de lo bloqueado: el dibujo queda oscuro, sin color.
const LOCKED_TINT := Color(0.16, 0.17, 0.22, 0.95)
var title_text := "MEDALLAS Y MONEDAS"
var node_name := "CoinShelf"
## Medallas y monedas van en dos solapas (boceto aprobado 01/12/2026): «medals» o «coins». Los logros y las sinergias no las usan.
var has_tabs := true
var tab := "medals"
var tab_buttons: Dictionary = {}

func collect_ids() -> Array:
	var wanted_medals := tab == "medals"
	var ids: Array = Coins.DATA.keys().filter(func(id): return CoinArt.is_medal(id) == wanted_medals)
	# Por rareza (común, rara, épica, legendaria, icónica); dentro de cada una, el orden del catálogo.
	var order: Array = Coins.RARITY_NAMES.keys()
	ids.sort_custom(func(a, b):
		var ra: int = order.find(Coins.rarity_of(a))
		var rb: int = order.find(Coins.rarity_of(b))
		if ra != rb: return ra < rb
		return Coins.DATA.keys().find(a) < Coins.DATA.keys().find(b))
	return ids

## Bloqueada y todavía sin desbloquear en la partida guardada en uso.
func is_locked(id: String) -> bool:
	return Coins.locked(id) and id not in unlocked

func _ready() -> void:
	name = node_name
	size = Vector2(1440, 900)
	z_index = 120
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ids = collect_ids()
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.06, 0.07, 0.84)
	shade.size = size
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: close_shelf())
	add_child(shade)
	panel = Panel.new()
	panel.position = PANEL.position
	panel.size = PANEL.size
	panel.add_theme_stylebox_override("panel", Tip.skin())
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	if not has_tabs: caption(title_text, Rect2(32, 22, PANEL.size.x - 64, 40), 28, GOLD)
	var back := PlankWall.new()
	back.name = "PlankWall"
	back.position = SHELF_AREA.position - Vector2(16, 12)
	back.size = SHELF_AREA.size + Vector2(32, 24)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(back)
	shelf_layer = Control.new()
	shelf_layer.name = "Shelves"
	shelf_layer.position = SHELF_AREA.position
	shelf_layer.size = SHELF_AREA.size
	shelf_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(shelf_layer)
	# Marco de madera tallada con filete dorado y sombra interior: el estante deja de cortarse contra el paño.
	var frame := ShelfFrame.new()
	frame.name = "ShelfFrame"
	frame.position = back.position
	frame.size = back.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(frame)
	if has_tabs:
		for index in 2:
			var which: String = ["medals", "coins"][index]
			tab_buttons[which] = _tab_button("Tab_" + which, ["MEDALLAS", "MONEDAS"][index], Vector2(back.position.x + index * 204, 0), which)
		_style_tabs()
	left_arrow = arrow("PrevPage", "◀", Rect2(36, SHELF_AREA.get_center().y - 56, 64, 112), -1)
	right_arrow = arrow("NextPage", "▶", Rect2(PANEL.size.x - 100, SHELF_AREA.get_center().y - 56, 64, 112), 1)
	page_label = caption("", Rect2(0, SHELF_AREA.end.y + 18, PANEL.size.x, 26), 17, DIM)
	page_label.name = "PageLabel"
	name_label = caption("", Rect2(60, SHELF_AREA.end.y + 54, PANEL.size.x - 120, 30), 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	name_label.name = "CoinName"
	meta_label = caption("", Rect2(60, SHELF_AREA.end.y + 84, PANEL.size.x - 120, 24), 16, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	description_label = caption("", Rect2(60, SHELF_AREA.end.y + 110, PANEL.size.x - 330, 66), 17, CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	description_label.name = "CoinDescription"
	description_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var close := Button.new()
	close.name = "Close"
	close.text = "Cerrar"
	close.position = Vector2(PANEL.size.x - 36 - 200, PANEL.size.y - 66)
	close.size = Vector2(200, 42)
	close.add_theme_font_override("font", Tip.pixel_font())
	close.pressed.connect(close_shelf)
	panel.add_child(close)
	show_page(0)

func page_count() -> int:
	return ceili(float(ids.size()) / PER_PAGE)

func _tab_button(node: String, text: String, at: Vector2, which: String) -> Button:
	var button := Button.new()
	button.name = node
	button.text = text
	button.position = at
	button.size = Vector2(200, 44)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", Tip.pixel_font())
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(func(): set_tab(which))
	panel.add_child(button)
	return button

## Solapa activa más alta y clara, la otra baja y oscura; las dos se apoyan sobre el marco.
func _style_tabs() -> void:
	for which in tab_buttons:
		var button: Button = tab_buttons[which]
		var active: bool = which == tab
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("6a4222") if active else Color("2e180a")
		skin.border_color = Color("1c0d05")
		skin.border_width_left = 3
		skin.border_width_right = 3
		skin.border_width_top = 3
		skin.content_margin_top = 6
		for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, skin)
		button.add_theme_color_override("font_color", GOLD if active else Color("a58a60"))
		button.add_theme_color_override("font_hover_color", CREAM)
		var top := 28.0 if active else 32.0
		button.position.y = top
		button.size.y = 76.0 - top
		button.z_index = 1

func set_tab(which: String) -> void:
	if which == tab and not ids.is_empty(): return
	tab = which
	ids = collect_ids()
	selected = ""
	_style_tabs()
	show_page(0)

func show_page(index: int) -> void:
	page = clampi(index, 0, page_count() - 1)
	for child in shelf_layer.get_children(): child.free()
	var pitch_y := SHELF_AREA.size.y / SHELVES
	var pitch_x := SHELF_AREA.size.x / PER_SHELF
	for shelf in SHELVES:
		var plank_y := (shelf + 1) * pitch_y - 26.0
		_plank(Rect2(0, plank_y, SHELF_AREA.size.x, 22))
		for slot in PER_SHELF:
			var index_in_catalog: int = page * PER_PAGE + shelf * PER_SHELF + slot
			if index_in_catalog >= ids.size(): continue
			var id: String = ids[index_in_catalog]
			var spot := Rect2(slot * pitch_x + (pitch_x - COIN_SIZE) / 2.0, plank_y - COIN_SIZE + 4, COIN_SIZE, COIN_SIZE)
			# La medalla es más alta que la moneda: va a 3× (96 × 108), apoyada en el mismo estante.
			if CoinArt.is_medal(id): spot = Rect2(slot * pitch_x + (pitch_x - MEDAL_SIZE.x) / 2.0, plank_y - MEDAL_SIZE.y + 4, MEDAL_SIZE.x, MEDAL_SIZE.y)
			_coin(id, spot)
	page_label.text = "Página %d / %d" % [page + 1, page_count()]
	left_arrow.disabled = page == 0
	right_arrow.disabled = page == page_count() - 1
	var first: String = ids[page * PER_PAGE]
	select(selected if selected != "" and ids.find(selected) / PER_PAGE == page else first)

## Estante: canto claro arriba, frente de madera con vetas y una sombra abajo, todo en bloques de 2 px.
func _plank(rect: Rect2) -> void:
	for part in [[Rect2(rect.position.x, rect.position.y, rect.size.x, 6), WOOD_TOP], [Rect2(rect.position.x, rect.position.y + 6, rect.size.x, rect.size.y - 10), WOOD_FRONT], [Rect2(rect.position.x, rect.end.y - 4, rect.size.x, 4), WOOD_DARK], [Rect2(rect.position.x + 8, rect.end.y, rect.size.x - 16, 6), Color(0, 0, 0, 0.35)]]:
		var piece := ColorRect.new()
		piece.position = part[0].position
		piece.size = part[0].size
		piece.color = part[1]
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shelf_layer.add_child(piece)
	# Vetas: rayitas más oscuras repartidas por el frente.
	for x in range(18, int(rect.size.x) - 30, 74):
		var grain := ColorRect.new()
		grain.position = Vector2(rect.position.x + x, rect.position.y + 10 + (x / 74 % 2) * 4)
		grain.size = Vector2(28, 2)
		grain.color = WOOD_DARK.lerp(WOOD_FRONT, 0.4)
		grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shelf_layer.add_child(grain)

func _coin(id: String, spot: Rect2) -> void:
	var button := Button.new()
	button.name = "Coin_" + id
	button.position = spot.position
	button.size = spot.size
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(func(): select(id))
	button.mouse_entered.connect(func(): select(id))
	shelf_layer.add_child(button)
	var art := CoinArt.new()
	art.coin_id = id
	art.position = Vector2.ZERO
	art.size = spot.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_locked(id):
		art.self_modulate = LOCKED_TINT
		art.shine = false
	button.add_child(art)

func select(id: String) -> void:
	selected = id
	var coin: Dictionary = Coins.definition(id)
	name_label.text = coin.name
	var rarity: String = Coins.RARITY_NAMES.get(coin.get("rarity", "common"), "")
	if is_locked(id): meta_label.text = rarity + " · Bloqueada: " + Achievements.unlock_hint(id, bosses_defeated, synergies_seen, profile_data)
	elif Coins.locked(id): meta_label.text = rarity + " · Desbloqueada"
	else: meta_label.text = rarity
	description_label.text = coin.description
	for child in shelf_layer.get_children():
		if child is Button: child.modulate = Color.WHITE if child.name == "Coin_" + id else Color(0.82, 0.8, 0.78)

func arrow(node_name: String, text: String, rect: Rect2, step: int) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for state in ["normal", "hover", "pressed", "disabled"]: button.add_theme_stylebox_override(state, UiSkin.button(state, state == "hover"))
	button.add_theme_font_override("font", Tip.pixel_font())
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_disabled_color", Color("6c6258"))
	button.pressed.connect(func(): show_page(page + step))
	panel.add_child(button)
	return button

func caption(text: String, rect: Rect2, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var node := Label.new()
	node.text = text
	node.position = rect.position
	node.size = rect.size
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_override("font", Tip.pixel_font())
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color("190a10"))
	node.add_theme_constant_override("shadow_offset_x", 1)
	node.add_theme_constant_override("shadow_offset_y", 1)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(node)
	return node

func close_shelf() -> void:
	closed.emit()
	queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed: return
	if event.keycode == KEY_ESCAPE: close_shelf()
	elif event.keycode == KEY_LEFT: show_page(page - 1)
	elif event.keycode == KEY_RIGHT: show_page(page + 1)
	else: return
	get_viewport().set_input_as_handled()

## Pared de tablones horizontales como la de la tienda: filas de 10 píxeles de arte (a ×2), una línea oscura entre
## filas, canto claro arriba de cada tablón, tablones de largo variable en tres tonos y vetas cortas. Semilla fija:
## siempre se dibuja igual.
class PlankWall extends Control:
	const PIXEL := 2.0
	const ROW := 10
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5802
		var cols := int(ceil(size.x / PIXEL))
		var rows := int(ceil(size.y / PIXEL))
		var y := 0
		while y < rows:
			var x := -rng.randi_range(0, 60)
			while x < cols:
				var length := rng.randi_range(36, 110)
				var shade: int = rng.randi_range(0, 2)
				var body: Color = PLANK_SHADES[shade]
				_px(x, y, length, 1, PLANK_SEAM)
				_px(x, y + 1, length, 1, PLANK_LIGHT if shade == 2 else PLANK_SHADES[mini(shade + 1, 2)])
				_px(x, y + 2, length, ROW - 2, body)
				# Vetas: rayitas de un tono vecino dentro del tablón.
				for i in rng.randi_range(2, 5):
					var grain: Color = PLANK_SHADES[clampi(shade + (1 if rng.randf() < 0.5 else -1), 0, 2)]
					_px(x + rng.randi_range(2, maxi(length - 10, 3)), y + rng.randi_range(3, ROW - 2), rng.randi_range(3, 9), 1, grain)
				_px(x + length - 1, y + 1, 1, ROW - 1, PLANK_SEAM)
				x += length
			y += ROW
	func _px(x: int, y: int, w: int, h: int, color: Color) -> void:
		var rect := Rect2(Vector2(x, y) * PIXEL, Vector2(w, h) * PIXEL).intersection(Rect2(Vector2.ZERO, size))
		if rect.has_area(): draw_rect(rect, color)

## Marco de madera tallada alrededor de la pared de tablones: borde oscuro, bisel claro, hueco oscuro y un filete dorado
## pegado al estante, más una sombra interior suave. Todo en bloques de 2 px, como el resto del arte.
class ShelfFrame extends Control:
	const RING := 12.0
	func _ring(inset: float, thickness: float, color: Color) -> void:
		var outer := Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0)
		draw_rect(Rect2(outer.position, Vector2(outer.size.x, thickness)), color)
		draw_rect(Rect2(outer.position + Vector2(0, outer.size.y - thickness), Vector2(outer.size.x, thickness)), color)
		draw_rect(Rect2(outer.position + Vector2(0, thickness), Vector2(thickness, outer.size.y - thickness * 2.0)), color)
		draw_rect(Rect2(outer.position + Vector2(outer.size.x - thickness, thickness), Vector2(thickness, outer.size.y - thickness * 2.0)), color)
	func _draw() -> void:
		draw_rect(Rect2(0, size.y, size.x, 8), Color(0, 0, 0, 0.4))
		_ring(0, RING, Color("4a2a12"))
		_ring(0, 3, Color("1c0d05"))
		_ring(3, 2, Color("7a4a22"))
		_ring(7, 3, Color("20110a"))
		_ring(10, 2, Color("c79a3c"))
		# Sombra interior sobre el estante.
		_ring(RING, 6, Color(0, 0, 0, 0.3))
		_ring(RING, 2, Color(0, 0, 0, 0.35))
