extends RefCounted
## La libreta de la mesa (boceto A, 28/11/2026): cuaderno pixel art con cada grupo desglosado en fichas de color, las
## cajas PUNTOS y ×MULT del grupo elegido y el total de la mano. Al pasar el mouse sobre un número sale su cuenta
## (meta "calc", la muestra NotebookTip). Solo presentación: lee la puntuación, nunca la cambia.
## Las medidas están en la grilla lógica (1 px lógico = 2×2 de pantalla), las mismas de tools/art/bocetos-libreta.

const Breakdown = preload("res://scripts/notebook_breakdown.gd")
const BossRules = preload("res://scripts/boss_rules.gd")
const Coins = preload("res://scripts/coins.gd")
const Game = preload("res://scripts/game.gd")
const PAPER = preload("res://assets/art/pixel-v3/ui/libreta-v4.png")
const ICONS = preload("res://assets/art/pixel-v3/ui/libreta-iconos-v4.png")
const FONT = preload("res://assets/art/pixel-v3/ui/letra-libreta.fnt")
const BOLD = preload("res://assets/art/pixel-v3/ui/letra-libreta-negrita.fnt")

const ORIGIN := Vector2(18, 18)
const SIZE := Vector2i(162, 326)
const FONT_SIZE := 22
## Línea de base de la letra dentro de su renglón de 22 px.
const BASELINE := 18
const LEFT := 15
const RIGHT := 149
const LIST_TOP := 79
const LIST_BOTTOM := 212
const FOOT := 266
const BOXES := 218
## Un color por origen, en tintas que se leen sobre el papel. Los recuadros usan los de die_card (fondo oscuro).
const INK := {
	"tinta": "2e2420", "tenue": "8a7a68", "numero": "6a34a8", "steel": "54657e", "copper": "b4561c", "gold": "9a7000", "wood": "7a4a18",
	"fire": "d8480a", "water": "0a78b8", "electricity": "8a7c00", "earth": "8a5a2a", "wind": "1f8a5c",
	"emerald": "0c8a40", "sapphire": "1c48cc", "ruby": "c80c28", "diamond": "0c8c94",
	"coin": "a06c00", "sticker": "b0207c", "boss": "7a1030", "lapicera": "244b91"}

## Zona de la hoja que se dibuja sola: rectángulos, icono, textos y borde dorado al pasar el mouse. Con meta "calc" es
## señalable. Juntar el dibujo en pocos nodos evita crear cientos de controles en cada redibujo.
class Mark extends Control:
	var blocks: Array = []
	var writes: Array = []
	var fill := Color.TRANSPARENT
	var underline := Color.TRANSPARENT
	var icon := -1
	var icon_color := Color.WHITE
	var icon_at := Vector2.ZERO
	var hovered := false

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_entered.connect(func(): hovered = true; queue_redraw())
		mouse_exited.connect(func(): hovered = false; queue_redraw())

	## Los textos que dibuja, en orden (los usan las pruebas).
	func drawn_text() -> String:
		return " ".join(writes.map(func(entry): return entry.text))

	func _draw() -> void:
		for block in blocks: draw_rect(block[0], block[1])
		if fill.a > 0: draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, size.y - 2)), fill)
		if underline.a > 0: draw_rect(Rect2(0, size.y - 2, size.x, 2), underline)
		if icon >= 0: draw_texture_rect_region(ICONS, Rect2(icon_at, Vector2(10, 10)), Rect2(icon * 5, 0, 5, 5), icon_color)
		for entry in writes:
			draw_set_transform(entry.at, 0.0, Vector2.ONE * entry.scale)
			var font: Font = BOLD if entry.bold else FONT
			if entry.shadow.a > 0: draw_string(font, Vector2(2.0 / entry.scale, BASELINE + 2.0 / entry.scale), entry.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, entry.shadow)
			draw_string(font, Vector2(0, BASELINE), entry.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, entry.color)
			draw_set_transform(Vector2.ZERO)
		if hovered and has_meta("calc"): draw_rect(Rect2(Vector2.ZERO, size), Color("ffbe28"), false, 2.0)

static func color(key: String) -> Color:
	return Color(INK.get("tinta" if key == "total" else key, INK.tinta))

static func width(text: String, bold := false, scale := 1) -> int:
	# El avance del último carácter incluye 1 px lógico de separación.
	var font: Font = BOLD if bold else FONT
	return int(maxf(0, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x / 2.0 - 1)) * scale

static func rect(parent: Mark, x: float, y: float, w: float, h: float, fill: Color) -> void:
	parent.blocks.append([Rect2(Vector2(x, y) * 2, Vector2(w, h) * 2), fill])

## Esquina izquierda de un texto según su alineación: 0 empieza en x, 1 centrado en x, 2 termina en x.
static func start_of(value: String, x: float, bold: bool, scale: int, align: int) -> float:
	if align == 1: return x - floorf(width(value, bold, scale) / 2.0)
	if align == 2: return x - width(value, bold, scale)
	return x

## Texto dibujado por la zona `parent` (sin nodo propio).
static func write(parent: Mark, value: String, x: float, y: float, ink: Color, bold := false, scale := 1, align := 0, shadow := Color.TRANSPARENT) -> void:
	parent.writes.append({"text": value, "at": Vector2(start_of(value, x, bold, scale, align), y) * 2, "color": ink, "bold": bold, "scale": scale, "shadow": shadow})

## Renglón con nodo propio, en la letra de la libreta (ver `start_of` para `align`).
static func text(parent: Control, value: String, x: float, y: float, ink: Color, bold := false, scale := 1, align := 0) -> Label:
	var node := Label.new()
	node.add_theme_font_override("font", BOLD if bold else FONT)
	node.add_theme_font_size_override("font_size", FONT_SIZE)
	node.add_theme_color_override("font_color", ink)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.text = value
	node.scale = Vector2.ONE * scale
	node.position = Vector2(start_of(value, x, bold, scale, align), y) * 2
	parent.add_child(node)
	return node

static func mark(parent: Control, x: float, y: float, w: float, h: float, calc: Dictionary = {}) -> Mark:
	var node := Mark.new()
	node.position = Vector2(x, y) * 2
	node.size = Vector2(w, h) * 2
	if not calc.is_empty(): node.set_meta("calc", calc)
	parent.add_child(node)
	return node

## Botón invisible sobre un texto (elegir grupo, abrir el detalle).
static func hotspot(parent: Control, x: float, y: float, w: float, h: float, action: Callable) -> Button:
	var node := Button.new()
	node.position = Vector2(x, y) * 2
	node.size = Vector2(w, h) * 2
	for state in ["normal", "hover", "pressed", "disabled"]: node.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("ffbe28")
	focus.set_border_width_all(2)
	node.add_theme_stylebox_override("focus", focus)
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.pressed.connect(action)
	parent.add_child(node)
	return node

static func chip_width(term: Dictionary) -> int:
	return width(Breakdown.text(term), true) + 5 + (7 if term.icon >= 0 else 0)

static func chip(parent: Control, term: Dictionary, x: float, y: float) -> Mark:
	var ink := color(term.color)
	var node := mark(parent, x, y, chip_width(term), 13, term.info)
	node.fill = Color("fbf2da").lerp(ink, 0.16)
	node.underline = ink
	var at := 3
	if term.icon >= 0:
		node.icon = term.icon
		node.icon_color = ink
		node.icon_at = Vector2(at, 4) * 2
		at += 7
	write(node, Breakdown.text(term), at, 0, ink, true)
	return node

## Recorta con puntos suspensivos lo que no entra en `limit` píxeles lógicos.
static func fit(value: String, limit: int, bold := false) -> String:
	if width(value, bold) <= limit: return value
	var cut := value
	while cut.length() > 1 and width(cut + "…", bold) > limit: cut = cut.left(-1)
	return cut.strip_edges() + "…"

## Identidad de un grupo dentro de su mano: la elección de las cajas no pasa a la mano siguiente.
static func row_key(game, row: Dictionary) -> String:
	return "%d.%d.%d|%s:%s" % [game.level_index, game.rival, game.hand, row.get("category", ""), str(row.get("ids", []))]

## `blank`: la hoja vacía del cobro (D20), solo con el título.
static func build(main, blank := false) -> Control:
	var note := Mark.new()
	note.name = "PlayerNotebook"
	note.position = ORIGIN
	note.size = Vector2(SIZE) * 2
	note.mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := TextureRect.new()
	paper.texture = PAPER
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = note.size
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.show_behind_parent = true
	note.add_child(paper)
	if blank:
		text(note, "LIBRETA", LEFT, 17, color("tinta"), true, 2)
		main.ui.add_child(note)
		return note
	var game = main.game
	_header(main, note)
	var hidden: bool = game.phase == "play" and BossRules.forecast_hidden(game.boss_context())
	var score: Dictionary = game.preview() if game.phase == "play" else game.last_score
	if score.is_empty() or hidden: score = {"total": 0, "rows": [], "served": false}
	var context := {"names": main.source_name, "boss_rule": game.boss_rule, "boss_state": game.boss_state, "hand": game.hand}
	var groups: Array = score.rows.map(func(row): return Breakdown.group(row, context))
	var selectable: Array = range(groups.size()).filter(func(i): return not groups[i].flat)
	var active: int = -1 if selectable.is_empty() else selectable[0]
	for i in selectable:
		if row_key(game, score.rows[i]) == main.notebook_group: active = i
	_list(main, note, score, groups, active, selectable.size() > 1, hidden)
	_boxes(note, groups[active] if active >= 0 else {}, hidden)
	_footer(main, note, score, hidden)
	main.ui.add_child(note)
	main.update_notebook_messages()
	return note

static func _header(main, note: Mark) -> void:
	var game = main.game
	var ink := color("tinta")
	var faint := color("tenue")
	text(note, "PUNTOS", LEFT, 17, faint)
	text(note, "Nivel %d · Rival %d/%d" % [game.level_index + 1, game.rival + 1, game.level_encounters.size()], RIGHT, 17, faint, false, 1, 2)
	var points := str(game.points)
	var target := "/ %d" % game.target()
	var money: String = main.money_text(game.cash)
	var scale := 2 if width(points, true, 2) + width(target, true) + width(money, true, 2) + 11 <= RIGHT - LEFT else 1
	text(note, points, LEFT, 27 if scale == 2 else 33, ink, true, scale)
	text(note, target, LEFT + width(points, true, scale) + 5, 33, faint, true)
	text(note, money, RIGHT, 27, color("coin"), true, 2, 2)
	text(note, "Mano %d/%d" % [game.hand, game.hand_limit()], LEFT, 48, ink, true)
	# Tiradas: un cuadrito por tirada de la mano; los llenos son las que quedan.
	var rolls: int = maxi(Game.BASE_ROLLS, game.rolls_made + game.rolls_left)
	var info := Breakdown.info("Tiradas", "tinta", [], ["Quedan %d" % game.rolls_left])
	if rolls <= 6:
		var start := RIGHT - rolls * 6 + 1
		text(note, "Tiradas", start - 4, 48, ink, true, 1, 2)
		var pips := mark(note, start - 1, 50, rolls * 6 + 1, 7, info)
		pips.name = "RollPips"
		pips.set_meta("rolls_left", game.rolls_left)
		for i in range(rolls):
			rect(pips, 1 + i * 6, 1, 5, 5, ink)
			rect(pips, 2 + i * 6, 2, 3, 3, color("lapicera") if i < game.rolls_left else Color("f4e8c8"))
	else:
		var counter := text(note, "Tiradas: %d" % game.rolls_left, RIGHT, 48, ink, true, 1, 2)
		counter.name = "RollPips"
		counter.set_meta("rolls_left", game.rolls_left)
	# Cinta del jefe: rosada mientras todavía no llegó; oscura cuando se está jugando contra él.
	var current: bool = game.is_boss()
	var boss_name: String = game.boss_name() if current else game.boss_rule.name
	var room := RIGHT - LEFT - 12
	var caption := "Jefe: " + boss_name
	if width(caption, true) > room: caption = fit(boss_name, room, true)
	var title: String = ("Jefe · " if current else "Próximo jefe · ") + boss_name
	var ribbon := mark(note, LEFT - 1, 60, RIGHT - LEFT + 2, 15,
		Breakdown.info(title, "boss", [BossRules.description(game.boss_rule, game.boss_state, game.hand)], []))
	ribbon.name = "EncounterRule"
	ribbon.fill = color("boss") if current else Color("e8c4b0")
	ribbon.underline = ribbon.fill
	ribbon.icon = Breakdown.ICON_BOSS
	ribbon.icon_color = Color("f4e8c8") if current else color("boss")
	ribbon.icon_at = Vector2(4, 5) * 2
	write(ribbon, caption, 13, 2, ribbon.icon_color, true)

static func _list(main, note: Mark, score: Dictionary, groups: Array, active: int, choose: bool, hidden: bool) -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "NotebookGroups"
	scroll.position = Vector2(LEFT - 2, LIST_TOP) * 2
	scroll.size = Vector2(RIGHT - LEFT + 6, LIST_BOTTOM - LIST_TOP) * 2
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar := scroll.get_v_scroll_bar()
	var track := StyleBoxEmpty.new()
	track.content_margin_left = 2
	track.content_margin_right = 2
	bar.add_theme_stylebox_override("scroll", track)
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color("b89c6c")
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]: bar.add_theme_stylebox_override(state, grabber)
	note.add_child(scroll)
	var page := Mark.new()
	scroll.add_child(page)
	var ink := color("tinta")
	var faint := color("tenue")
	# Coordenadas dentro de la lista: el texto empieza en x=2.
	var left := 2
	var right := RIGHT - LEFT + 2
	var y := 1
	for n in range(groups.size()):
		var group: Dictionary = groups[n]
		var row: Dictionary = score.rows[n]
		var final_ink := color("lapicera") if main.game.phase != "play" else ink
		if choose and n == active: rect(page, left - 2, y + 1, right - left + 4, 10, Color("ffe27a"))
		var total := Breakdown.number(group.total)
		var total_width := width(total, true)
		var room := right - left - total_width - 6
		if group.flat:
			var offset := 0
			if group.icon >= 0:
				var badge := mark(page, left, y + 4, 5, 5)
				badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				badge.icon = group.icon
				badge.icon_color = color(group.color)
				offset = 8
			text(page, fit(group.title, room - offset, true), left + offset, y, color(group.color), true).name = "GroupTitle_%d" % n
		else:
			text(page, fit(group.title, room, true), left, y, ink, true).name = "GroupTitle_%d" % n
			if choose:
				var key := row_key(main.game, row)
				var pick := hotspot(page, left - 2, y, mini(width(group.title, true) + 12, room + 4), 11, func():
					main.notebook_group = key
					main.render())
				pick.name = "GroupSelect_%d" % n
		var total_label := text(page, total, right, y, final_ink, true, 1, 2)
		total_label.name = "GroupValue_%d" % n
		var detail: Button = hotspot(page, right - total_width - 2, y, total_width + 3, 11, func(): main.show_detail(row))
		detail.name = "GroupTotal_%d" % n
		detail.set_meta("calc", group.total_info)
		rect(page, left, y + 11, right - left, 1, ink)
		y += 14
		if group.flat: continue
		for section in [["Puntos = " + Breakdown.number(group.subtotal), group.points, group.points_info],
				["Mult = ×" + Breakdown.number(group.multiplier), group.mult, group.mult_info]]:
			var head := mark(page, left, y, width(section[0], true) + 1, 11, section[2])
			write(head, section[0], 0, 0, faint, true)
			y += 10
			var x := left
			for term in section[1]:
				if x + chip_width(term) > right and x > left:
					x = left
					y += 15
				chip(page, term, x, y)
				x += chip_width(term) + 3
			y += 15
		if not group.copies.is_empty():
			var label_text := "Copia" if group.copies.size() == 1 else "Copias ×" + Breakdown.number(1 + group.copy_count)
			write(page, label_text, left, y, faint, true)
			var x := left + width(label_text, true) + 8
			for term in group.copies:
				if x + chip_width(term) > right:
					x = left
					y += 15
				chip(page, term, x, y)
				x += chip_width(term) + 3
			y += 16
		y += 2
	if groups.is_empty():
		var empty := text(page, "Previsión oculta: la ves\nal anotar." if hidden else "Tirá los dados para\nempezar.", left, 4, ink)
		empty.add_theme_constant_override("line_spacing", 0)
		y = 30
	page.custom_minimum_size = Vector2(right + 1, y) * 2
	# La posición de la lista se conserva entre redibujos.
	scroll.set_deferred("scroll_vertical", main.notebook_scroll)
	bar.value_changed.connect(func(value): main.notebook_scroll = int(value))

static func _boxes(note: Mark, group: Dictionary, hidden: bool) -> void:
	var height := 42
	var middle := (LEFT + RIGHT) / 2
	rect(note, LEFT, BOXES - 6, RIGHT - LEFT, 3, Color("140d0a"))
	rect(note, LEFT, BOXES, RIGHT - LEFT, height, Color("2a1a14"))
	var missing := "?" if hidden else "-"
	var boxes := [
		["BoxPoints", LEFT + 1, middle, ["5cc8ff", "0c8ce0", "085c9c"], "PUNTOS", "subtotal"],
		["BoxMult", middle + 1, RIGHT - 1, ["ff6a6a", "dc202c", "90101c"], "×MULT", "multiplier"]]
	for box in boxes:
		var from: int = box[1]
		var to: int = box[2]
		var tones: Array = box[3]
		var w := to - from
		var value: String = Breakdown.number(group[box[5]]) if group.has(box[5]) else missing
		var scale := 2 if width(value, true, 2) <= w - 4 else 1
		var center := from + w / 2
		# Las cajas no abren recuadro al señalarlas: su cuenta ya está arriba (pedido del autor, 28/11).
		var zone := mark(note, from, BOXES + 1, w, height - 2)
		zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		zone.name = box[0]
		zone.set_meta("value", value)
		rect(zone, 0, 0, w, height - 2, Color(tones[1]))
		rect(zone, 0, 0, w, 2, Color(tones[0]))
		rect(zone, 0, height - 5, w, 3, Color(tones[2]))
		var shadow := Color("1a0c10")
		var middle_x := center - from
		write(zone, value, middle_x, 2 if scale == 2 else 8, Color.WHITE, true, scale, 1, shadow)
		write(zone, box[4], middle_x, 23, Color.WHITE, true, 1, 1, shadow)
	# El diamante no es puntos ni mult: sello en la esquina de la caja roja.
	if not group.is_empty() and not group.copies.is_empty():
		var stamp: Dictionary = group.copies[0].duplicate()
		if group.copies.size() > 1:
			stamp.op = "×"
			stamp.value = 1 + group.copy_count
		var w := chip_width(stamp)
		rect(note, RIGHT - 1 - w - 1, BOXES - 8, w + 2, 15, Color("2a1a14"))
		var seal := chip(note, stamp, RIGHT - 1 - w, BOXES - 7)
		seal.name = "CopyStamp"
		seal.remove_meta("calc")
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE

static func _footer(main, note: Mark, score: Dictionary, hidden: bool) -> void:
	var game = main.game
	var ink := color("tinta")
	var final_ink := color("lapicera") if game.phase != "play" else ink
	rect(note, LEFT, FOOT - 3, RIGHT - LEFT, 1, ink)
	rect(note, LEFT, FOOT - 1, RIGHT - LEFT, 1, ink)
	var total := "?" if hidden else Breakdown.number(score.total)
	var total_width := width(total, true, 2)
	var room := RIGHT - LEFT - total_width - 8
	text(note, "TOTAL DE MANO" if width("TOTAL DE MANO", true) <= room else "TOTAL", LEFT, FOOT + 2, ink, true)
	var served: bool = score.get("served", false)
	var state: String = "Previsión oculta" if hidden else ("Previsión" if game.phase == "play" else "Anotado") + (" · SERVIDA" if served else "")
	if width(state) > room and served: state = "Prev. servida" if game.phase == "play" else "Anot. servida"
	text(note, state, LEFT, FOOT + 13, final_ink if game.phase != "play" else color("tenue"))
	var total_label := text(note, total, RIGHT, FOOT, final_ink, true, 2, 2)
	total_label.name = "NotebookTotal"
	if not hidden and not score.rows.is_empty():
		mark(note, RIGHT - total_width - 1, FOOT + 1, total_width + 2, 19, Breakdown.hand_total(score))
	# Renglones de abajo: la selección o, si no hay, el estado; el aviso corto de cada acción pasa por encima.
	if main.flip_slot >= game.coin_inventory.consumables.size() or game.phase != "play": main.flip_slot = -1
	var status: Array[String] = [main.purchase_error if not main.purchase_error.is_empty() else game.message]
	if game.boss_shield_active: status.append("Escudo de jefe activo en esta mano.")
	for impulse in game.impulses: status.append("Impulso activo: %s." % Coins.definition(impulse).name)
	if game.double_mult: status.append("Doble mult activo en esta mano.")
	var selection: String = main.selection_preview().text if not main.selected.is_empty() else ""
	var everything: Array = ([selection] if selection != "" else []) + status
	var zone := mark(note, LEFT - 1, FOOT + 23, RIGHT - LEFT + 2, 31, Breakdown.info("Avisos", "tinta", everything, []))
	zone.name = "NotebookMessages"
	main.notebook_status = _paragraph(note, selection if selection != "" else "\n".join(status), ink if selection != "" else color("lapicera"))
	main.notebook_status.name = "NotebookStatus"
	main.feedback_label = _paragraph(note, main.feedback_text, color("lapicera"))
	main.feedback_label.name = "NotebookFeedback"

## Renglones de abajo: se parten dentro de la hoja y entran hasta tres.
static func _paragraph(note: Control, value: String, ink: Color) -> Label:
	var node := Label.new()
	node.add_theme_font_override("font", FONT)
	node.add_theme_font_size_override("font_size", FONT_SIZE)
	node.add_theme_color_override("font_color", ink)
	node.add_theme_constant_override("line_spacing", -4)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# El corte de renglón va antes que el texto: así la etiqueta no toma el ancho del renglón entero.
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.max_lines_visible = 3
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	node.position = Vector2(LEFT, FOOT + 24) * 2
	node.size = Vector2((RIGHT - LEFT) * 2 + 4, 62)
	node.text = value
	note.add_child(node)
	return node
