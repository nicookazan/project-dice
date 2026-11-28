extends SceneTree
## Capturas de la libreta en el juego. Requiere GPU (sin --headless):
##   godot --path . --script res://tests/notebook_review.gd
const Game = preload("res://scripts/game.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
const Profile = preload("res://scripts/validation_profile.gd")

var scene

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1440, 900))
	scene = load("res://main.tscn").instantiate()
	scene.profiles_enabled = false
	scene.preferences_enabled = false
	scene.preferences.muted = true
	scene.preferences.reduced_motion = true
	scene.preferences.speed = 0
	root.add_child(scene)
	await process_frame
	prepare([])
	scene.render()
	await capture("libreta-inicio")
	prepare([5, 5, 2, 2, 3])
	scene.game.dice[0].shell = "sapphire"
	scene.game.dice[1].element = "fire"
	scene.game.passives = ["twopair_pts"]
	scene.game.cup.stickers = {"pair_loose": 1}
	scene.game.form_group([0, 1, 2, 3])
	scene.render()
	await capture("libreta-comun")
	await capture_tip("libreta-comun-recuadro", "GroupTotal_0")
	scene.find_child("GroupSelect_1", true, false).pressed.emit()
	await capture("libreta-comun-sueltos")
	prepare([6, 6, 6, 2, 2])
	var game = scene.game
	for entry in [[0, "emerald"], [1, "sapphire"], [2, "ruby"], [3, "diamond"]]: game.dice[entry[0]].shell = entry[1]
	game.dice[3].element = "water"
	game.dice[4].material = "steel"
	game.dice[4].encounter_effects["steel_points"] = 6.0
	game.global_points = {"6": 1}
	game.passives = ["full", "full_pts"]
	game.cup.stickers = {"full": 1}
	game.form_group([0, 1, 2, 3, 4])
	scene.render()
	await capture("libreta-cargada")
	await capture_tip("libreta-cargada-sobre-caja", "BoxMult")
	game.score_hand()
	scene.render()
	await capture("libreta-anotada")
	# Muchos renglones, selección, jefe en juego y números grandes.
	prepare([4, 4, 2, 2, 6])
	game = scene.game
	game.rival = 2
	game._start_encounter()
	game.roll()
	Fixture.set_results(game, [4, 4, 2, 2, 6])
	game.passives = ["unused_rolls", "interest"]
	game.cash = 1234
	game.points = 98765
	game.form_group([0, 1])
	game.form_group([2, 3])
	scene.selected = [4]
	scene.render()
	await capture("libreta-muchos-renglones")
	scene.selected = []
	game.phase = "reward"
	scene.render()
	await capture("libreta-cobro")
	quit()

func prepare(values: Array) -> void:
	scene.start_new_run(7)
	scene.game.begin_level()
	scene.game.sticker_catalog = Profile.stickers()
	scene.selected.clear()
	scene.feedback_remaining = 0
	if values.is_empty(): return
	scene.game.roll()
	Fixture.set_results(scene.game, values)

func capture_tip(caption: String, zone_name: String) -> void:
	await process_frame
	var zone: Control = scene.find_child(zone_name, true, false)
	var at := zone.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	Input.warp_mouse(at)
	root.push_input(motion, true)
	await capture(caption)

func capture(caption: String) -> void:
	scene.feedback_remaining = 0
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.get_size() != Vector2i(1440, 900): image.resize(1440, 900, Image.INTERPOLATE_NEAREST)
	image.save_png("res://test-results/" + caption + ".png")
	print("captura ", caption)
