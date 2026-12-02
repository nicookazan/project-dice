extends "res://scripts/coin_shelf.gd"
## Colecciones · Logros (tema 4, 30/11/2026): la vitrina. El mismo mueble que las medallas (pared de tablones y tres
## estantes), con los logros de a 21 por página, ordenados por grupo. Lo conseguido se ve en color; lo que falta, en
## silueta. Al pasar el mouse se lee el nombre, el grupo, la condición, el progreso (jefes) y qué desbloquea.
## Solo presentación: no toca la partida ni la partida guardada.
const AchievementArt = preload("res://scripts/achievement_art.gd")
const Cups = preload("res://scripts/cups.gd")
const PER_ROW := 7
const ICON_SIZE := Vector2(77, 110)

## Logros conseguidos en la partida guardada en uso.
var earned: Array = []
## La partida guardada eligió «Desbloquear todo»: ya no suma logros.
var all_unlocked := false

func _init() -> void:
	title_text = "LOGROS"
	has_tabs = false
	node_name = "AchievementShelf"

func collect_ids() -> Array:
	return Achievements.ids()

## Tres estantes de siete por página (boceto aprobado 01/12/2026): los 42 logros se reparten parejo en dos páginas de 21.
const ACHIEVEMENTS_PER_PAGE := SHELVES * PER_ROW

func page_count() -> int:
	return maxi(1, ceili(float(ids.size()) / ACHIEVEMENTS_PER_PAGE))

func show_page(index: int) -> void:
	page = clampi(index, 0, page_count() - 1)
	for child in shelf_layer.get_children(): child.free()
	var pitch_y := SHELF_AREA.size.y / SHELVES
	var pitch_x := SHELF_AREA.size.x / PER_ROW
	for shelf in SHELVES:
		var plank_y := (shelf + 1) * pitch_y - 26.0
		_plank(Rect2(0, plank_y, SHELF_AREA.size.x, 22))
		for slot in PER_ROW:
			var at: int = page * ACHIEVEMENTS_PER_PAGE + shelf * PER_ROW + slot
			if at >= ids.size(): continue
			_icon(ids[at], Rect2(slot * pitch_x + (pitch_x - ICON_SIZE.x) / 2.0, plank_y - ICON_SIZE.y + 4, ICON_SIZE.x, ICON_SIZE.y))
	page_label.text = "%d / %d logros%s" % [earned.filter(func(id): return id in ids).size(), ids.size(), " · progreso con todo desbloqueado: ya no suma logros" if all_unlocked else ""]
	if page_count() > 1:
		page_label.text += " · página %d / %d" % [page + 1, page_count()]
		left_arrow.show()
		right_arrow.show()
		left_arrow.disabled = page == 0
		right_arrow.disabled = page == page_count() - 1
	else:
		left_arrow.hide()
		right_arrow.hide()
	var first: String = ids[page * ACHIEVEMENTS_PER_PAGE]
	select(selected if selected in ids and ids.find(selected) / ACHIEVEMENTS_PER_PAGE == page else first)

func _icon(id: String, spot: Rect2) -> void:
	var button := Button.new()
	button.name = "Achievement_" + id
	button.position = spot.position
	button.size = spot.size
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(func(): select(id))
	button.mouse_entered.connect(func(): select(id))
	shelf_layer.add_child(button)
	var art := AchievementArt.new()
	art.achievement_id = id
	art.earned = id in earned
	art.size = spot.size
	button.add_child(art)

func select(id: String) -> void:
	selected = id
	name_label.text = Achievements.name_of(id)
	var group_name := ""
	for group in Achievements.GROUPS:
		if group[0] == Achievements.DATA[id].group: group_name = group[1]
	var status := "Conseguido" if id in earned else "Falta"
	var progress := Achievements.progress_of(id, bosses_defeated, synergies_seen, profile_data)
	if id not in earned and not progress.is_empty(): status += " (%d/%d)" % [progress.done, progress.total]
	meta_label.text = group_name + " · " + status
	var text := Achievements.text_of(id)
	var unlocks: Array = Achievements.unlocks_of(id)
	if not unlocks.is_empty():
		var names: Array = unlocks.map(func(coin): return "«%s» (%s)" % [Coins.definition(coin).name, Coins.RARITY_NAMES.get(Coins.rarity_of(coin), "").to_lower()])
		text += "\nDesbloquea " + ", ".join(names) + ": desde ahí puede salir en la tienda."
	description_label.text = text
	for child in shelf_layer.get_children():
		if child is Button: child.modulate = Color.WHITE if child.name == "Achievement_" + id else Color(0.82, 0.8, 0.78)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_shelf()
		get_viewport().set_input_as_handled()
