extends Control
## Dados con poderes al azar sobre el paño del menú inicial (boceto aprobado 01/12/2026). Cada vez que se abre el menú
## salen cinco, con material, elemento y número al azar, dibujados como en la mesa (el mismo `Die`, a su tamaño y con el
## elemento animado según las preferencias). Se agarran con el mouse (crecen un poco mientras se llevan), se sueltan
## donde se quiera dentro del paño y con doble clic se tiran de nuevo. Al pasar el mouse sale, encima del dado, la ficha
## de la sinergia que arma. Solo presentación: no toca la partida ni usa el azar de la partida.
const Die = preload("res://scripts/die.gd")
const Synergies = preload("res://scripts/synergies.gd")
const Tip = preload("res://scripts/item_tooltip.gd")
const DragSway = preload("res://scripts/drag_sway.gd")

const COUNT := 5
## Esquina superior izquierda permitida para cada dado: el paño visible, sin pisar la libreta ni el termo.
const BOUNDS := Rect2(365, 335, 637, 230)
const START := [Vector2(420, 440), Vector2(560, 520), Vector2(730, 420), Vector2(860, 520), Vector2(970, 430)]
const LIFTED_SCALE := 1.12
const GOLD := Color("f0c850")
const CREAM := Color("fff0c7")
const DIM := Color("b9c4e8")

## La mesa (`main.gd`): da las preferencias para animar el elemento como en la partida. Sin ella, el dado queda quieto.
var host
var rng := RandomNumberGenerator.new()
var holders: Array = []
var card: PanelContainer
var card_name: Label
var card_kind: Label
var card_text: Label
var card_for: Control

func _init() -> void:
	name = "MenuDice"
	size = Vector2(1440, 900)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	rng.randomize()
	var kept: Array = host.menu_dice if host != null else []
	for index in COUNT:
		var holder := Holder.new()
		holder.name = "MenuDie_%d" % index
		holder.position = START[index]
		holder.bounds = BOUNDS
		holder.slot = index
		add_child(holder)
		holders.append(holder)
		if kept.size() == COUNT:
			holder.position = kept[index].position
			holder.set_appearance(kept[index].value, kept[index].material, kept[index].element)
		else: roll(holder)
	save()
	_build_card()

## Deja los dados en la mesa (`host.menu_dice`) para que el menú los vuelva a armar iguales.
func save() -> void:
	if host == null: return
	host.menu_dice = holders.map(func(holder): return {"position": holder.position, "value": holder.value, "material": holder.body, "element": holder.element})

## Los dados se balancean al llevarlos, como en la mesa, salvo con movimiento reducido o sin animación.
func sway_on() -> bool:
	return host == null or (not host.preferences.reduced_motion and host.preferences.speed != 0)

## Un dado nuevo: material, elemento y número al azar. La ficha dice qué sinergia arma.
func roll(holder: Control) -> void:
	var material: String = Synergies.MATERIALS[rng.randi_range(0, Synergies.MATERIALS.size() - 1)]
	var element: String = Synergies.ELEMENTS[rng.randi_range(0, Synergies.ELEMENTS.size() - 1)]
	holder.set_appearance(rng.randi_range(1, 6), material, element)

## Ficha de la sinergia, con el mismo marco que los recuadros del juego.
func _build_card() -> void:
	card = PanelContainer.new()
	card.name = "SynergyCard"
	card.add_theme_stylebox_override("panel", Tip.skin())
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.visible = false
	card.z_index = 10
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(300, 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	card_name = _line(box, 20, GOLD)
	card_kind = _line(box, 14, DIM)
	card_text = _line(box, 15, CREAM)
	card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_text.custom_minimum_size = Vector2(300, 0)
	add_child(card)
	card.resized.connect(_place)

func _line(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", Tip.pixel_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func show_card(holder: Control) -> void:
	card_for = holder
	card_name.text = holder.tip_title
	card_kind.text = holder.tip_kind
	card_text.text = holder.tip_text
	card.visible = true
	card.reset_size()
	_place.call_deferred()

func hide_card(holder: Control = null) -> void:
	if holder == null or holder == card_for:
		card.visible = false
		card_for = null

## Encima del dado, centrada y sin salirse de la pantalla.
func _place() -> void:
	if not is_instance_valid(card_for) or not card.visible: return
	var at: Vector2 = card_for.position
	card.position = Vector2(clampf(at.x + 31.0 - card.size.x / 2.0, 8.0, 1432.0 - card.size.x), maxf(8.0, at.y - card.size.y - 8.0))

class Holder extends Control:
	var bounds := Rect2()
	var slot := 0
	var die: Button
	var value := 0
	var body := ""
	var element := ""
	var spring := DragSway.new()
	var last_mouse := Vector2.ZERO
	var lifted := false
	var grab := Vector2.ZERO
	## Ficha de la sinergia que arma el dado (la muestra `MenuDice`).
	var tip_title := ""
	var tip_kind := ""
	var tip_text := ""

	func _init() -> void:
		size = Vector2(62, 62)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _exit_tree() -> void:
		spring.free()

	func _ready() -> void:
		mouse_entered.connect(func(): if not lifted: get_parent().show_card(self))
		mouse_exited.connect(func(): get_parent().hide_card(self))

	func set_appearance(new_value: int, new_material: String, new_element: String) -> void:
		if is_instance_valid(die): die.queue_free()
		value = new_value
		body = new_material
		element = new_element
		die = Die.new()
		die.value = value
		die.body_material = body
		die.element = element
		die.pivot_offset = Vector2(31, 31)
		die.disabled = true
		die.sway_enabled = false
		die.mouse_filter = Control.MOUSE_FILTER_IGNORE
		die.size = Vector2(62, 62)
		die.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
		var table = get_parent().host
		if table != null: table.animate_element(die, slot + value)
		add_child(die)
		_pose()
		var id: String = Synergies.id_for(body, element)
		tip_title = Synergies.name_of(id)
		tip_kind = "%s + %s · %s" % [Synergies.MATERIAL_NAMES[body], Synergies.ELEMENT_NAMES[element], "en un mismo dado" if Synergies.kind_of(id) == "same" else "entre dos dados iguales"]
		tip_text = Synergies.text_of(id)
		set_process(false)

	## Apoyado: tamaño de la mesa. Levantado: un poco más grande y más arriba.
	func _pose() -> void:
		var factor := LIFTED_SCALE if lifted else 1.0
		die.scale = Vector2(factor, factor)
		die.position = Vector2(0, -8) if lifted else Vector2.ZERO

	## El resorte de la mesa (`drag_sway.gd`): el dado se inclina y se corre un poco con el movimiento del mouse y se
	## aquieta al soltarlo.
	func _process(delta: float) -> void:
		var mouse := get_global_mouse_position()
		spring.enabled = get_parent().sway_on()
		spring.step(delta, mouse - last_mouse if lifted else Vector2.ZERO)
		last_mouse = mouse
		if is_instance_valid(die):
			die.rotation = spring.angle
			die.position = (Vector2(0, -8) if lifted else Vector2.ZERO) + spring.offset
		if not lifted and absf(spring.angle) < 0.002 and absf(spring.velocity) < 0.002 and spring.offset.length() < 0.05: set_process(false)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and event.double_click:
				get_parent().roll(self)
				get_parent().save()
				get_parent().show_card(self)
				accept_event()
			elif event.pressed:
				lifted = true
				last_mouse = get_global_mouse_position()
				set_process(true)
				grab = event.position
				move_to_front()
				_pose()
				get_parent().hide_card(self)
				accept_event()
			elif lifted:
				lifted = false
				_pose()
				get_parent().save()
				get_parent().show_card(self)
				accept_event()
		elif event is InputEventMouseMotion and lifted:
			var target: Vector2 = position + event.position - grab
			position = Vector2(clampf(target.x, bounds.position.x, bounds.end.x), clampf(target.y, bounds.position.y, bounds.end.y))
			accept_event()
