extends SceneTree
## Fondos reales para los bocetos de stickers y medallas (28/11/2026): mesa y tienda sin stickers y sin monedas pasivas
## (la de un uso queda), más las mismas pantallas con los seis stickers de hoy para comparar. No guarda nada.
## Uso (con GPU, sin --headless): godot --path . --script res://tools/art/bocetos-formas/capturas.gd
const Tests = preload("res://tests/encounter_choice_tests.gd")
const OUT := "res://test-results/bocetos-formas/"
var scene

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1440, 900))
	scene = load("res://main.tscn").instantiate()
	scene.profiles_enabled = false
	scene.preferences_enabled = false
	scene.preferences.muted = true
	scene.preferences.reduced_motion = true
	root.add_child(scene)
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	scene.start_new_run(7)
	press("PlayNext")
	await scene_with("mesa", {})
	await scene_with("mesa-hoy", all_stickers())
	scene.game = Tests.reward_game()
	scene.render()
	await frames()
	press("ContinueReward")
	await frames()
	press("SkipReward")
	await frames()
	press("OpenShop")
	await frames()
	await scene_with("tienda", {})
	await scene_with("tienda-hoy", all_stickers())
	await with_coins("tienda-5", 5)
	await with_coins("tienda-7", 7)
	scene.start_new_run(7)
	await frames()
	press("PlayNext")
	await frames()
	await with_coins("mesa-5", 5)
	print("BOCETOS FORMAS: capturas listas")
	quit()

func all_stickers() -> Dictionary:
	return {"pair_loose": 1, "trio": 1, "straight": 1, "full": 1, "poker": 1, "generala": 1}

func scene_with(caption: String, stickers: Dictionary) -> void:
	scene.game.cup.stickers = stickers.duplicate()
	scene.game.passives = []
	scene.game.coin_inventory.equipped = []
	scene.game.consumable = "double_mult"
	scene.render()
	await frames()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.get_size() != Vector2i(1440, 900): image.resize(1440, 900, Image.INTERPOLATE_NEAREST)
	image.save_png(OUT + "fondo-" + caption + ".png")
	print("captura ", caption)

## Con las ranuras ocupadas (para que el contador diga N/N) pero sin dibujar las monedas pasivas.
func with_coins(caption: String, count: int) -> void:
	var ids := ["full", "full_pts", "num_6", "veteran", "gold", "gems", "thermos"].slice(0, count)
	scene.game.cup.stickers = {}
	var equipped: Array = []
	for i in count: equipped.append(preload("res://scripts/coins.gd").instance(ids[i], 900 + i))
	scene.game.passives = ids
	scene.game.coin_inventory.equipped = equipped
	scene.game.coin_inventory.shared_capacity = count
	scene.game.consumable = "double_mult"
	scene.render()
	await frames()
	for id in ids:
		for node in scene.ui.find_children("OwnedCoin_" + id, "", true, false): node.visible = false
	for node in scene.ui.find_children("EquippedCoin_*", "", true, false): node.visible = false
	await frames()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.get_size() != Vector2i(1440, 900): image.resize(1440, 900, Image.INTERPOLATE_NEAREST)
	image.save_png(OUT + "fondo-" + caption + ".png")
	print("captura ", caption)

func frames() -> void:
	for i in 6: await process_frame

func press(node_name: String) -> void:
	var control = scene.ui.find_child(node_name, true, false)
	if control == null or control.disabled:
		push_error("No se pudo tocar " + node_name)
		return
	control.pressed.emit()
