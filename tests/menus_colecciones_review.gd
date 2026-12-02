extends SceneTree
## Capturas de los menús y colecciones rediseñados (01/12/2026): menú con libreta y dados, opciones, Colecciones con
## solapas, sinergias, logros y la ventana de la tienda. Necesita GPU: correr sin --headless.
const StartMenu = preload("res://scripts/start_menu.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
var prefix := "menus-"

func _initialize() -> void:
	root.size = Vector2i(1440, 900)
	var scene = load("res://main.tscn").instantiate()
	scene.profiles_enabled = false
	scene.campaign_mode = false
	root.add_child(scene)
	await process_frame
	scene.game.return_to_menu()
	scene.session_started = false
	scene.open_menu_panel("")
	await capture("1-menu")
	scene.open_menu_panel("modes")
	await capture("1b-modos")
	scene.open_cups()
	await capture("1c-vasos")
	scene.open_menu_panel("collections")
	await capture("2-colecciones")
	StartMenu.open_coins(scene)
	await capture("3-medallas")
	var shelf = scene.ui.find_child("CoinShelf", true, false)
	shelf.set_tab("coins")
	await capture("4-monedas")
	shelf.free()
	StartMenu.open_synergies(scene)
	await capture("5-sinergias")
	scene.ui.find_child("SynergyBook", true, false).free()
	StartMenu.open_achievements(scene)
	await capture("6-logros")
	scene.ui.find_child("AchievementShelf", true, false).free()
	scene.show_options()
	await capture("7-opciones")
	scene.detail.hide()
	scene.start_new_run(3)
	scene.game.phase = "shop"
	scene.render()
	await capture("8-tienda")
	quit()

func capture(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://test-results")
	root.get_texture().get_image().save_png("res://test-results/" + prefix + name + ".png")
