extends SceneTree
## Revisión visual del tema 8: «Estadísticas» en dos hojas, la recompensa de Yunta (tres opciones), un paquete con Mazo
## marcado (cuatro stickers), las medallas nuevas en la mesa y la vitrina de logros. Escribe en test-results/maestria/.
## Uso (con GPU, sin --headless): godot --path . --script res://tests/mastery_review.gd
const Game = preload("res://scripts/game.gd")
const ProfileStore = preload("res://scripts/profile_store.gd")
const Skip = preload("res://tests/skip_tests.gd")
const OUT := "res://test-results/maestria"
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
	var store := ProfileStore.new("user://test-results/maestria-review")
	store.delete(1)
	store.create(1)
	for i in 23: store.record_run(1, {"won": i % 5 == 0, "level": 7})
	var facts: Array = []
	for pair in [["Par", 50], ["Doble par", 37], ["Trío", 41], ["Escalera", 12], ["Full", 9], ["Póker", 4], ["Generala", 1]]:
		for i in pair[1]: facts.append({"kind": "hand", "category": pair[0]})
	facts.append({"kind": "endless", "best_hand": 1840, "total": 23455, "level": 11})
	store.record_progress(1, facts)
	store.mark_seen(1)
	scene.profile_store = store
	scene.profiles_enabled = true
	scene.profile_slot = 1
	scene.preferences["last_profile"] = 1
	scene.back_to_start()
	scene.open_menu_panel("stats")
	var row: Control = scene.ui.find_child("Stat_Ganadas", true, false)
	if row != null: row.mouse_entered.emit()
	await shot("01-estadisticas-general")
	scene.open_menu_panel("stats_groups")
	await shot("02-estadisticas-grupos")
	scene.open_menu_panel("collections")
	scene.render()
	var shelf = preload("res://scripts/start_menu.gd").open_achievements(scene)
	shelf.show_page(2)
	shelf.select("mastery_trio")
	await shot("03-vitrina-maestria")
	shelf.close_shelf()
	scene.profiles_enabled = false
	# Yunta: tres opciones de recompensa.
	var game = Skip.campaign_game(31)
	game.passives = ["mastery_pair", "mastery_generala", "skull", "mastery_full", "mastery_poker"]
	game.play_next()
	game.roll()
	game.points = game.target()
	game.score_hand()
	game.close_encounter()
	if game.phase == "repair": game.resolve_repairs([])
	game.continue_after_reward()
	scene.game = game
	scene.session_started = true
	scene.render()
	await shot("04-yunta")
	# Mazo marcado: paquete de saltear con cuatro stickers.
	var pack = Skip.game_with("stickers")
	if pack != null:
		pack.passives = ["mastery_poker"]
		pack.skip_encounter()
		scene.game = pack
		scene.render()
		await shot("05-mazo-marcado")
	# Medallas nuevas en la bandeja de la mesa.
	var table = Game.new(37)
	table.passives = ["mastery_generala", "skull", "mastery_trio", "mastery_straight", "flat_mult"]
	scene.game = table
	scene.render()
	await shot("06-mesa")
	scene.game.copy_blank(scene.game.coin_inventory.equipped[0].instance_id)
	scene.render()
	await shot("07-mesa-copiada")
	store.delete(1)
	quit()

func shot(name: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "/" + name + ".png")
	print("captura ", name)
