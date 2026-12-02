extends SceneTree
## Revisión visual del aro dorado de los stickers del termo (sigue la forma nueva de cada sticker), en la mesa y en la
## tienda, con stickers comunes y dorados (nivel 10+). Escribe en test-results/aro-stickers/.
## Uso (con GPU, sin --headless): godot --path . --script res://tests/sticker_ring_review.gd
const Game = preload("res://scripts/game.gd")
const Drop = preload("res://tests/felt_drop_tests.gd")
const OUT := "res://test-results/aro-stickers"
const IDS := ["pair_loose", "trio", "straight", "full", "poker", "generala"]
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
	for shop in [false, true]:
		var game = Game.new(521)
		game.cup.stickers = {"pair_loose": 1, "trio": 3, "straight": 12, "full": 2, "poker": 10, "generala": 1}
		if shop:
			game.phase = "lobby"
			game.points = game.target()
		scene.game = game
		scene.session_started = true
		scene.render()
		if shop:
			scene.act(scene.game.open_shop)
		for id in IDS:
			var zone: Control = scene.ui.find_child("StickerZone_" + id, true, false)
			if zone == null:
				print("sin zona ", id)
				continue
			await Drop.motion(scene, zone.get_global_rect().get_center())
			scene.update_hover_description()
			await shot("%s-%s" % ["tienda" if shop else "mesa", id], zone.get_global_rect().grow(70))
	quit()

func shot(name: String, area: Rect2) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var crop := Rect2i(area.intersection(Rect2(Vector2.ZERO, Vector2(1440, 900))))
	image = image.get_region(crop)
	image.resize(crop.size.x * 2, crop.size.y * 2, Image.INTERPOLATE_NEAREST)
	image.save_png(OUT + "/" + name + ".png")
	print("captura ", name)
