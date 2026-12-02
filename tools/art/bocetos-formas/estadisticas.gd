extends SceneTree
## Boceto de «Estadísticas» (tema 8, 02/12/2026): dos hojas (General y Grupos) con la etiqueta en negrita y el número
## a la derecha, en dos variantes. No toca el juego: arma las hojas sobre la libreta real del menú y saca capturas.
## Uso (con GPU): godot --path . --script res://tools/art/bocetos-formas/estadisticas.gd → test-results/bocetos-maestria/
const MenuNotebook = preload("res://scripts/menu_notebook.gd")
const Notebook = preload("res://scripts/notebook.gd")
const OUT := "res://test-results/bocetos-maestria"
const GENERAL := [["Partidas", "23"], ["Ganadas", "4"], ["Perdidas", "19"], ["Nivel más alto", "7"], [], ["#Tras La Semilla"], ["Mejor mano", "1840"], ["Total", "23455"], ["Nivel", "11"]]
const GROUPS := [["Par", "50/50", true], ["Doble par", "37/50"], ["Trío", "41/50"], ["Escalera", "12/50"], ["Full", "9/50"], ["Póker", "4/50"], ["Generala", "1/50"]]
var scene

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1440, 900))
	root.size = Vector2i(1440, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	scene = load("res://main.tscn").instantiate()
	scene.profiles_enabled = false
	scene.preferences_enabled = false
	scene.preferences.muted = true
	scene.preferences.reduced_motion = true
	root.add_child(scene)
	await process_frame
	for variant in ["A", "B"]:
		for page in ["general", "grupos"]:
			scene.open_menu_panel("stats")
			await process_frame
			var sheet: Control = scene.ui.find_child("MenuNotebook", true, false)
			for child in sheet.get_children():
				if not child is TextureRect: child.free()
			MenuNotebook.write(sheet, "ESTADÍSTICAS", MenuNotebook.FIRST_RULE - 4.0 - 18.0 * MenuNotebook.SCALE, MenuNotebook.SCALE, true)
			_rows(sheet, GENERAL if page == "general" else GROUPS, variant)
			var nav_top := MenuNotebook.FIRST_RULE + MenuNotebook.RULE * 20 - MenuNotebook.BASE_GAP - 18.0 * MenuNotebook.SCALE
			MenuNotebook.write(sheet, "← Volver", nav_top, MenuNotebook.SCALE, false)
			var nav := MenuNotebook.write(sheet, "Grupos →" if page == "general" else "General →", nav_top, MenuNotebook.SCALE, false)
			nav.position.x = Notebook.RIGHT * 2.0 - 4.0 - Notebook.FONT.get_string_size(nav.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Notebook.FONT_SIZE).x * MenuNotebook.SCALE
			await shot("estadisticas-%s-%s" % [variant, page], Rect2(sheet.global_position, sheet.size))
	quit()

## A: etiqueta en negrita, número en letra común a la derecha. B: igual, con puntos guía hasta el número.
func _rows(sheet: Control, rows: Array, variant: String) -> void:
	var row := 2
	var right: float = Notebook.RIGHT * 2.0 - 4.0
	for entry in rows:
		var top := MenuNotebook.FIRST_RULE + MenuNotebook.RULE * row - MenuNotebook.BASE_GAP - 18.0 * MenuNotebook.SCALE
		if entry.is_empty():
			row += 1
			continue
		if entry[0].begins_with("#"):
			var head := MenuNotebook.write(sheet, entry[0].substr(1), top, MenuNotebook.SCALE, true)
			var line := ColorRect.new()
			line.color = MenuNotebook.INK
			line.position = Vector2(MenuNotebook.TEXT_LEFT, top + 26 * MenuNotebook.SCALE - 6)
			line.size = Vector2(Notebook.FONT.get_string_size(head.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Notebook.FONT_SIZE).x * MenuNotebook.SCALE + 6, 2)
			sheet.add_child(line)
			row += 2
			continue
		var label := MenuNotebook.write(sheet, entry[0], top, MenuNotebook.SCALE, true)
		var value := MenuNotebook.write(sheet, entry[1], top, MenuNotebook.SCALE, false)
		var w: float = Notebook.FONT.get_string_size(entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, Notebook.FONT_SIZE).x * MenuNotebook.SCALE
		value.position.x = right - w
		if variant == "B":
			var lw: float = Notebook.BOLD.get_string_size(entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, Notebook.FONT_SIZE).x * MenuNotebook.SCALE
			var x := MenuNotebook.TEXT_LEFT + lw + 8.0
			while x < value.position.x - 10.0:
				var dot := ColorRect.new()
				dot.color = Color(MenuNotebook.INK, 0.55)
				dot.position = Vector2(x, top + 22 * MenuNotebook.SCALE - 8)
				dot.size = Vector2(2, 2)
				sheet.add_child(dot)
				x += 8.0
		if entry.size() > 2:
			var marker := ColorRect.new()
			marker.color = MenuNotebook.HIGHLIGHT
			marker.position = Vector2(MenuNotebook.TEXT_LEFT - 4, top + 6)
			marker.size = Vector2(right - MenuNotebook.TEXT_LEFT + 8, 26)
			sheet.add_child(marker)
			sheet.move_child(marker, 1)
		row += 2

func shot(name: String, area: Rect2) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image().get_region(Rect2i(area))
	image.save_png(OUT + "/" + name + ".png")
	print("captura ", name)
