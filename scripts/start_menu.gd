extends RefCounted
## Menú inicial sobre la mesa (D20, paso PS2). Sin recuadro ni título: los botones van sobre el paño izquierdo y lo que
## sigue (elegir modo, la pregunta del tutorial, Colecciones) en el paño del medio. La mano de la ventana no está
## (`Backdrop.menu_mode`) y del fondo solo responde el mate: el termo y la calabaza lo ceban.
const Backdrop = preload("res://scripts/backdrop.gd")
const BarProps = preload("res://scripts/bar_props.gd")
const Coins = preload("res://scripts/coins.gd")
const Stickers = preload("res://scripts/stickers.gd")
const StickerBook = preload("res://scripts/sticker_book.gd")
const ItemTooltip = preload("res://scripts/item_tooltip.gd")
const CoinShelf = preload("res://scripts/coin_shelf.gd")
const AchievementShelf = preload("res://scripts/achievement_shelf.gd")
const SynergyBook = preload("res://scripts/synergy_book.gd")
const AchievementArt = preload("res://scripts/achievement_art.gd")
const Achievements = preload("res://scripts/achievements.gd")
const CoinArt = preload("res://scripts/coin_art.gd")
const Cups = preload("res://scripts/cups.gd")
const CupPreview = preload("res://scripts/cup_preview.gd")
const ValidationProfile = preload("res://scripts/validation_profile.gd")

## Paños de la mesa (coordenadas lógicas 1440 × 900), dentro del borde dorado. El izquierdo tiene el costado inclinado.
const PANO1 := Rect2(350, 320, 340, 330)
const PANO2 := Rect2(712, 320, 372, 330)
## Borde dorado del paño del medio: el izquierdo es recto (x 712) y el derecho se abre con la perspectiva de la mesa.
const PANO2_LEFT := 712.0

## Centro horizontal del paño del medio a la altura `y` (el borde derecho va de x 1028 arriba a x 1083 abajo).
static func pano2_center(y: float) -> float:
	return (PANO2_LEFT + 1040.0 + (y - 400.0) * 0.18) / 2.0

## Eje de la columna del paño del medio: su centro a media altura. Todo va alineado en esa columna (centrar cada fila
## a su altura las escalonaba).
static func pano2_axis() -> float:
	return roundf(pano2_center(PANO2.get_center().y))

## Rectángulo de ancho `w` centrado en el eje del paño del medio.
static func pano2_row(y: float, w: float, h: float) -> Rect2:
	return Rect2(roundf(pano2_axis() - w / 2.0), y, w, h)
## Columna de botones del paño izquierdo, ya corrida para no tocar el costado inclinado.
const COLUMN_X := 412.0
const COLUMN_W := 256.0
## La calabaza del mate, al lado del termo: el clic hace lo mismo que el termo (lo ceba).
const MATE_RECT := Rect2(1092, 418, 112, 124)
## Modos de juego: la campaña y los vasos; el lugar que queda, en gris, sin nombre (D20).
const GREY_MODES := 1

static func build(host) -> void:
	var menu := Control.new()
	menu.name = "MainMenu"
	menu.size = Vector2(1440, 900)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixelate(host, menu)
	host.ui.add_child(menu)
	var entries: Array = []
	if host.has_run_save(): entries.append(["ContinueRun", "Continuar partida", host.continue_run])
	entries.append(["NewRun", "Nueva partida", func(): host.request_navigation("new")])
	entries.append(["Collections", "Colecciones", func(): host.open_menu_panel("collections")])
	entries.append(["Options", "Opciones", host.show_options])
	entries.append(["Quit", "Salir", func(): host.request_navigation("quit")])
	if OS.has_feature("debug"): entries.append(["NewRunDebug", "Nueva partida debug", func(): host.request_navigation("new_debug")])
	var pitch := 54.0 if entries.size() > 5 else 60.0
	var top := PANO1.position.y + (PANO1.size.y - (entries.size() * pitch - (pitch - 46.0))) / 2.0
	var first: Button
	for index in entries.size():
		var entry: Array = entries[index]
		var item: Button = host.button(menu, entry[1], Rect2(COLUMN_X, top + index * pitch, COLUMN_W, 46), entry[2], false, index == 0)
		item.name = entry[0]
		if entry[0] == "NewRunDebug": item.add_theme_font_size_override("font_size", 15)
		if index == 0: first = item
	match host.menu_panel:
		"modes": _modes(host, menu)
		"tutorial": _tutorial(host, menu)
		"collections": _collections(host, menu)
		"cups": cup_picker(host)
		_: if is_instance_valid(first): first.grab_focus()
	if host.profile_message != "":
		var note: Label = host.label(menu, host.profile_message, Vector2(PANO1.position.x, 664), 15, host.gold, 740)
		note.name = "ProfileMessage"
	_mate(host)
	var unseen: Array = host.unseen_unlocks()
	if not unseen.is_empty(): unlock_notice(host, unseen)

## Textos y botones pixelados, como en la tienda: la letra de la interfaz pixel (sin suavizado) y los marcos con
## filtro «nearest». Se aplica a un contenedor y lo heredan todos sus hijos.
static func pixelate(host, container: Control) -> void:
	var pixel_theme: Theme = host.theme.duplicate()
	pixel_theme.default_font = ItemTooltip.pixel_font()
	container.theme = pixel_theme
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

## Paño del medio: título y, debajo, una columna de botones centrada entre los bordes dorados (`pano2_row`).
static func _panel(host, menu: Control, title: String, subtitle := "") -> Dictionary:
	var w := 272.0
	var heading := _centered(host, menu, title, pano2_row(PANO2.position.y + 16, w, 30), 24, host.gold)
	heading.name = "PanelTitle"
	var y := PANO2.position.y + 56
	if subtitle != "":
		_centered(host, menu, subtitle, pano2_row(y - 6, w + 20, 44), 16, host.cream)
		y += 44
	return {"w": w, "y": y}

static func _back(host, menu: Control, target: String) -> Button:
	var back: Button = host.button(menu, "Volver", pano2_row(PANO2.end.y - 58, 160, 40), func(): host.open_menu_panel(target))
	back.name = "PanelBack"
	return back

static func _modes(host, menu: Control) -> void:
	var at := _panel(host, menu, "ELEGÍ UN MODO")
	var campaign: Button = host.button(menu, "Campaña", pano2_row(at.y, at.w, 52), host.choose_campaign, false, true)
	campaign.name = "ModeCampaign"
	# Vasos (tema 5, 01/12/2026): la campaña con otro vaso, en el lugar del primer «Próximamente».
	var cups: Button = host.button(menu, "Vasos", pano2_row(at.y + 66, at.w, 46), func(): host.open_cups())
	cups.name = "ModeCups"
	for index in GREY_MODES:
		var grey: Button = host.button(menu, "Próximamente", pano2_row(at.y + 126 + index * 60, at.w, 46), func(): pass, true)
		grey.name = "ModeSoon_%d" % index
		grey.tooltip_text = "Modo todavía sin definir."
	_back(host, menu, "")
	campaign.grab_focus()

## «Elegí un vaso» (tema 5): los cinco vasos en fila, en el orden de la cadena. Los bloqueados en silueta, con la
## condición. Un clic (o el foco con el teclado) elige; «Jugar» arranca la campaña con ese vaso. Queda elegido el
## último vaso usado en esta partida guardada (`host.cup_choice`).
static func cup_picker(host) -> Control:
	var veil := Control.new()
	veil.name = "CupPicker"
	veil.size = Vector2(1440, 900)
	veil.z_index = 120
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	pixelate(host, veil)
	host.ui.add_child(veil)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.06, 0.07, 0.72)
	shade.size = veil.size
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.add_child(shade)
	var card: Panel = host.panel(veil, Rect2(250, 160, 940, 580), Color("0d1728"), host.gold)
	_centered(host, card, "ELEGÍ UN VASO", Rect2(0, 22, 940, 40), 30, host.gold).name = "CupTitle"
	var available: Array = host.available_cups()
	var frame: Panel = host.panel(card, Rect2(0, 0, 176, 262), Color(1, 1, 1, 0.04), host.gold)
	frame.name = "CupFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := _centered(host, card, "", Rect2(60, 360, 820, 34), 24, host.gold)
	name_label.name = "CupName"
	var text_label := _centered(host, card, "", Rect2(90, 398, 760, 60), 17, host.cream)
	text_label.name = "CupText"
	var play: Button = host.button(card, "Jugar", Rect2(220, 488, 320, 48), func(): host.choose_cup(host.cup_choice), false, true)
	play.name = "CupPlay"
	var back: Button = host.button(card, "Volver", Rect2(560, 488, 160, 48), func(): host.open_menu_panel("modes"))
	back.name = "CupBack"
	var slots: Array[Button] = []
	var select := func(id: String) -> void:
		var index := Cups.ORDER.find(id)
		frame.position = Vector2(30 + index * 178, 80)
		var open: bool = id in available
		name_label.text = Cups.name_of(id) if open else Cups.name_of(id) + " (bloqueado)"
		text_label.text = Cups.text_of(id) if open else Cups.unlock_hint(id)
		play.disabled = not open
		play.text = "Jugar con " + Cups.short_of(id) if open else "Bloqueado"
		if open: host.cup_choice = id
	for index in Cups.ORDER.size():
		var id: String = Cups.ORDER[index]
		var x := 30.0 + index * 178.0
		var preview := CupPreview.new()
		preview.cup_id = id
		preview.locked = id not in available
		preview.animated = host.motion_enabled()
		preview.calm = host.preferences.reduced_flashes
		preview.position = Vector2(x + 16, 92)
		preview.name = "CupPreview_" + id
		card.add_child(preview)
		var caption := _centered(host, card, Cups.name_of(id) if id in available else "?", Rect2(x, 300, 176, 30), 18, host.cream if id in available else Color("85867b"))
		caption.name = "CupCaption_" + id
		var slot := Button.new()
		slot.name = "Cup_" + id
		slot.position = Vector2(x, 80)
		slot.size = Vector2(176, 262)
		slot.flat = true
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "disabled"]: slot.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		slot.add_theme_stylebox_override("focus", host.box(Color.TRANSPARENT, Color.WHITE, 3))
		slot.pressed.connect(select.bind(id))
		slot.focus_entered.connect(select.bind(id))
		card.add_child(slot)
		slots.append(slot)
	var chosen: String = host.cup_choice if host.cup_choice in available else "classic"
	select.call(chosen)
	slots[Cups.ORDER.find(chosen)].grab_focus()
	return veil

## La pregunta del tutorial: solo la primera vez, con un progreso nuevo (D20; después se juega desde Opciones).
static func _tutorial(host, menu: Control) -> void:
	var at := _panel(host, menu, "CAMPAÑA", "¿Querés jugar el tutorial?")
	var yes: Button = host.button(menu, "Sí, jugar el tutorial", pano2_row(at.y + 6, at.w, 50), func(): host.start_new_run(-1, false, true), false, true)
	yes.name = "TutorialYes"
	var no: Button = host.button(menu, "No, ir a la campaña", pano2_row(at.y + 68, at.w, 48), func(): host.start_new_run())
	no.name = "TutorialNo"
	_back(host, menu, "modes").name = "TutorialBack"
	yes.grab_focus()

## Colecciones (PS7, versión básica sin boceto propio): vistas de solo lectura con nombre y descripción.
static func _collections(host, menu: Control) -> void:
	var at := _panel(host, menu, "COLECCIONES")
	var sections := [
		["CollectionDice", "Dados y gemas", host.show_dice_gallery],
		["CollectionComponents", "Materiales y elementos", host.show_component_gallery],
		["CollectionStickers", "Stickers", func(): open_stickers(host)],
		["CollectionCoins", "Medallas y monedas", func(): open_coins(host)],
		["CollectionSynergies", "Sinergias", func(): open_synergies(host)],
		["CollectionAchievements", "Logros", func(): open_achievements(host)]]
	var first: Button
	# Seis secciones desde las sinergias (tema 7): un poco más juntas para no tapar «Volver».
	for index in sections.size():
		var section: Array = sections[index]
		var item: Button = host.button(menu, section[1], pano2_row(at.y - 6 + index * 37, at.w, 34), section[2])
		item.name = section[0]
		if index == 0: first = item
	_back(host, menu, "")
	first.grab_focus()

## Stickers: el álbum del termo en modo colección (todos encendidos, con lo que da cada nivel).
static func open_stickers(host) -> Control:
	if is_instance_valid(host.sticker_book): return host.sticker_book
	var book := StickerBook.new()
	book.collection = true
	book.setup({}, ValidationProfile.stickers(), "trio")
	host.sticker_book = book
	host.ui.add_child(book)
	return book

## Monedas: estantes con todas las monedas, de a páginas.
static func open_coins(host) -> Control:
	var existing = host.ui.find_child("CoinShelf", false, false)
	if existing != null: return existing
	var shelf := CoinShelf.new()
	var profile: Dictionary = host.profile_view()
	shelf.unlocked = profile.unlocked_coins.duplicate()
	shelf.bosses_defeated = profile.bosses_defeated.duplicate()
	shelf.synergies_seen = profile.get("synergies_seen", []).duplicate()
	host.ui.add_child(shelf)
	return shelf

## Sinergias (tema 7): la tabla material × elemento, con las que ya activó la partida guardada en uso.
static func open_synergies(host) -> Control:
	var existing = host.ui.find_child("SynergyBook", false, false)
	if existing != null: return existing
	var book := SynergyBook.new()
	var profile: Dictionary = host.profile_view()
	book.synergies_seen = profile.get("synergies_seen", []).duplicate()
	host.ui.add_child(book)
	return book

## Logros: la vitrina, con lo conseguido en la partida guardada en uso.
static func open_achievements(host) -> Control:
	var existing = host.ui.find_child("AchievementShelf", false, false)
	if existing != null: return existing
	var shelf := AchievementShelf.new()
	var profile: Dictionary = host.profile_view()
	shelf.earned = profile.achievements.duplicate()
	shelf.bosses_defeated = profile.bosses_defeated.duplicate()
	shelf.synergies_seen = profile.get("synergies_seen", []).duplicate()
	shelf.unlocked = profile.unlocked_coins.duplicate()
	shelf.all_unlocked = profile.unlock_all
	host.ui.add_child(shelf)
	return shelf

## Aviso al volver al menú inicial (tema 4): lo desbloqueado desde la última vez, con el ícono del logro y la medalla
## que suma a la tienda. «Seguir» lo da por visto. Si hay muchos, se muestran los primeros y cuántos más hay.
const NOTICE_ROWS := 5
static func unlock_notice(host, unseen: Array) -> Control:
	var veil := Control.new()
	veil.name = "UnlockNotice"
	veil.size = Vector2(1440, 900)
	veil.z_index = 125
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	pixelate(host, veil)
	host.ui.add_child(veil)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.06, 0.07, 0.78)
	shade.size = veil.size
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.add_child(shade)
	var shown: Array = unseen.slice(0, NOTICE_ROWS)
	var height := 170.0 + shown.size() * 104.0 + (30.0 if unseen.size() > shown.size() else 0.0)
	var card: Panel = host.panel(veil, Rect2(370, 450 - height / 2.0, 700, height), Color("0d1728"), host.gold)
	var title := _centered(host, card, "¡DESBLOQUEASTE!" if unseen.size() > 1 else "¡LOGRO!", Rect2(0, 22, 700, 40), 30, host.gold)
	title.name = "NoticeTitle"
	for index in shown.size():
		var id: String = shown[index]
		var y := 80.0 + index * 104.0
		var icon := AchievementArt.new()
		icon.achievement_id = id
		icon.position = Vector2(36, y)
		icon.size = Vector2(64, 92)
		card.add_child(icon)
		host.label(card, Achievements.name_of(id), Vector2(118, y + 6), 22, host.gold, 420)
		var unlocks: Array = Achievements.unlocks_of(id)
		host.label(card, Achievements.text_of(id), Vector2(118, y + 38), 16, host.cream, 440 if not unlocks.is_empty() else 540)
		if unlocks.is_empty(): continue
		var coin: String = unlocks[0]
		var medal := CoinArt.new()
		medal.coin_id = coin
		medal.position = Vector2(574, y + 4)
		medal.size = Vector2(88, 84)
		card.add_child(medal)
		var cup := Cups.unlocked_by_achievement(id)
		var news := "Nueva en la tienda: «%s»" % Coins.definition(coin).name
		if cup != "": news += " · Nuevo vaso: %s" % Cups.name_of(cup)
		host.label(card, news, Vector2(118, y + 64), 15, Color("8fd0f0"), 440)
	if unseen.size() > shown.size():
		host.label(card, "Y %d más: mirá la vitrina en Colecciones." % (unseen.size() - shown.size()), Vector2(118, height - 100), 16, host.cream, 440)
	var ok: Button = host.button(card, "Seguir", Rect2(250, height - 64, 200, 44), host.dismiss_unlocks, false, true)
	ok.name = "NoticeOk"
	ok.grab_focus()
	return veil

static func _centered(host, parent: Node, text: String, rect: Rect2, size: int, color: Color) -> Label:
	var node: Label = host.label(parent, text, rect.position, size, color, rect.size.x)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return node

## Lo único del fondo que responde en el menú: el termo y la calabaza, que ceban el mate.
static func _mate(host) -> void:
	for spec in [["MenuMate", Backdrop.THERMOS_RECT, true], ["MenuMateCup", MATE_RECT, false]]:
		var zone: Button = host.button(host.ui, "", spec[1], func(): host.background.props.play("thermos"))
		zone.name = spec[0]
		zone.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed", "disabled"]: zone.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		if spec[2]: BarProps.attach_ring(zone, "thermos", host.background.props)
