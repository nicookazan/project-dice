extends RefCounted
## Opciones en una hoja de libreta (boceto aprobado 01/12/2026), con la letra pixel de la libreta del juego. Cada opción
## es una casilla que se tacha con un clic (no hay interruptores deslizables); los dos volúmenes se leen en bloques con
## − y +, y la velocidad se cambia con ◀ ▶. Los controles reales (CheckButton, HSlider, OptionButton) siguen existiendo
## con sus nombres: las casillas son CheckButton con otro dibujo y el deslizador y la lista quedan ocultos detrás de los
## bloques y las flechas. «Probar sonidos» y «Ver diseños de dados» ya no están. Medidas en pantalla; la letra va a 2×.
const FONT = preload("res://assets/art/pixel-v3/ui/letra-libreta.fnt")
const BOLD = preload("res://assets/art/pixel-v3/ui/letra-libreta-negrita.fnt")
const INK := Color("2e2420")
const PAPER := Color("f4e7c6")
const RULE := Color(0.31, 0.39, 0.59, 0.35)
const MARKER := Color(1.0, 0.886, 0.31, 0.5)
## Un cuarto menos que el primer boceto (pedido del autor, 01/12/2026): la hoja se achicó a 0,75 y la letra va a 1,5×.
const U := 0.75
const ROW := 44.0 * U
const WIDTH := 740.0 * U
const LEFT := 92.0 * U
const INNER := 592.0 * U
const ROWS := 16
## La letra de un botón queda unos píxeles más abajo que la de una etiqueta: se sube para apoyarla en el renglón.
const LIFT := -6.0 * U

## La hoja y las filas. Devuelve el Control que `main.gd` guarda como `settings_panel`.
static func build(host) -> Control:
	var panel := Control.new()
	panel.custom_minimum_size = Vector2(WIDTH, ROWS * ROW + 24.0 * U)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sheet := Sheet.new()
	sheet.name = "OptionsPaper"
	sheet.size = panel.custom_minimum_size
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(sheet)
	var row := 0
	_text(panel, "Opciones", Vector2(WIDTH / 2.0, 8), true, true)
	row += 1
	_text(panel, "AUDIO", Vector2(LEFT, row * ROW), true)
	row += 1
	var mute := _check(host, panel, "Mute", "Silenciar todo", row, host.preferences.muted, func(value): host.set_preference("muted", value))
	mute.name = "Mute"
	row += 1
	var channels := ["game", "music"]
	var names := ["Juego", "Música"]
	for i in channels.size():
		_text(panel, names[i], Vector2(LEFT, row * ROW))
		var key: String = channels[i] + "_volume"
		var slider := HSlider.new()
		slider.name = channels[i] + "Volume"
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.value = host.preferences[key] * 100
		slider.modulate = Color(1, 1, 1, 0)
		slider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slider.focus_mode = Control.FOCUS_NONE
		slider.position = Vector2(LEFT + 250, row * ROW)
		slider.size = Vector2(140, 20)
		panel.add_child(slider)
		var segments := Segments.new()
		segments.name = channels[i] + "Segments"
		segments.position = Vector2(480.0 * U, row * ROW + 11.0 * U)
		segments.scale = Vector2(U, U)
		segments.value = int(roundf(slider.value / 10.0))
		segments.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(segments)
		var minus := _step(host, panel, channels[i] + "Less", "−", Vector2(432.0 * U, row * ROW))
		var plus := _step(host, panel, channels[i] + "More", "+", Vector2(644.0 * U, row * ROW))
		slider.value_changed.connect(func(value):
			segments.value = int(roundf(value / 10.0))
			segments.queue_redraw()
			host.set_preference(key, value / 100.0))
		minus.pressed.connect(func(): slider.value = maxf(0.0, slider.value - 10.0))
		plus.pressed.connect(func(): slider.value = minf(100.0, slider.value + 10.0))
		row += 1
	_text(panel, "PANTALLA", Vector2(LEFT, row * ROW), true)
	row += 1
	var toggles := [["fullscreen", "Pantalla completa"], ["reduced_motion", "Reducir movimiento"], ["reduced_flashes", "Reducir destellos"], ["high_contrast", "Mayor contraste en controles"]]
	for entry in toggles:
		_check(host, panel, entry[0], entry[1], row, host.preferences[entry[0]], func(value): host.set_preference(entry[0], value))
		row += 1
	_text(panel, "PARTIDA", Vector2(LEFT, row * ROW), true)
	row += 1
	_speed(host, panel, row)
	row += 1
	for entry in [["plays_list", "Mostrar jugadas posibles"], ["drag_groups", "Armar grupos arrastrando"]]:
		_check(host, panel, entry[0], entry[1], row, host.preferences[entry[0]], func(value): host.set_preference(entry[0], value))
		row += 1
	# El tutorial se juega desde acá (D20); solo la primera vez, al estrenar un progreso, se pregunta al elegir Campaña.
	var tutorial := _link(host, panel, "PlayTutorial", "→ Jugar el tutorial", row)
	tutorial.pressed.connect(func():
		host.detail.hide()
		host.request_navigation("tutorial"))
	row += 1
	_link(host, panel, "Profiles", "→ Progreso guardado", row).pressed.connect(host.show_profiles)
	row += 1
	var status := Label.new()
	status.name = "PreferenceStatus"
	status.text = host.preference_store.last_error
	status.position = Vector2(LEFT, row * ROW + 4)
	status.size = Vector2(INNER, 24)
	status.add_theme_color_override("font_color", Color("a0301c"))
	status.add_theme_font_size_override("font_size", 16)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(status)
	return panel

static func _text(parent: Control, value: String, at: Vector2, bold := false, centered := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", BOLD if bold else FONT)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", INK)
	label.scale = Vector2(2.0 * U, 2.0 * U)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.position = at
	if centered: label.position.x = at.x - label.get_minimum_size().x * U
	return label

static func _marker(state: String) -> StyleBox:
	var plain := StyleBoxEmpty.new()
	plain.content_margin_left = 19
	plain.content_margin_top = 0
	plain.content_margin_bottom = 0
	if state == "normal": return plain
	var marker := StyleBoxFlat.new()
	marker.bg_color = MARKER
	marker.content_margin_left = 19
	marker.content_margin_top = 0
	marker.content_margin_bottom = 0
	marker.expand_margin_top = -3
	marker.expand_margin_bottom = -2
	return marker

static func _check(host, parent: Control, node_name: String, text: String, row: int, value: bool, changed: Callable) -> CheckButton:
	var toggle := Casilla.new()
	toggle.name = node_name
	toggle.text = text
	toggle.add_theme_font_override("font", FONT)
	toggle.add_theme_font_size_override("font_size", 22)
	for color in ["font_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: toggle.add_theme_color_override(color, INK)
	toggle.add_theme_color_override("font_hover_color", Color("a0301c"))
	var blank := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	for icon in ["checked", "unchecked", "checked_disabled", "unchecked_disabled", "checked_mirrored", "unchecked_mirrored", "checked_disabled_mirrored", "unchecked_disabled_mirrored"]: toggle.add_theme_icon_override(icon, blank)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]: toggle.add_theme_stylebox_override(state, _marker("normal"))
	toggle.add_theme_stylebox_override("focus", _marker("focus"))
	toggle.scale = Vector2(2.0 * U, 2.0 * U)
	toggle.size = Vector2(INNER / (2.0 * U), 22)
	toggle.position = Vector2(LEFT, row * ROW + LIFT)
	toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	toggle.button_pressed = value
	toggle.toggled.connect(changed)
	parent.add_child(toggle)
	return toggle

static func _step(host, parent: Control, node_name: String, caption: String, at: Vector2) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = caption
	button.flat = true
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 22)
	for color in ["font_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: button.add_theme_color_override(color, INK)
	button.add_theme_color_override("font_hover_color", Color("a0301c"))
	for state in ["normal", "hover", "pressed", "disabled"]: button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus", _marker("focus"))
	button.scale = Vector2(2.0 * U, 2.0 * U)
	button.size = Vector2(20, 22)
	button.position = at + Vector2(0, LIFT)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(button)
	return button

static func _link(host, parent: Control, node_name: String, caption: String, row: int) -> Button:
	var button := _step(host, parent, node_name, caption, Vector2(LEFT, row * ROW))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size = Vector2(INNER / (2.0 * U), 22)
	return button

## Velocidad de animación: la lista real (OptionButton) queda oculta y el nombre se cambia con ◀ ▶.
static func _speed(host, parent: Control, row: int) -> void:
	_text(parent, "Velocidad", Vector2(LEFT, row * ROW))
	var control := OptionButton.new()
	control.name = "AnimationSpeed"
	for caption in ["Sin animación", "Normal", "Rápida"]: control.add_item(caption)
	control.select(host.preferences.speed)
	control.modulate = Color(1, 1, 1, 0)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.focus_mode = Control.FOCUS_NONE
	control.position = Vector2(LEFT + 200, row * ROW)
	control.size = Vector2(100, 24)
	parent.add_child(control)
	var shown := _text(parent, control.get_item_text(control.selected), Vector2(0, row * ROW))
	var back := _step(host, parent, "SpeedLess", "◀", Vector2(400.0 * U, row * ROW))
	var forward := _step(host, parent, "SpeedMore", "▶", Vector2(644.0 * U, row * ROW))
	var refresh := func():
		shown.text = control.get_item_text(control.selected)
		shown.position.x = back.position.x + 40.0 * U + (forward.position.x - back.position.x - 40.0 * U - shown.get_minimum_size().x * 2.0 * U) / 2.0
	refresh.call()
	var change := func(step: int):
		var index := posmod(control.selected + step, 3)
		control.select(index)
		host.set_preference("speed", index)
		refresh.call()
	back.pressed.connect(func(): change.call(-1))
	forward.pressed.connect(func(): change.call(1))
	control.item_selected.connect(func(index):
		host.set_preference("speed", index)
		refresh.call())

## Casilla a lápiz: un cuadrado de 12 px lógicos y, tachada, una X de un píxel de ancho.
class Casilla extends CheckButton:
	func _draw() -> void:
		var ink := Color("2e2420")
		var box := Rect2(0, 11, 12, 12)
		draw_rect(box, Color("f8efd6"))
		draw_rect(box, ink, false, 1.0)
		if button_pressed:
			for i in range(2, 10):
				draw_rect(Rect2(i, 11 + i, 1, 1), ink)
				draw_rect(Rect2(i + 1 if i < 9 else i, 11 + i, 1, 1), ink)
				draw_rect(Rect2(11 - i, 11 + i, 1, 1), ink)
				draw_rect(Rect2(10 - i if i > 1 else 11 - i, 11 + i, 1, 1), ink)

## Diez bloques de volumen, de 12 × 22 px con 4 de aire.
class Segments extends Control:
	var value := 0
	func _draw() -> void:
		var ink := Color("2e2420")
		for i in 10:
			var cell := Rect2(i * 16.0, 0, 12, 22)
			if i < value: draw_rect(cell, ink)
			else: draw_rect(cell.grow(-1), ink, false, 2.0)

## La hoja: papel crema con renglones, margen rojo y las argollas arriba (todo a la escala `U`).
class Sheet extends Control:
	func _draw() -> void:
		var unit := 0.75
		draw_rect(Rect2(Vector2.ZERO, size), Color("f4e7c6"))
		draw_rect(Rect2(Vector2.ZERO, size), Color("cdbb8d"), false, 2.0)
		var y := 42.0 * unit
		while y < size.y:
			draw_rect(Rect2(2, y, size.x - 4, 2), Color(0.31, 0.39, 0.59, 0.35))
			y += 44.0 * unit
		draw_rect(Rect2(70.0 * unit, 0, 2, size.y), Color(0.78, 0.24, 0.24, 0.5))
		for i in 14:
			var x := 20.0 * unit + i * (size.x - 56.0 * unit) / 13.0
			draw_rect(Rect2(x, -8, 6, 24), Color("3a5a9a"))
			draw_rect(Rect2(x, -8, 2, 24), Color("9ab6e8"))
