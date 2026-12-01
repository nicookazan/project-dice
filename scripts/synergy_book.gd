extends "res://scripts/coin_shelf.gd"
## Colecciones · Sinergias (tema 7, 01/12/2026): la tabla 4 × 5 de material × elemento, visible desde el principio. Cada
## celda muestra el dado con ese material y ese elemento y el nombre de la sinergia; las que la partida guardada en uso
## ya activó se ven enteras y las demás, apagadas. Al pasar el mouse se lee si es de mismo dado o entre dados y qué hace.
## Mismo mueble que las medallas y los logros. Solo presentación: no toca la partida ni la partida guardada.
const Synergies = preload("res://scripts/synergies.gd")
const Die = preload("res://scripts/die.gd")
const LABEL_COLUMN := 118.0
const HEADER := 30.0
const COLORS := {"fire": Color("ff8e30"), "water": Color("52bcf2"), "electricity": Color("ffe24f"), "earth": Color("f0c07a"), "wind": Color("b8f5d8")}
const UNSEEN_TINT := Color(0.55, 0.52, 0.5, 1.0)

func _init() -> void:
	title_text = "SINERGIAS"
	node_name = "SynergyBook"

func collect_ids() -> Array:
	return Synergies.ids()

func page_count() -> int:
	return 1

func show_page(_index: int) -> void:
	page = 0
	for child in shelf_layer.get_children(): child.free()
	var columns := Synergies.ELEMENTS.size()
	var cell_w := (SHELF_AREA.size.x - LABEL_COLUMN) / columns
	var cell_h := (SHELF_AREA.size.y - HEADER) / Synergies.MATERIALS.size()
	for c in columns:
		var element: String = Synergies.ELEMENTS[c]
		var head := _text(Synergies.ELEMENT_NAMES[element].to_upper(), Rect2(LABEL_COLUMN + c * cell_w, 0, cell_w, HEADER), 15, COLORS[element])
		head.name = "Head_" + element
	for r in Synergies.MATERIALS.size():
		var material: String = Synergies.MATERIALS[r]
		_text(Synergies.MATERIAL_NAMES[material].to_upper(), Rect2(0, HEADER + r * cell_h, LABEL_COLUMN - 8, cell_h), 15, CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
		for c in columns:
			var element: String = Synergies.ELEMENTS[c]
			_cell(Synergies.id_for(material, element), Rect2(LABEL_COLUMN + c * cell_w + 4, HEADER + r * cell_h + 4, cell_w - 8, cell_h - 8))
	var seen := ids.filter(func(id): return id in synergies_seen).size()
	page_label.text = "%d / %d sinergias activadas · 12 de mismo dado y 8 entre dados iguales" % [seen, ids.size()]
	left_arrow.hide()
	right_arrow.hide()
	select(selected if selected in ids else ids[0])

func _text(text: String, rect: Rect2, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Tip.pixel_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf_layer.add_child(label)
	return label

func _cell(id: String, rect: Rect2) -> void:
	var button := Button.new()
	button.name = "Synergy_" + id
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.1, 0.05, 0.03, 0.55)
	box.border_color = COLORS[Synergies.element_of(id)] if id in synergies_seen else Color(0.35, 0.28, 0.2)
	box.set_border_width_all(2)
	for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, box)
	button.pressed.connect(func(): select(id))
	button.mouse_entered.connect(func(): select(id))
	shelf_layer.add_child(button)
	var die := Die.new()
	die.value = 5
	die.body_material = Synergies.material_of(id)
	die.element = Synergies.element_of(id)
	die.disabled = true
	die.sway_enabled = false
	die.mouse_filter = Control.MOUSE_FILTER_IGNORE
	die.size = Vector2(62, 62)
	die.scale = Vector2(0.75, 0.75)
	die.position = Vector2((rect.size.x - 62 * 0.75) / 2.0, 4)
	die.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	if id not in synergies_seen: die.modulate = UNSEEN_TINT
	button.add_child(die)
	var title := Label.new()
	title.text = Synergies.name_of(id)
	title.position = Vector2(0, rect.size.y - 30)
	title.size = Vector2(rect.size.x, 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Tip.pixel_font())
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", CREAM if id in synergies_seen else DIM)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(title)

func select(id: String) -> void:
	selected = id
	name_label.text = Synergies.name_of(id)
	var kind := "Mismo dado" if Synergies.kind_of(id) == "same" else "Entre dos dados iguales del grupo"
	var parts := "%s + %s" % [Synergies.MATERIAL_NAMES[Synergies.material_of(id)], Synergies.ELEMENT_NAMES[Synergies.element_of(id)]]
	meta_label.text = "%s · %s · %s" % [kind, parts, "Activada" if id in synergies_seen else "Todavía no la activaste"]
	description_label.text = Synergies.text_of(id)
	for child in shelf_layer.get_children():
		if child is Button: child.modulate = Color.WHITE if child.name == "Synergy_" + id else Color(0.86, 0.84, 0.82)
