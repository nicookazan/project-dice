extends SceneTree
## Revisión visual del tema 5 (vasos): «Elegí un vaso» (con bloqueados y con todo libre), el aviso del vaso nuevo y la
## mesa con cada vaso, quieto y en dos momentos de su animación. Escribe en test-results/vasos/ (partida guardada
## temporal ahí). Uso (con GPU, sin --headless): godot --path . --script res://tests/cups_review.gd
const ProfileStore = preload("res://scripts/profile_store.gd")
const Cups = preload("res://scripts/cups.gd")
const CupsTests = preload("res://tests/cups_tests.gd")
const OUT := "res://test-results/vasos"
var scene

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1440, 900))
	root.size = Vector2i(1440, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	scene = load("res://main.tscn").instantiate()
	scene.preferences_enabled = false
	scene.preferences.muted = true
	root.add_child(scene)
	await process_frame
	scene.profile_store = ProfileStore.new(OUT + "/partidas-" + str(Time.get_ticks_usec()))
	scene.profiles_enabled = true
	scene.campaign_mode = true
	scene.preferences["last_profile"] = 1
	var store = scene.profile_store
	store.create(1)
	store.record_progress(1, [{"kind": "seed", "cup": "classic"}, {"kind": "seed", "cup": "materials"}])
	scene.game.return_to_menu()
	scene.session_started = false
	scene.menu_panel = ""
	scene.render()
	await shot("01-aviso-vaso-nuevo")
	scene.dismiss_unlocks()
	scene.open_menu_panel("modes")
	await shot("01b-modos")
	scene.open_menu_panel("modes")
	scene.open_cups()
	await shot("02-elegir-vaso")
	scene.ui.find_child("Cup_elements", true, false).pressed.emit()
	await shot("03-elegir-vaso-bloqueado")
	store.unlock_everything(1)
	scene.open_menu_panel("modes")
	scene.open_cups()
	scene.ui.find_child("Cup_elements", true, false).pressed.emit()
	await shot("04-elegir-vaso-todo-libre", 12)
	for id in Cups.ORDER:
		scene.choose_cup(id)
		scene.game.begin_level()
		scene.render()
		await shot("05-mesa-%s-a" % id)
		await shot("05-mesa-%s-b" % id, 14)
		if id == "materials":
			CupsTests._to_shop(scene.game)
			scene.render()
			await shot("06-tienda-componentes-cerrada")
		scene.game.return_to_menu()
		scene.session_started = false
		scene.menu_panel = ""
	quit()

func shot(name: String, frames := 4) -> void:
	for i in frames: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "/" + name + ".png")
	print("captura ", name)
