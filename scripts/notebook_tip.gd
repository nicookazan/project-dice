extends PanelContainer
## Recuadro con la cuenta de un número de la libreta: título del color de su origen, la regla y el cálculo. Sale a la
## derecha de la libreta, a la altura de lo señalado. Solo presentación.

const Notebook = preload("res://scripts/notebook.gd")
const Breakdown = preload("res://scripts/notebook_breakdown.gd")
const DieCard = preload("res://scripts/die_card.gd")
const Tip = preload("res://scripts/item_tooltip.gd")
const TEXT_WIDTH := 300.0
const LEFT := 352.0
## Colores sobre el terciopelo: los de la ficha del dado, más los orígenes que ella no usa.
const OWN_COLORS := {"tinta": "fff0c7", "total": "ffe488", "numero": "c8a8ff", "coin": "ffc83c", "sticker": "ff8ad0", "boss": "ff7a7a", "electricity": "ffe24f"}

var shown: Dictionary = {}
var box: VBoxContainer

func _ready() -> void:
	name = "NotebookTip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 90
	var skin := Tip.skin()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: skin.set_content_margin(side, 20)
	add_theme_stylebox_override("panel", skin)
	box = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	hide()

static func color_of(key: String) -> Color:
	return Color(OWN_COLORS.get(key, DieCard.COLORS.get(key, OWN_COLORS.tinta)))

func _line(value: String, ink: Color, bold: bool) -> void:
	var node := Label.new()
	node.text = value
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.custom_minimum_size.x = TEXT_WIDTH
	node.add_theme_font_override("font", Notebook.BOLD if bold else Notebook.FONT)
	node.add_theme_font_size_override("font_size", Notebook.FONT_SIZE)
	node.add_theme_color_override("font_color", ink)
	node.add_theme_color_override("font_shadow_color", Color("190a10"))
	node.add_theme_constant_override("shadow_offset_x", 2)
	node.add_theme_constant_override("shadow_offset_y", 2)
	node.add_theme_constant_override("line_spacing", -2)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(node)

## Texto completo del recuadro (también lo usan las pruebas).
func plain_text() -> String:
	if shown.is_empty(): return ""
	return "\n".join([shown.title] + shown.body + shown.calc)

func show_for(calc: Dictionary, anchor: Rect2) -> void:
	if calc != shown:
		shown = calc
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
		_line(calc.title, color_of(calc.color), true)
		for line in calc.body: _line(line, Color("e8d8c0"), false)
		if not calc.calc.is_empty():
			var rule := ColorRect.new()
			rule.color = Color("a86826")
			rule.custom_minimum_size.y = 2
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(rule)
			for line in calc.calc: _line(line, color_of("total"), true)
	show()
	# El alto de los renglones partidos se conoce recién después de acomodarlos: se ajusta en cada cuadro.
	reset_size()
	position = Vector2(LEFT, clampf(anchor.get_center().y - size.y / 2.0, 10.0, maxf(10.0, 888.0 - size.y))).round()
