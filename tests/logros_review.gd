extends SceneTree
## Revisión visual del tema 4 (logros y desbloqueos): aviso del menú, vitrina, estante con siluetas, panel de partidas
## con «Desbloquear todo» y las icónicas nuevas. Escribe en test-results/logros/ (usa una partida guardada temporal ahí).
## Uso (con GPU, sin --headless): godot --path . --script res://tests/logros_review.gd
const ProfileStore = preload("res://scripts/profile_store.gd")
const StartMenu = preload("res://scripts/start_menu.gd")
const OUT := "res://test-results/logros"
var scene

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1440, 900))
	root.size = Vector2i(1440, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	scene = load("res://main.tscn").instantiate()
	scene.preferences_enabled = false
	scene.preferences.muted = true
	scene.preferences.reduced_motion = true
	root.add_child(scene)
	await process_frame
	var folder := OUT + "/partidas-" + str(Time.get_ticks_usec())
	scene.profile_store = ProfileStore.new(folder)
	scene.profiles_enabled = true
	scene.campaign_mode = true
	scene.preferences["last_profile"] = 1
	var store = scene.profile_store
	store.create(1)
	store.record_run(1, {"won": false, "level": 5})
	store.record_progress(1, [{"kind": "level", "level": 5}, {"kind": "boss", "id": "l1_kioskero"}, {"kind": "boss", "id": "l1_payador"},
		{"kind": "boss", "id": "l1_palomas"}, {"kind": "boss", "id": "l3_gotico"}, {"kind": "boss", "id": "l2_cebador"},
		{"kind": "hand", "five_element": "fire"}, {"kind": "hand", "sixes_generala": true, "served_generala": true}])
	scene.game.return_to_menu()
	scene.session_started = false
	scene.menu_panel = ""
	scene.render()
	await shot("01-aviso-menu")
	scene.dismiss_unlocks()
	store.record_progress(1, [{"kind": "seed", "cup": "classic"}])
	scene.render()
	await shot("02-aviso-icónica")
	scene.dismiss_unlocks()
	scene.open_menu_panel("collections")
	await shot("03-colecciones")
	var shelf = StartMenu.open_achievements(scene)
	await shot("04-vitrina")
	shelf.select("level_3_bosses")
	await shot("05-vitrina-progreso")
	shelf.select("seed_classic")
	await shot("06-vitrina-icónica")
	shelf.close_shelf()
	await process_frame
	var coins = StartMenu.open_coins(scene)
	coins.show_page(coins.ids.find("napa") / coins.PER_PAGE)
	coins.select("full_moon")
	await shot("07-estante-bloqueada")
	coins.select("napa")
	await shot("08-estante-desbloqueada")
	coins.show_page(coins.ids.find("icon_debut") / coins.PER_PAGE)
	coins.select("icon_debut")
	await shot("09-estante-icónicas")
	coins.close_shelf()
	await process_frame
	scene.open_menu_panel("")
	scene.show_profiles()
	await shot("10-partidas")
	store.unlock_everything(1)
	scene.show_profiles()
	await shot("11-partidas-todo-desbloqueado")
	scene.detail.hide()
	quit()

func shot(name: String, settle := true) -> void:
	for i in (4 if settle else 1): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "/" + name + ".png")
	print("captura ", name)
