extends Control
## Ficha de «Inspeccionar» (29/11/2026, pedido del autor): la misma ventana que al elegir dado en la tienda. Arriba los
## cinco dados (se tocan para pasar de uno a otro), abajo las seis caras del elegido y, solo si tiene algo, lo que hacen
## su material, su gema y su elemento. Dibuja con las piezas del host. Solo presentación: no cambia la partida.

const Materials = preload("res://scripts/materials.gd")
const Gems = preload("res://scripts/gems.gd")
const Elements = preload("res://scripts/elements.gd")
const BossRules = preload("res://scripts/boss_rules.gd")
const DieCard = preload("res://scripts/die_card.gd")
const Synergies = preload("res://scripts/synergies.gd")
const Die = preload("res://scripts/die.gd")
const Tip = preload("res://scripts/item_tooltip.gd")

const WIDTH := 860.0
const TEXT_X := 64.0
const TEXT_WIDTH := WIDTH - TEXT_X * 2.0
const FONT_SIZE := 17
const NOTES_TOP := 372.0

var host
var die_id := 0

func _ready() -> void:
	name = "DiePanel"
	size = Vector2(1440, 900)
	z_index = 300  # por encima de los carteles del tutorial (200)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	show_die(die_id)

func show_die(id: int) -> void:
	die_id = id
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var game = host.game
	var die: Dictionary = game.dice[id]
	var context: Dictionary = game.boss_context()
	host.panel(self, Rect2(0, 0, 1440, 900), Color(0.04, 0.06, 0.07, 0.84))
	var lines := notes(die, context, game.global_points)
	var plain: Array = lines.map(func(line): return line.plain)
	var text_height := 0.0
	if not plain.is_empty():
		text_height = Tip.pixel_font().get_multiline_string_size("\n".join(plain), HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, FONT_SIZE).y + 10.0 * plain.size()
	var height := NOTES_TOP + (text_height + 14.0 if text_height > 0.0 else 0.0) + 72.0
	var modal: Panel = host.panel(self, Rect2(290, roundf((900.0 - height) / 2.0), WIDTH, height), Color.TRANSPARENT)
	modal.name = "DieSheet"
	modal.add_theme_stylebox_override("panel", Tip.skin())
	host.shop_caption(modal, "DADO %d" % (id + 1), Rect2(32, 20, WIDTH - 64, 38), 28, host.gold).name = "Title"
	# Arriba y siempre a mano: abre Colecciones en la sinergia de este dado (si tiene).
	host.synergy_button(modal, Rect2(24, 22, 190, 34), Synergies.pair_of(die))
	for index in range(5):
		var other := index
		var state: Dictionary = game.dice[index].duplicate(true)
		if state.value == 0: state.value = state.faces[0]
		host.purchase_die_choice(modal, "InspectDie_%d" % index, state, Rect2(72 + index * 146, 72, 132, 116), "DADO %d" % (index + 1), index == id, func(): show_die(other))
	var summary := rich(modal, "[center]%s[/center]" % heading(die, context, game.global_points), Rect2(32, 202, WIDTH - 64, 28), 18)
	summary.name = "Parts"
	_faces(modal, die, context, game.global_points)
	var y := NOTES_TOP
	if not lines.is_empty():
		var body := rich(modal, "[center]%s[/center]" % "\n".join(lines.map(func(line): return line.rich)), Rect2(TEXT_X, y, TEXT_WIDTH, text_height), FONT_SIZE)
		body.name = "Notes"
		body.add_theme_constant_override("line_separation", 6)
	var close: Button = host.button(modal, "Cerrar", Rect2(TEXT_X, height - 62, TEXT_WIDTH, 40), close_panel)
	close.name = "Close"
	close.grab_focus()

## Las seis caras: la que está a la vista va resaltada y, bajo cada número mejorado, lo que suma su mejora.
func _faces(modal: Control, die: Dictionary, context: Dictionary, global_points: Dictionary) -> void:
	for index in range(6):
		var current: bool = die.value > 0 and index == die.face_index
		var cell: Panel = host.panel(modal, Rect2(100 + index * 112, 244, 100, 100), Color("153c50") if current else Color("091923"), Color("68d8ef") if current else Color("785335"))
		cell.name = "Face_%d" % index
		var state: Dictionary = die.duplicate(true)
		state.value = die.faces[index]
		var icon := Die.new()
		icon.configure_appearance(state, context)
		icon.position = Vector2(19, 6)
		icon.locked = true
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for mode in ["normal", "hover", "pressed", "disabled"]: icon.add_theme_stylebox_override(mode, StyleBoxEmpty.new())
		cell.add_child(icon)
		icon.tooltip_text = ""
		var bonus: int = global_points.get(str(die.faces[index]), 0)
		var caption := "CARA %d" % (index + 1)
		if bonus > 0: caption = "+%d pts" % bonus
		host.shop_caption(cell, caption, Rect2(0, 74, 100, 20), 13, host.gold if bonus > 0 else host.cream).name = "Caption"

## «Cobre · Rubí · Fuego  —  Vale 6 puntos», con cada pieza en su color (tachada si está rota o suspendida).
static func heading(die: Dictionary, context: Dictionary, global_points: Dictionary) -> String:
	var text := DieCard.parts_line(die, context)
	if die.value > 0:
		var worth := DieCard.worth(die, global_points, context)
		text += "     " + DieCard.color_text("gold", "Vale %d %s" % [worth, "punto" if worth == 1 else "puntos"])
	return text

## Lo que vale la pena leer de este dado, una línea por cosa. Un dado común sin nada acumulado no agrega ninguna.
static func notes(die: Dictionary, context: Dictionary, global_points: Dictionary) -> Array:
	var result: Array = []
	for family in ["material", "shell", "element"]:
		var id: String = die.get(family, "")
		var definition: Dictionary = {}
		if family == "material" and Materials.is_metal(id): definition = {"name": Materials.display_name(id)}
		elif family == "material" and DieCard.NAMES.has(id): definition = {"name": DieCard.NAMES[id]}
		elif family == "shell": definition = Gems.definition(id)
		elif family == "element": definition = Elements.definition(id)
		if definition.is_empty(): continue
		var key := Materials.base_of(id) if family == "material" else id
		var title: String = definition.name
		if BossRules.suspended(context, family, key):
			result.append(line(id, title, "suspendido por el jefe: sin poder en este encuentro."))
		elif family == "shell" and die.get("shell_broken", false):
			result.append(line(id, title, "gema resquebrajada, sin poder hasta repararla ($%d)." % definition.repair_cost))
		elif family == "shell":
			result.append(line(id, title, "%s Se rompe el %d%% de las veces que puntúa en combinación; reparar cuesta $%d." % [DieCard.HINTS.get(key, ""), int(definition.break_risk * 100), definition.repair_cost]))
		else:
			result.append(line(id, title, DieCard.HINTS.get(key, "")))
	# Material + elemento forman una sinergia: se dice cuál es y qué hace (las «entre dados» piden una pareja igual).
	var combo := Synergies.pair_of(die)
	if combo != "" and not BossRules.suspended(context, "material", Materials.base_of(die.material)) and not BossRules.suspended(context, "element", die.element):
		var needs := " Se arma con dos dados iguales en la combinación." if Synergies.kind_of(combo) == "pair" else ""
		result.append(line("gold", "Sinergia · " + Synergies.name_of(combo), Synergies.text_of(combo) + needs))
	var encounter := gathered([["Hierro", Materials.steel_points(die), "puntos"], ["Cobre", Materials.copper_multiplier(die), "mult"]])
	if encounter != "": result.append(plain_line("Acumulado en el encuentro: " + encounter))
	var hand := gathered([["Tierra", Elements.earth_points(die), "puntos"], ["Viento", Elements.wind_multiplier(die), "mult"], ["Madera", Materials.wood_points(die), "puntos"]])
	if hand != "": result.append(plain_line("Acumulado en la mano: " + hand))
	if die.face_index >= 0 and die.value != die.faces[die.face_index]:
		result.append(plain_line("El resultado de la mesa es anterior al cambio de cara; la cara nueva sale desde la próxima tirada."))
	return result

static func gathered(entries: Array) -> String:
	var parts: Array[String] = []
	for entry in entries:
		var amount := float(entry[1])
		if amount == 0.0: continue
		var shown := str(int(amount)) if amount == floorf(amount) else String.num(amount, 2)
		parts.append("%s +%s %s" % [entry[0], shown, entry[2]])
	return " · ".join(parts)

static func line(color: String, title: String, text: String) -> Dictionary:
	var shown := DieCard.color_text(color, title) if DieCard.COLORS.has(color) else title
	return {"rich": "%s: %s" % [shown, text], "plain": "%s: %s" % [title, text]}

static func plain_line(text: String) -> Dictionary:
	return {"rich": text, "plain": text}

## Todo el texto de la ficha sin etiquetas (lo leen las pruebas).
func text() -> String:
	var found: Array[String] = []
	_collect(self, found)
	return "\n".join(found)

func _collect(node: Node, found: Array[String]) -> void:
	if node is Label: found.append(node.text)
	elif node is RichTextLabel: found.append(node.get_parsed_text())
	for child in node.get_children(): _collect(child, found)

func rich(parent: Control, bbcode: String, rect: Rect2, font_size: int) -> RichTextLabel:
	var node := RichTextLabel.new()
	node.bbcode_enabled = true
	node.scroll_active = false
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	node.add_theme_font_override("normal_font", Tip.pixel_font())
	node.add_theme_font_size_override("normal_font_size", font_size)
	node.add_theme_color_override("default_color", Color(DieCard.COLORS.text))
	node.text = bbcode
	parent.add_child(node)
	return node

func close_panel() -> void:
	hide()
	queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_ESCAPE: close_panel()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_5: show_die(int(event.keycode - KEY_1))
	else: return
	get_viewport().set_input_as_handled()
