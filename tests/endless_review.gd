extends SceneTree
## Revisión visual del modo sin fin (docs/MODO-SIN-FIN.md): recompensas con «Seguir jugando», tienda de después de
## La Semilla, mesa del nivel 8 (día) y del 14 (cielo), derrota y «Estadísticas». Escribe en test-results/sin-fin/.
## Uso (con GPU, sin --headless): godot --path . --script res://tests/endless_review.gd
const T = preload("res://tests/endless_tests.gd")
const ProfileStore = preload("res://scripts/profile_store.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const OUT := "res://test-results/sin-fin"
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
	scene.game = T.after_seed(2847193650)
	scene.session_started = true
	scene.finale_shown = "ending"
	scene.run_recorded = true
	scene.show_credits()
	scene.show_rewards()
	await shot("01-recompensas")
	scene.keep_playing()
	await shot("02-tienda-despues")
	scene.act(scene.game.exit_shop)
	await shot("03-seleccion-nivel-8")
	scene.act(scene.game.play_next)
	await shot("04-nivel-8")
	scene.game = T.at_level(2847193650, 14)
	scene.game.begin_level()
	scene.render()
	await shot("05-nivel-14-cielo")
	var lost = T.at_level(2847193650, 9)
	lost.endless_stats.previous = {"best_hand": 40, "total": 100, "level": 8}
	lost.begin_level()
	lost.roll()
	lost.score_hand()
	lost.next_hand()
	lost.roll()
	lost.score_hand()
	scene.game = lost
	scene.render()
	await shot("06-derrota")
	var store := ProfileStore.new("user://test-results/sin-fin-review")
	store.delete(1)
	store.create(1)
	store.record_run(1, {"won": true, "level": 7})
	store.record_progress(1, [{"kind": "endless", "best_hand": 1840, "total": 23455, "level": 11}])
	scene.profile_store = store
	scene.profiles_enabled = true
	scene.profile_slot = 1
	scene.preferences["last_profile"] = 1
	scene.back_to_start()
	scene.open_menu_panel("")
	await shot("07-menu")
	scene.open_menu_panel("stats")
	await shot("08-estadisticas")
	store.delete(1)
	quit()

func shot(name: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "/" + name + ".png")
	print("captura ", name)
