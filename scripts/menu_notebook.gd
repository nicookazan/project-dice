extends RefCounted
## La libreta del menú inicial (boceto aprobado 01/12/2026, corregido el mismo día): es la misma libreta de la mesa
## (`notebook.gd`: misma textura, mismo lugar, misma letra pixel a su tamaño) con las opciones escritas a lápiz, cada una
## apoyada en un renglón. La elegida (o con el foco) lleva resaltador. Lo que sigue a «Nueva partida» (elegir modo, la
## pregunta del tutorial) y a «Colecciones» aparece en la misma hoja. Los botones conservan nombre, texto y acción: solo
## cambian de aspecto.
const Notebook = preload("res://scripts/notebook.gd")
const INK := Color("2e2420")
const HIGHLIGHT := Color(1.0, 0.886, 0.31, 0.5)
## Los renglones de la hoja están cada 22 px desde y = 160 (dentro de la hoja). La letra (22 px de alto, línea base a 18)
## se apoya un par de píxeles arriba del renglón.
const FIRST_RULE := 160.0
const RULE := 22.0
const BASE_GAP := 2.0
## La letra va un 50 % más grande que la de la libreta de puntos (pedido del autor, 01/12/2026).
const SCALE := 1.5
const TEXT_LEFT := 30.0
const TEXT_WIDTH := 268.0

## Dibuja la hoja. `lines`: renglones de texto suelto (subtítulo). `entries`: [nombre del nodo, texto, acción, atenuada,
## desactivada, ayuda]. Las opciones empiezan en el tercer renglón y van de a dos renglones. Devuelve los botones.
static func build(host, menu: Control, title: String, lines: Array, entries: Array, line_step := 1) -> Array:
	var sheet := Control.new()
	sheet.name = "MenuNotebook"
	sheet.position = Notebook.ORIGIN
	sheet.size = Vector2(Notebook.SIZE) * 2
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var paper := TextureRect.new()
	paper.texture = Notebook.PAPER
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = sheet.size
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(paper)
	menu.add_child(sheet)
	if title != "":
		var big := Notebook.width(title, true, 2) <= Notebook.RIGHT - Notebook.LEFT
		var heading := write(sheet, title, 114.0 if big else FIRST_RULE - 4.0 - 18.0 * SCALE, 2.0 if big else SCALE, true)
		heading.name = "NotebookTitle"
	# `line_step` 2: un renglón de aire entre líneas (para listas largas, como Estadísticas).
	var row := line_step
	for line in lines:
		write(sheet, line, FIRST_RULE + RULE * row - BASE_GAP - 18.0 * SCALE, SCALE, false)
		row += line_step
	row = maxi(row, 3)
	var buttons: Array = []
	for entry in entries:
		if entry[0] == "": # renglón en blanco
			row += 2
			continue
		var item: Button = host.button(sheet, entry[1], Rect2(Vector2.ZERO, Vector2(TEXT_WIDTH / SCALE, 22)), entry[2], entry.size() > 4 and entry[4])
		item.name = entry[0]
		if entry.size() > 5: item.tooltip_text = entry[5]
		skin(item, FIRST_RULE + RULE * row - BASE_GAP - 18.0 * SCALE, entry.size() > 3 and entry[3])
		buttons.append(item)
		row += 2
	return buttons

## Letra de la libreta, sin marcos. `top` es dónde queda el borde de arriba de la letra, dentro de la hoja.
static func skin(item: Button, top: float, dim := false) -> void:
	var font: Font = Notebook.FONT
	item.scale = Vector2(SCALE, SCALE)
	item.size = Vector2(TEXT_WIDTH / SCALE, 22)
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.add_theme_font_override("font", font)
	item.add_theme_font_size_override("font_size", Notebook.FONT_SIZE)
	var ink := Color(INK, 0.55) if dim else INK
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: item.add_theme_color_override(color, ink)
	item.add_theme_color_override("font_disabled_color", Color(INK, 0.4))
	var plain := StyleBoxEmpty.new()
	for state in ["normal", "disabled", "hover", "pressed", "focus"]: item.add_theme_stylebox_override(state, plain)
	# El botón centra la letra por su alto de línea: se compensa para que quede donde se pidió.
	var inset := (item.size.y - font.get_height(Notebook.FONT_SIZE)) / 2.0
	item.position = Vector2(TEXT_LEFT, top - inset * SCALE)
	# Resaltador: pegado a la letra (alto de mayúscula a cola de la «p»), con un poco de aire a los lados.
	var marker := ColorRect.new()
	marker.name = "Marker"
	marker.color = HIGHLIGHT
	var text_width := font.get_string_size(item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Notebook.FONT_SIZE).x
	marker.position = Vector2(-4, inset + 4)
	marker.size = Vector2(text_width + 8, 18)
	marker.show_behind_parent = true
	marker.visible = false
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_child(marker)
	var refresh := func(): marker.visible = not item.disabled and (item.has_focus() or item.is_hovered())
	item.mouse_entered.connect(refresh)
	item.mouse_exited.connect(refresh)
	item.focus_entered.connect(refresh)
	item.focus_exited.connect(refresh)

## Renglón suelto en la letra de la libreta, a `scale`, con el borde de arriba de la letra en `top` (dentro de la hoja).
static func write(sheet: Control, value: String, top: float, scale: float, bold: bool) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", Notebook.BOLD if bold else Notebook.FONT)
	label.add_theme_font_size_override("font_size", Notebook.FONT_SIZE)
	label.add_theme_color_override("font_color", INK)
	label.scale = Vector2(scale, scale)
	label.position = Vector2(TEXT_LEFT, top)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(label)
	return label
