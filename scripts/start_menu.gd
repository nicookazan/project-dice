extends RefCounted
## Menú inicial sobre la mesa (D20, paso PS2; rehecho el 01/12/2026). Las opciones van escritas a lápiz en una libreta al
## costado (`menu_notebook.gd`) y sobre el paño hay cinco dados con poderes al azar que se pueden levantar
## (`menu_dice.gd`). Lo que sigue (elegir modo, la pregunta del tutorial, el vaso) va en el paño del medio. La mano de la
## ventana no está (`Backdrop.menu_mode`) y del fondo solo responde el mate: el termo y la calabaza lo ceban.
const Backdrop = preload("res://scripts/backdrop.gd")
const MenuNotebook = preload("res://scripts/menu_notebook.gd")
const MenuDice = preload("res://scripts/menu_dice.gd")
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
const ProfileStore = preload("res://scripts/profile_store.gd")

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

## «Estadísticas», hoja General (temas 2 y 8): los números de la partida guardada en uso y, aparte, los récords de
## después de La Semilla («—» mientras no haya). Cada dato es [etiqueta, valor] (MenuNotebook.stat_row).
static func stats_lines(data: Dictionary) -> Array:
	var records := ProfileStore.endless_records(data)
	var shown := func(value: int) -> String: return str(value) if value > 0 else "—"
	var plays := int(data.get("plays", 0))
	var wins := int(data.get("wins", 0))
	return [["Partidas", str(plays)], ["Ganadas", str(wins)], ["Perdidas", str(maxi(plays - wins, 0))],
		["Nivel más alto", shown.call(int(data.get("best_level", 0)))], "", "#Tras La Semilla",
		["Mejor mano", shown.call(records.best_hand)], ["Total", shown.call(records.total)], ["Nivel", shown.call(records.level)]]

## «Estadísticas», hoja Grupos (tema 8): veces que se anotó cada grupo, sumando partidas, contra los 50 que desbloquean
## su medalla de maestría. Pasado el 50 se ve solo el número.
const MASTERY_GOAL := 50
static func group_lines(data: Dictionary) -> Array:
	var uses: Dictionary = data.get(ProfileStore.USES_KEY, {})
	var result: Array = []
	for category in preload("res://scripts/boss_rules.gd").CATEGORIES:
		var count := int(uses.get(category, 0))
		result.append([category, str(count) if count >= MASTERY_GOAL else "%d/%d" % [count, MASTERY_GOAL]])
	return result

static func build(host) -> void:
	var menu := Control.new()
	menu.name = "MainMenu"
	menu.size = Vector2(1440, 900)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixelate(host, menu)
	host.ui.add_child(menu)
	var entries: Array = []
	var title := ""
	var lines: Array = []
	match host.menu_panel:
		"collections":
			title = "COLECCIONES"
			entries.append(["CollectionStickers", "Stickers", func(): open_stickers(host)])
			entries.append(["CollectionCoins", "Medallas y monedas", func(): open_coins(host)])
			entries.append(["CollectionSynergies", "Sinergias", func(): open_synergies(host)])
			entries.append(["CollectionAchievements", "Logros", func(): open_achievements(host)])
			entries.append(["", ""])
			entries.append(["PanelBack", "← Volver", func(): host.open_menu_panel("")])
		"stats", "stats_groups":
			title = "ESTADÍSTICAS"
			var groups: bool = host.menu_panel == "stats_groups"
			lines = group_lines(host.profile_view()) if groups else stats_lines(host.profile_view())
			if groups: entries.append_array([["", ""], ["", ""]])
			entries.append(["PanelBack", "← Volver", func(): host.open_menu_panel("")])
			entries.append(["StatsPage", "General →" if groups else "Grupos →", func(): host.open_menu_panel("stats" if groups else "stats_groups"), false, false, "", "same_row"])
		"modes":
			title = "ELEGÍ UN MODO"
			# «Normal» abre el recuadro de vasos (tema 5): ahí se elige con qué vaso se juega la campaña.
			entries.append(["ModeNormal", "Normal", func(): host.open_cups()])
			entries.append(["ModeTutorial", "Tutorial", func(): host.start_new_run(-1, false, true)])
			entries.append(["", ""])
			entries.append(["PanelBack", "← Volver", func(): host.open_menu_panel("")])
		"tutorial":
			title = "CAMPAÑA"
			lines = ["¿Querés jugar", "el tutorial?"]
			entries.append(["TutorialYes", "Sí, jugar el tutorial", func(): host.start_new_run(-1, false, true)])
			entries.append(["TutorialNo", "No, ir a la campaña", func(): host.start_new_run()])
			entries.append(["", ""])
			entries.append(["TutorialBack", "← Volver", func(): host.open_menu_panel("modes")])
		_:
			if host.has_run_save(): entries.append(["ContinueRun", "Continuar partida", host.continue_run])
			entries.append(["NewRun", "Nueva partida", func(): host.request_navigation("new")])
			entries.append(["Collections", "Colecciones", func(): host.open_menu_panel("collections")])
			entries.append(["Stats", "Estadísticas", func(): host.open_menu_panel("stats")])
			entries.append(["Options", "Opciones", host.show_options])
			entries.append(["Quit", "Salir", func(): host.request_navigation("quit")])
			if OS.has_feature("debug"): entries.append(["NewRunDebug", "Nueva partida debug", func(): host.request_navigation("new_debug"), true])
	var items: Array = MenuNotebook.build(host, menu, title, lines, entries, 2 if host.menu_panel.begins_with("stats") else 1)
	var first: Button = items[0]
	if host.menu_panel != "cups":
		var dice := MenuDice.new()
		dice.host = host
		menu.add_child(dice)
	if host.menu_panel == "cups": cup_picker(host)
	else: first.grab_focus()
	if host.profile_message != "":
		var note: Label = host.label(menu, host.profile_message, Vector2(520, 664), 15, host.gold, 560)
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
		# El marco dorado (`CupFrame`) ya marca el vaso elegido; el aro de foco con su sombra lo oscurecía.
		slot.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		slot.pressed.connect(select.bind(id))
		slot.focus_entered.connect(select.bind(id))
		card.add_child(slot)
		slots.append(slot)
	var chosen: String = host.cup_choice if host.cup_choice in available else "classic"
	select.call(chosen)
	slots[Cups.ORDER.find(chosen)].grab_focus()
	return veil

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
	shelf.profile_data = profile.duplicate(true)
	host.ui.add_child(shelf)
	return shelf

## Sinergias (tema 7): la tabla material × elemento, con las que ya activó la partida guardada en uso.
static func open_synergies(host, focus := "") -> Control:
	var existing = host.ui.find_child("SynergyBook", false, false)
	if existing != null: return existing
	var book := SynergyBook.new()
	book.selected = focus
	var profile: Dictionary = host.profile_view()
	book.synergies_seen = profile.get("synergies_seen", []).duplicate()
	host.ui.add_child(book)
	book.z_index = 300  # por encima de los carteles del tutorial (200); _ready lo deja en 120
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
	shelf.profile_data = profile.duplicate(true)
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
	# Cada fila mide según el texto: si la descripción ocupa dos líneas, la línea azul baja y no se pisan.
	var font: Font = host.get_theme_default_font()
	var heights: Array = []
	var desc_heights: Array = []
	var total := 0.0
	for id in shown:
		var width := 440.0 if not Achievements.unlocks_of(id).is_empty() else 540.0
		var lines_h := font.get_multiline_string_size(Achievements.text_of(id), HORIZONTAL_ALIGNMENT_LEFT, width, 16).y + 2.0
		desc_heights.append(lines_h)
		var row := 38.0 + lines_h + (26.0 if not Achievements.unlocks_of(id).is_empty() else 0.0) + 8.0
		heights.append(maxf(row, 96.0) + 8.0)
		total += heights[-1]
	var height := 150.0 + total + (30.0 if unseen.size() > shown.size() else 0.0)
	var card: Panel = host.panel(veil, Rect2(370, 450 - height / 2.0, 700, height), Color("0d1728"), host.gold)
	var title := _centered(host, card, "¡DESBLOQUEASTE!" if unseen.size() > 1 else "¡LOGRO!", Rect2(0, 22, 700, 40), 30, host.gold)
	title.name = "NoticeTitle"
	var y := 80.0
	for index in shown.size():
		var id: String = shown[index]
		var icon := AchievementArt.new()
		icon.achievement_id = id
		icon.position = Vector2(36, y)
		icon.size = Vector2(64, 92)
		card.add_child(icon)
		host.label(card, Achievements.name_of(id), Vector2(118, y + 6), 22, host.gold, 420)
		var unlocks: Array = Achievements.unlocks_of(id)
		host.label(card, Achievements.text_of(id), Vector2(118, y + 38), 16, host.cream, 440 if not unlocks.is_empty() else 540)
		if not unlocks.is_empty():
			var coin: String = unlocks[0]
			var medal := CoinArt.new()
			medal.name = "NoticeMedal_" + coin
			medal.coin_id = coin
			medal.position = Vector2(574, y + 4)
			medal.size = Vector2(88, 84)
			# Al pasar el mouse por la medalla se lee qué hace (la misma ayuda que en la tienda).
			var data: Dictionary = Coins.definition(coin)
			medal.tooltip_text = "%s\n%s" % [data.get("name", coin), data.get("description", "")]
			card.add_child(medal)
			medal.mouse_filter = Control.MOUSE_FILTER_STOP  # CoinArt lo ignora al entrar al árbol
			var cup := Cups.unlocked_by_achievement(id)
			var news := "Nueva en la tienda: «%s»" % data.name
			if cup != "": news += " · Nuevo vaso: %s" % Cups.name_of(cup)
			host.label(card, news, Vector2(118, y + 40 + desc_heights[index] + 4), 15, Color("8fd0f0"), 440)
		y += heights[index]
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
