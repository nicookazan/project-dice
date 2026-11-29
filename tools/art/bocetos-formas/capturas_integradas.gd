extends SceneTree
## Capturas del juego con las insignias y los stickers «con onda» ya integrados (28/11/2026). No guarda nada.
## Uso (con GPU, sin --headless): godot --path . --script res://tools/art/bocetos-formas/capturas_integradas.gd
const Tests = preload("res://tests/encounter_choice_tests.gd")
const Coins = preload("res://scripts/coins.gd")
const OUT := "res://test-results/formas-integradas/"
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
	press("Collections")
	press("CollectionStickers")
	await capture("album")
	scene.ui.find_child("StickerBook", true, false).close_book()
	await frames()
	press("CollectionCoins")
	await capture("coleccion-1")
	press("NextPage")
	await capture("coleccion-2")
	scene.ui.find_child("CoinShelf", true, false).close_shelf()
	await frames()
	scene.start_new_run(7)
	await frames()
	press("PlayNext")
	await frames()
	equip(["pair_mult", "full_pts", "num_6", "veteran", "gold"], 5, 1)
	await capture("mesa")
	scene.open_sticker_book("trio")
	await capture("mesa-ficha-sticker")
	scene.sticker_book.close_book()
	await frames()
	scene.inspect_coin("veteran")
	await capture("mesa-ficha-medalla")
	scene.detail.hide()
	scene.start_new_run(7)
	await frames()
	scene.game = Tests.reward_game()
	scene.render()
	await frames()
	press("ContinueReward")
	await frames()
	press("SkipReward")
	await frames()
	press("OpenShop")
	await frames()
	scene.game.cash = 60
	equip(["gems", "straight4", "first_roll", "thermos", "trio_mult"], 5, 1)
	await capture("tienda")
	equip(["generala", "poker_pts", "odd", "wildcard", "extra_hand", "pocket", "pocket_small"], 7, 10)
	scene.game.coin_inventory.consumables = [Coins.instance("double_mult", 950), Coins.instance("boost", 951)]
	scene.game.coin_inventory.consumable_capacity = 2
	scene.render()
	await capture("tienda-7-dorados")
	var offer: Control = scene.ui.find_child("Shop_stickers", true, false).find_child("Offer_0", true, false)
	var target: Control = offer.find_child("ObjectHover", true, false) if offer else null
	if target:
		target.mouse_entered.emit()
		await frames()
		await capture("tienda-aro-sticker")
		target.mouse_exited.emit()
	var coin_offer: Control = scene.ui.find_child("Shop_coins", true, false).find_child("Offer_0", true, false)
	var coin_target: Control = coin_offer.find_child("ObjectHover", true, false) if coin_offer else null
	if coin_target:
		coin_target.mouse_entered.emit()
		await frames()
		await capture("tienda-aro-medalla")
	print("CAPTURAS INTEGRADAS: listo")
	quit()

func equip(ids: Array, capacity: int, level: int) -> void:
	var equipped: Array = []
	for i in ids.size(): equipped.append(Coins.instance(ids[i], 900 + i))
	scene.game.coin_inventory.equipped = equipped
	scene.game.passives = ids
	scene.game.coin_inventory.shared_capacity = capacity
	scene.game.consumable = "double_mult"
	scene.game.cup.stickers = {"pair_loose": level, "trio": level, "straight": level, "full": level, "poker": level, "generala": level}
	scene.render()

func frames() -> void:
	for i in 6: await process_frame

func press(node_name: String) -> void:
	var control = scene.ui.find_child(node_name, true, false)
	if control == null or control.disabled:
		push_error("No se pudo tocar " + node_name)
		return
	control.pressed.emit()

func capture(caption: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.get_size() != Vector2i(1440, 900): image.resize(1440, 900, Image.INTERPOLATE_NEAREST)
	image.save_png(OUT + caption + ".png")
	print("captura ", caption)
