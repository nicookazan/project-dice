extends SceneTree
## Revisión visual del brillo de las icónicas (01/12/2026): las cinco a 3× sobre el azul de las ventanas, cuadro por
## cuadro durante una vuelta completa. Escribe en test-results/iconicas-brillo/.
## Uso (con GPU, sin --headless): godot --path . --script res://tests/iconicas_brillo_review.gd
const CoinArt = preload("res://scripts/coin_art.gd")
const OUT := "res://test-results/iconicas-brillo"
const IDS = ["icon_debut", "icon_elements", "icon_materials", "icon_electrician", "icon_mixed"]

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1440, 900))
	root.size = Vector2i(1440, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var bg := ColorRect.new()
	bg.color = Color("0d1728")
	bg.size = Vector2(640, 160)
	root.add_child(bg)
	for index in IDS.size():
		var art := CoinArt.new()
		art.coin_id = IDS[index]
		art.position = Vector2(20 + index * 122, 26)
		art.size = Vector2(96, 108)
		root.add_child(art)
	await process_frame
	for frame in 45:
		await create_timer(0.1).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(0, 0, 640, 160)).save_png("%s/cuadro-%02d.png" % [OUT, frame])
	print("listo")
	quit()
