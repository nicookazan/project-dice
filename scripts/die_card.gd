extends Control
## Ficha de un dado: material · gema · elemento en color, sus seis caras (la actual en dorado) y cuánto vale.
## Se ve al pasar el mouse sobre un dado: sobre la tela izquierda en la mesa, arriba del dado en la tienda.
## Solo presentación: lee el estado, nunca lo cambia.

const Rules = preload("res://scripts/rules.gd")
const Materials = preload("res://scripts/materials.gd")
const BossRules = preload("res://scripts/boss_rules.gd")
const FeltLayout = preload("res://scripts/felt_layout.gd")
const Tip = preload("res://scripts/item_tooltip.gd")
const Synergies = preload("res://scripts/synergies.gd")

enum Style { FELT, SHOP }

## Colores aprobados en los bocetos.
const COLORS := {
	"steel": "b8c4d4", "copper": "e89a5c", "wood": "b97a3c",
	"emerald": "55d890", "ruby": "ff5f70", "sapphire": "74a4f0", "diamond": "cdf2ff",
	"fire": "ff8e30", "water": "52bcf2", "electricity": "ffe24f", "earth": "c4955a", "wind": "a4e6c6",
	"gold": "f0c850", "dim": "8f8676", "text": "fff0c7"}
const NAMES := {
	"steel": "Hierro", "copper": "Cobre", "gold": "Oro", "wood": "Madera",
	"emerald": "Esmeralda", "ruby": "Rubí", "sapphire": "Zafiro", "diamond": "Diamante",
	"fire": "Fuego", "water": "Agua", "electricity": "Electricidad", "earth": "Tierra", "wind": "Viento"}
const HINTS := {
	"steel": "+3 puntos cada vez que se conserva al relanzar otros dados. Si se relanza, vuelve a 0.",
	"copper": "+0,5 al multiplicador cada vez que se relanza.",
	"gold": "+$3 si está en la combinación de la mano que gana el encuentro.",
	"wood": "Recuerda los números que sacó en esta mano: cuando forma grupo, los suma todos como puntos.",
	"emerald": "Duplica los puntos propios del dado.",
	"sapphire": "Suma +2 al multiplicador del grupo.",
	"ruby": "Multiplica ×1,5 el multiplicador, después de las sumas.",
	"diamond": "Añade una copia del resultado final del grupo.",
	"fire": "+5 puntos si muestra 4, 5 o 6 y está en un grupo armado (par o más).",
	"water": "+5 puntos si muestra 1, 2 o 3 y está en un grupo armado (par o más).",
	"electricity": "+3 puntos por cada otro dado de su grupo con igual número.",
	"earth": "+2 puntos por cada otro dado conservado al relanzar otros dados.",
	"wind": "+0,5 al multiplicador por relanzamiento propio; pide combinación desde par."}
const HINT_GAP := 6.0
const HINT_PAD := Vector2(26.0, 8.0)
const HINT_FONT_SIZE := 16
const FELT_TOP := 322.0
const FELT_HEIGHT := 88.0
const FELT_FILL := Color(0.17, 0.03, 0.07, 0.96)
const FELT_EDGE := Color(0.93, 0.73, 0.40)
const SHOP_SIZE := Vector2(320, 90)
const SHOP_MARGIN := 16

var felt_panel: Polygon2D
var felt_border: Line2D
var shop_panel: PanelContainer
var label: RichTextLabel
var shop_hint_panel: PanelContainer
var hint_panel: Polygon2D
var hint_border: Line2D
var hint_label: RichTextLabel
var shown_synergies: Array = []

func _ready() -> void:
	name = "DieCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 90
	felt_panel = Polygon2D.new()
	felt_panel.color = FELT_FILL
	add_child(felt_panel)
	felt_border = Line2D.new()
	felt_border.closed = true
	felt_border.width = 2.0
	felt_border.default_color = FELT_EDGE
	add_child(felt_border)
	shop_panel = PanelContainer.new()
	shop_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := Tip.skin()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: skin.set_content_margin(side, SHOP_MARGIN)
	shop_panel.add_theme_stylebox_override("panel", skin)
	add_child(shop_panel)
	shop_hint_panel = PanelContainer.new()
	shop_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_hint_panel.add_theme_stylebox_override("panel", skin.duplicate())
	add_child(shop_hint_panel)
	label =RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("normal_font", Tip.pixel_font())
	label.add_theme_font_size_override("normal_font_size", 18)
	label.add_theme_color_override("default_color", Color(COLORS.text))
	add_child(label)
	hint_panel = Polygon2D.new()
	hint_panel.color = FELT_FILL
	add_child(hint_panel)
	hint_border = Line2D.new()
	hint_border.closed = true
	hint_border.width = 2.0
	hint_border.default_color = FELT_EDGE
	add_child(hint_border)
	hint_label = RichTextLabel.new()
	hint_label.bbcode_enabled = true
	hint_label.scroll_active = false
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.add_theme_font_override("normal_font", Tip.pixel_font())
	hint_label.add_theme_font_size_override("normal_font_size", HINT_FONT_SIZE)
	hint_label.add_theme_color_override("default_color", Color(COLORS.text))
	add_child(hint_label)
	hide()

## Muestra la ficha de `die`. En la tienda, `anchor` es el rectángulo del dado y la ficha va arriba.
## `synergies` (tema 7): sinergias del dado en la mesa (Game.table_synergies); van en la ventana de arriba.
func show_for(die: Dictionary, global_points: Dictionary, boss_context: Dictionary, style: Style, anchor := Rect2(), felt_top := FELT_TOP, synergies: Array = []) -> void:
	shown_synergies = synergies
	label.text = bbcode(die, global_points, boss_context)
	if style == Style.FELT:
		var points := FeltLayout.band(felt_top, felt_top + FELT_HEIGHT)
		felt_panel.polygon = points
		felt_border.points = points
		felt_panel.show()
		felt_border.show()
		shop_panel.hide()
		label.position = Vector2(FeltLayout.left(felt_top + FELT_HEIGHT) + 26.0, felt_top + 8.0)
		label.size = Vector2(FeltLayout.RIGHT - label.position.x - 14.0, 76.0)
		show_hints(die, boss_context, felt_top)
	else:
		felt_panel.hide()
		felt_border.hide()
		shop_panel.show()
		shop_panel.custom_minimum_size = SHOP_SIZE
		shop_panel.size = SHOP_SIZE
		var x := clampf(anchor.get_center().x - SHOP_SIZE.x / 2.0, 8.0, 1440.0 - SHOP_SIZE.x - 8.0)
		shop_panel.position = Vector2(x, anchor.position.y - SHOP_SIZE.y - 10.0)
		label.position = shop_panel.position + Vector2(SHOP_MARGIN, SHOP_MARGIN)
		label.size = SHOP_SIZE - Vector2(SHOP_MARGIN, SHOP_MARGIN) * 2.0
		show_shop_hints(die, boss_context)
	show()

func show_shop_hints(die: Dictionary, boss_context: Dictionary) -> void:
	var lines := hint_lines(die, boss_context)
	if lines.rich.is_empty():
		hide_hints()
		return
	hint_panel.hide()
	hint_border.hide()
	var inner := SHOP_SIZE.x - SHOP_MARGIN * 2.0
	var text_height := Tip.pixel_font().get_multiline_string_size("\n".join(lines.plain), HORIZONTAL_ALIGNMENT_LEFT, inner, HINT_FONT_SIZE).y + 6.0
	var height := text_height + SHOP_MARGIN * 2.0
	shop_hint_panel.custom_minimum_size = Vector2(SHOP_SIZE.x, height)
	shop_hint_panel.size = Vector2(SHOP_SIZE.x, height)
	shop_hint_panel.position = Vector2(shop_panel.position.x, shop_panel.position.y - height - HINT_GAP)
	shop_hint_panel.show()
	hint_label.text = "\n".join(lines.rich)
	hint_label.position = shop_hint_panel.position + Vector2(SHOP_MARGIN, SHOP_MARGIN)
	hint_label.size = Vector2(inner, text_height)
	hint_label.show()

func hint_lines(die: Dictionary, boss_context: Dictionary) -> Dictionary:
	var rich: Array[String] = []
	var plain: Array[String] = []
	for entry in [["material", die.get("material", "")], ["shell", die.get("shell", "")], ["element", die.get("element", "")]]:
		var id: String = entry[1]
		var key := Materials.base_of(id) if entry[0] == "material" and NAMES.has(id) else id
		if not NAMES.has(id) or not HINTS.has(key): continue
		if BossRules.suspended(boss_context, entry[0], key): continue
		if entry[0] == "shell" and die.get("shell_broken", false): continue
		rich.append("%s: %s" % [color_text(id, NAMES[id]), HINTS[key]])
		plain.append("%s: %s" % [NAMES[id], HINTS[key]])
	# Sinergias del dado (tema 7): nombre en el color de su elemento; las de entre dados dicen con cuántos.
	for id in shown_synergies:
		var name := "Sinergia %s" % Synergies.name_of(id)
		var text := Synergies.text_of(id)
		if Synergies.kind_of(id) == "pair": text = "(con otro dado igual) " + text
		rich.append("%s: %s" % [color_text(Synergies.element_of(id), name), text])
		plain.append("%s: %s" % [name, text])
	return {"rich": rich, "plain": plain}

## Ventana sobre la ficha con lo que hace cada modificador del dado (mismo ancho que la ficha).
func show_hints(die: Dictionary, boss_context: Dictionary, felt_top: float) -> void:
	shop_hint_panel.hide()
	var lines := hint_lines(die, boss_context)
	var rich: Array = lines.rich
	var plain: Array = lines.plain
	if rich.is_empty():
		hide_hints()
		return
	var bottom := felt_top - HINT_GAP
	var x_left := FeltLayout.left(bottom) + HINT_PAD.x
	var width := FeltLayout.RIGHT - x_left - 14.0
	var text_height := Tip.pixel_font().get_multiline_string_size("\n".join(plain), HORIZONTAL_ALIGNMENT_LEFT, width, HINT_FONT_SIZE).y + 6.0
	var top := bottom - maxf(text_height + HINT_PAD.y * 2.0, 50.0)
	# El paño se angosta hacia arriba: se vuelve a medir con el ancho de arriba (con las sinergias el texto es más largo).
	for pass_index in 2:
		var narrow := FeltLayout.RIGHT - (FeltLayout.left(top) + HINT_PAD.x) - 14.0
		text_height = Tip.pixel_font().get_multiline_string_size("\n".join(plain), HORIZONTAL_ALIGNMENT_LEFT, narrow, HINT_FONT_SIZE).y + 6.0
		top = bottom - maxf(text_height + HINT_PAD.y * 2.0, 50.0)
	# Rectángulo recto: el costado izquierdo no sigue la inclinación de la tela (cierra derecho abajo).
	var x0 := FeltLayout.left(top) + 6.0
	var x1 := FeltLayout.RIGHT - 6.0
	var points := PackedVector2Array([Vector2(x0, top), Vector2(x1, top), Vector2(x1, bottom), Vector2(x0, bottom)])
	hint_panel.polygon = points
	hint_border.points = points
	hint_label.text = "\n".join(rich)
	hint_label.position = Vector2(FeltLayout.left(top) + HINT_PAD.x, top + HINT_PAD.y)
	hint_label.size = Vector2(FeltLayout.RIGHT - hint_label.position.x - 14.0, text_height)
	hint_panel.show()
	hint_border.show()
	hint_label.show()

func hide_hints() -> void:
	hint_panel.hide()
	hint_border.hide()
	shop_hint_panel.hide()
	hint_label.hide()

# ---------- contenido ----------

static func color_text(color: String, text: String) -> String:
	return "[color=#%s]%s[/color]" % [COLORS[color], text]

## Una pieza del dado: en su color; tachada y apagada si está rota o suspendida.
static func part(family: String, id: String, die: Dictionary, boss_context: Dictionary) -> String:
	if not NAMES.has(id): return ""   # sin material/gema/elemento ("" o "basic")
	var name: String = NAMES[id]
	if BossRules.suspended(boss_context, family, Materials.base_of(id) if family == "material" else id): return color_text("dim", "[s]%s[/s] suspendido por el jefe" % name)
	if family == "shell" and die.get("shell_broken", false): return color_text("dim", "[s]%s[/s] rota" % name)
	return color_text(id, name)

static func parts_line(die: Dictionary, boss_context: Dictionary) -> String:
	var parts: Array[String] = []
	for entry in [["material", die.get("material", "")], ["shell", die.get("shell", "")], ["element", die.get("element", "")]]:
		var text := part(entry[0], entry[1], die, boss_context)
		if text != "": parts.append(text)
	return " · ".join(parts) if not parts.is_empty() else color_text("dim", "Dado común")

static func faces_line(die: Dictionary) -> String:
	var faces: Array[String] = []
	for face in die.faces:
		faces.append(color_text("gold", str(face)) if die.value > 0 and face == die.value else str(face))
	return " · ".join(faces)

## Puntos propios del dado según la puntuación: su número, la mejora global de ese número, el bono del acero y la
## pérdida de cara de un jefe. Lo que depende de la jugada (gema, elemento, monedas) se explica en Inspeccionar.
static func worth(die: Dictionary, global_points: Dictionary, boss_context: Dictionary) -> int:
	if die.value <= 0: return 0
	var additions: Array = []
	var global_bonus: int = global_points.get(str(die.value), 0)
	if global_bonus > 0: additions.append({"source": "number:global:" + str(die.value), "amount": global_bonus})
	var face_loss: float = die.value - die.value * BossRules.face_scale(boss_context, die.value)
	if face_loss > 0: additions.append({"source": "boss:face:" + str(die.value), "amount": -face_loss})
	var steel_bonus := 0.0 if BossRules.suspended(boss_context, "material", Materials.base_of(die.material)) else Materials.steel_points(die)
	if steel_bonus > 0: additions.append({"source": "material:steel:" + str(die.id), "amount": steel_bonus})
	return int(round(Rules.resolve_die(die, additions, []).points))

static func bbcode(die: Dictionary, global_points: Dictionary, boss_context: Dictionary) -> String:
	var last := color_text("dim", "Todavía en el vaso") if die.value <= 0 else color_text("gold", "Vale %d %s" % [worth(die, global_points, boss_context), "punto" if worth(die, global_points, boss_context) == 1 else "puntos"])
	return parts_line(die, boss_context) + "\n" + faces_line(die) + "\n" + last
