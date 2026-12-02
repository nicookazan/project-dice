extends SceneTree
## Capturas de los pasos nuevos del tutorial (necesita GPU: sin --headless). Salen en test-results/tutorial-pasos/.
const ProfileStore = preload("res://scripts/profile_store.gd")
const OUT := "res://test-results/tutorial-pasos"
var scene

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1440, 900))
	root.size = Vector2i(1440, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	scene = load("res://main.tscn").instantiate()
	scene.profiles_enabled = true
	scene.profile_store = ProfileStore.new(OUT + "/perfil-" + str(Time.get_ticks_usec()))
	scene.preferences_enabled = false
	scene.preferences.muted = true
	scene.preferences.reduced_motion = true
	scene.campaign_mode = true
	root.add_child(scene)
	await process_frame
	scene.start_new_run(-1, false, true)
	scene.act(scene.game.begin_level)
	# Mano 2: otro trío.
	scene.game.points = 20
	scene.game.hand = 2
	scene.game.rolls_made = 0
	scene.tutorial_seen.append("h2_roll_0")
	scene.render()
	scene.game.roll()
	scene.render()
	await shot("01-mano2-trio")
	for id in [0, 1, 2]: scene.toggle_die(id)
	await shot("02-trio-ya-usado")
	# Cobro, selección con «Saltear», tienda guiada.
	scene.game.points = 50
	scene.game.phase = "hand_result"
	scene.game.close_encounter()
	scene.render()
	await shot("03-cobro")
	scene.game.continue_after_reward()
	scene.render()
	scene.game.open_shop()
	scene.render()
	await shot("04-tienda-recorrido")
	scene.tutorial_seen.append("shop")
	scene.render()
	await shot("05-tienda-material")
	scene.game.begin_purchase("components", scene.game.shop_state.components.slots[0].offer_id)
	scene.render()
	await shot("06-compra-dado")
	scene.game.set_purchase_target({"die_id": 0})
	scene.game.confirm_purchase()
	scene.render()
	scene.game.begin_purchase("components", scene.game.shop_state.components.slots[1].offer_id)
	scene.game.set_purchase_target({"die_id": 0})
	scene.render()
	await shot("07-compra-fuego-sinergia")
	scene.game.confirm_purchase()
	scene.render()
	await shot("08-tienda-lista")
	scene.inspect_die(0)
	await shot("09-ficha-dado")
	scene.die_panel.close_panel()
	scene.game.exit_shop()
	scene.render()
	await shot("10-selecciona-saltear")
	scene.game.rival = 2
	scene.game.phase = "play"
	scene.game._start_encounter()
	scene.render()
	await shot("11-jefe")
	scene.game.phase = "lost"
	scene.render()
	await shot("12-perdido")
	quit()

func shot(name: String) -> void:
	for i in 3: await process_frame
	root.get_texture().get_image().save_png(OUT + "/" + name + ".png")
	print("captura ", name)
