extends CanvasLayer
## Confirmaciones de la partida (salir, abandonar, empezar otra, cargar o borrar un progreso): la misma ventana bordó de
## los premios, con la mesa oscurecida detrás, el título adentro y dos botones grandes. Va en su propia capa para quedar
## siempre encima, aunque la mesa se redibuje. Usa los nombres del diálogo de Godot al que reemplaza.
signal confirmed
signal canceled

const ItemTooltip = preload("res://scripts/item_tooltip.gd")
const UiSkin = preload("res://scripts/ui_skin.gd")
const SCREEN := Vector2(1440, 900)
const WIDTH := 580.0
const MARGIN := 32.0
const GAP := 24.0
const BUTTON_HEIGHT := 54.0
const GOLD := Color("f0c850")
const CREAM := Color("fff0c7")

var title := "":
	set(value):
		title = value
		if _title != null: _title.text = value
var dialog_text := "":
	set(value):
		dialog_text = value
		if _body != null: _body.text = value
var ok_button_text := "Aceptar":
	set(value):
		ok_button_text = value
		if _ok != null: _ok.text = value
var cancel_button_text := "Cancelar":
	set(value):
		cancel_button_text = value
		if _cancel != null: _cancel.text = value

var _frame: Panel
var _title: Label
var _body: Label
var _ok: Button
var _cancel: Button

## `skin`: tema con la letra pixel de la partida.
func setup(skin: Theme) -> void:
	layer = 20
	visible = false
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.size = SCREEN
	shade.color = Color(0.04, 0.06, 0.07, 0.84)
	shade.theme = skin
	# Tapa todos los clics: no se puede tocar nada de atrás mientras está abierta.
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_frame = Panel.new()
	_frame.name = "ConfirmFrame"
	_frame.add_theme_stylebox_override("panel", ItemTooltip.skin())
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shade.add_child(_frame)
	_title = _text(title, 30, GOLD)
	_title.name = "ConfirmTitle"
	_body = _text(dialog_text, 18, CREAM)
	_body.name = "ConfirmText"
	_ok = _button(ok_button_text, true)
	_ok.name = "ConfirmOk"
	_cancel = _button(cancel_button_text, false)
	_cancel.name = "ConfirmCancel"
	# El foco no sale de los dos botones.
	for pair in [[_ok, _cancel], [_cancel, _ok]]:
		var other: NodePath = pair[0].get_path_to(pair[1])
		for property in ["focus_neighbor_left", "focus_neighbor_right", "focus_next", "focus_previous"]: pair[0].set(property, other)
		for property in ["focus_neighbor_top", "focus_neighbor_bottom"]: pair[0].set(property, NodePath("."))
	_ok.pressed.connect(func():
		visible = false
		confirmed.emit())
	_cancel.pressed.connect(func():
		visible = false
		canceled.emit())

func _text(value: String, font_size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = value
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color("190a10"))
	node.add_theme_constant_override("shadow_offset_x", 2)
	node.add_theme_constant_override("shadow_offset_y", 2)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(node)
	return node

func _button(value: String, accent: bool) -> Button:
	var node := Button.new()
	node.text = value
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.add_theme_font_size_override("font_size", 20)
	if accent:
		for state in ["normal", "hover"]: node.add_theme_stylebox_override(state, UiSkin.button(state, true))
	_frame.add_child(node)
	return node

## Abre la ventana: la altura se ajusta al texto (sin texto, solo título y botones).
func open() -> void:
	visible = true
	var inner := WIDTH - MARGIN * 2
	var y := 30.0
	_title.position = Vector2(MARGIN, y)
	_title.size = Vector2(inner, 40)
	y += 56
	_body.visible = dialog_text != ""
	if _body.visible:
		_body.position = Vector2(MARGIN, y)
		_body.size = Vector2(inner, 0)
		var lines := 0
		for paragraph in dialog_text.split("\n"):
			var wide: float = _body.get_theme_font("font").get_string_size(paragraph, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			lines += maxi(1, ceili(wide / inner))
		var height := lines * 28.0
		_body.size = Vector2(inner, height)
		y += height + 8
	y += 14
	var width := (inner - GAP) / 2.0
	_ok.position = Vector2(MARGIN, y)
	_cancel.position = Vector2(MARGIN + width + GAP, y)
	for node in [_ok, _cancel]: node.size = Vector2(width, BUTTON_HEIGHT)
	_frame.size = Vector2(WIDTH, y + BUTTON_HEIGHT + 30)
	_frame.position = ((SCREEN - _frame.size) / 2.0).floor()
	_ok.grab_focus()

func get_ok_button() -> Button:
	return _ok

func get_cancel_button() -> Button:
	return _cancel

## Escape cancela, como en el diálogo anterior.
func _input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"): return
	get_viewport().set_input_as_handled()
	_cancel.pressed.emit()
