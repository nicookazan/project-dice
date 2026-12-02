extends Control
## Carteles del tutorial: una capa encima de la pantalla con un texto junto a cada zona y un solo «Continuar» que los cierra.
## Mientras está abierta bloquea el mouse; cerrada, solo deja el botón «?» para volver a verlos. Sin «Saltear tutorial».
signal dismissed
signal reopened
const Tutorial = preload("res://scripts/tutorial_script.gd")
const UiSkin = preload("res://scripts/ui_skin.gd")
const BUBBLE_WIDTH := 300.0
const SCREEN := Vector2(1440, 900)
var notes: Array = []
var open := true
var continue_button: Button
var help_button: Button

## Posición del cartel junto a la zona (lado "right", "left", "above" o "below"), sin salirse de la pantalla.
static func bubble_rect(zone: Rect2, side: String, size: Vector2) -> Rect2:
	var at := Vector2.ZERO
	match side:
		"left": at = Vector2(zone.position.x - size.x - 14, zone.position.y)
		"above": at = Vector2(zone.position.x + (zone.size.x - size.x) / 2.0, zone.position.y - size.y - 14)
		"below": at = Vector2(zone.position.x + (zone.size.x - size.x) / 2.0, zone.end.y + 14)
		_: at = Vector2(zone.end.x + 14, zone.position.y)
	at.x = clampf(at.x, 8.0, SCREEN.x - size.x - 8.0)
	at.y = clampf(at.y, 8.0, SCREEN.y - size.y - 8.0)
	return Rect2(at, size)

var gold_color := Color.GOLD

## `blocking`: con «Continuar» y tapando el mouse (pantallas informativas); si no, solo señala y deja tocar lo que pide el cartel.
func setup(step_notes: Array, show_notes: bool, gold: Color, cream: Color, blocking := true, click_rects: Array = []) -> void:
	gold_color = gold
	notes = step_notes
	open = show_notes and not notes.is_empty()
	name = "TutorialOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 200
	mouse_filter = Control.MOUSE_FILTER_STOP if open and blocking else Control.MOUSE_FILTER_IGNORE
	if open:
		# Velo sobre toda la pantalla: en los pasos de acción es más suave y no tapa el mouse.
		var dim := ColorRect.new()
		dim.color = Color(0.02, 0.03, 0.06, 0.55 if blocking else 0.4)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dim)
		# Paso de acción: solo se puede tocar lo señalado; lo demás queda tapado para no romper la guía.
		if not blocking and not click_rects.is_empty(): add_shield(click_rects)
		var placed: Array = []
		for entry in notes:
			var zone: Rect2 = Tutorial.ZONES.get(entry.zone, Rect2(560, 300, 320, 200))
			var frame := Panel.new()
			frame.name = "Zone_" + entry.zone
			frame.position = zone.position
			frame.size = zone.size
			var edge := StyleBoxFlat.new()
			edge.bg_color = Color(1, 0.9, 0.5, 0.06)
			edge.border_color = gold
			edge.set_border_width_all(3)
			edge.set_corner_radius_all(6)
			frame.add_theme_stylebox_override("panel", edge)
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(frame)
			var bubble := Panel.new()
			bubble.name = "Note"
			var text := Label.new()
			text.text = entry.text
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text.size = Vector2(BUBBLE_WIDTH - 28, 0)
			text.position = Vector2(14, 12)
			text.add_theme_font_size_override("font_size", 17)
			text.add_theme_color_override("font_color", cream)
			text.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bubble.add_child(text)
			var height := 34.0 + 22.0 * ceilf(entry.text.length() / 28.0)
			var rect := bubble_rect(zone, entry.side, Vector2(BUBBLE_WIDTH, height))
			rect = clear_of(rect, placed)
			placed.append(rect)
			bubble.position = rect.position
			bubble.size = rect.size
			var skin := StyleBoxFlat.new()
			skin.bg_color = Color("0d1728")
			skin.border_color = gold
			skin.set_border_width_all(3)
			skin.set_corner_radius_all(8)
			bubble.add_theme_stylebox_override("panel", skin)
			bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(bubble)
		if blocking:
			continue_button = Button.new()
			continue_button.name = "TutorialContinue"
			continue_button.text = "Continuar"
			continue_button.size = Vector2(200, 48)
			continue_button.position = Vector2(SCREEN.x - 224, SCREEN.y - 76)
			for state in ["normal", "hover", "pressed"]: continue_button.add_theme_stylebox_override(state, UiSkin.button(state, true))
			continue_button.pressed.connect(func(): dismissed.emit())
			add_child(continue_button)
	elif not notes.is_empty():
		help_button = Button.new()
		help_button.name = "TutorialHelp"
		help_button.text = "?"
		help_button.size = Vector2(40, 40)
		help_button.position = Vector2(SCREEN.x - 54, 78)
		help_button.add_theme_font_size_override("font_size", 22)
		for state in ["normal", "hover", "pressed"]: help_button.add_theme_stylebox_override(state, UiSkin.button(state, true))
		help_button.pressed.connect(func(): reopened.emit())
		add_child(help_button)

## Tapa con controles invisibles toda la pantalla menos `allowed` (el mouse no pasa por ellos). Se parte la pantalla en una
## grilla con los bordes de cada zona y se tapan las celdas que ninguna zona contiene.
func add_shield(allowed: Array) -> void:
	var xs: Array = [0.0, SCREEN.x]
	var ys: Array = [0.0, SCREEN.y]
	for rect in allowed:
		xs.append_array([clampf(rect.position.x, 0.0, SCREEN.x), clampf(rect.end.x, 0.0, SCREEN.x)])
		ys.append_array([clampf(rect.position.y, 0.0, SCREEN.y), clampf(rect.end.y, 0.0, SCREEN.y)])
	xs.sort()
	ys.sort()
	for i in range(xs.size() - 1):
		for j in range(ys.size() - 1):
			var cell := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			if cell.size.x <= 0.0 or cell.size.y <= 0.0: continue
			if allowed.any(func(rect: Rect2): return rect.has_point(cell.get_center())): continue
			var blocker := Control.new()
			blocker.name = "Shield"
			blocker.position = cell.position
			blocker.size = cell.size
			blocker.mouse_filter = Control.MOUSE_FILTER_STOP
			add_child(blocker)

## Contorno dorado que late sobre algo que hay que tocar (un dado). No tapa el mouse.
func add_glow(rect: Rect2) -> void:
	var glow := Panel.new()
	glow.name = "Glow"
	glow.position = rect.position
	glow.size = rect.size
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(1, 0.9, 0.5, 0.22)
	edge.border_color = gold_color
	edge.set_border_width_all(4)
	edge.set_corner_radius_all(10)
	glow.add_theme_stylebox_override("panel", edge)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var tween := glow.create_tween().set_loops()
	tween.tween_property(glow, "modulate:a", 0.45, 0.5)
	tween.tween_property(glow, "modulate:a", 1.0, 0.5)

## Contorno que sigue a un control vivo (un dado que se mece, una fila de la lista) y se oculta mientras `visible_if` dé falso
## (por ejemplo, mientras los dados todavía están en el aire). `fixed_size` centra un cuadrado fijo (los dados giran).
var followers: Array = []

func add_follow_glow(target: Control, visible_if: Callable, fixed_size := 0.0) -> void:
	add_glow(Rect2())
	followers.append({"glow": get_child(get_child_count() - 1), "target": target, "visible_if": visible_if, "fixed": fixed_size})

func _process(_delta: float) -> void:
	for entry in followers:
		var glow: Control = entry.glow
		var target: Control = entry.target
		if not is_instance_valid(glow): continue
		if not is_instance_valid(target) or not target.is_inside_tree() or not entry.visible_if.call():
			glow.visible = false
			continue
		glow.visible = true
		if entry.fixed > 0.0:
			var center: Vector2 = target.get_global_transform() * (target.size / 2.0)
			glow.position = center - Vector2(entry.fixed, entry.fixed) / 2.0
			glow.size = Vector2(entry.fixed, entry.fixed)
		else:
			var rect := target.get_global_rect().grow(3)
			glow.position = rect.position
			glow.size = rect.size

## Si un cartel pisa a otro ya puesto, se corre al costado (lejos del otro) lo justo para no tocarlo, sin salirse.
static func clear_of(rect: Rect2, placed: Array) -> Rect2:
	for other in placed:
		if not rect.grow(4.0).intersects(other): continue
		if rect.get_center().x >= other.get_center().x: rect.position.x = other.end.x + 8.0
		else: rect.position.x = other.position.x - rect.size.x - 8.0
		rect.position.x = clampf(rect.position.x, 8.0, SCREEN.x - rect.size.x - 8.0)
	return rect
