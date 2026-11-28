extends SceneTree
## Base de los bocetos de la libreta: captura la mesa con dos manos de ejemplo y vuelca su puntuación (la del juego)
## a escenarios.json, para que make_libreta.py dibuje los bocetos con números reales. Requiere GPU (sin --headless):
##   godot --path . --script res://tools/art/bocetos-libreta/base_review.gd
const Fixture = preload("res://tests/support/game_fixture.gd")
const Profile = preload("res://scripts/validation_profile.gd")
const OUT := "res://tools/art/bocetos-libreta/"

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1440, 900))
	var scene = load("res://main.tscn").instantiate()
	scene.profiles_enabled = false
	scene.preferences_enabled = false
	scene.preferences.muted = true
	scene.preferences.reduced_motion = true
	scene.preferences.speed = 0
	root.add_child(scene)
	await process_frame
	var data := {}

	# A: mano común (doble par armado y un dado suelto).
	prepare(scene, [5, 5, 2, 2, 3])
	var game = scene.game
	game.dice[0].shell = "sapphire"
	game.dice[1].element = "fire"
	game.passives = ["twopair_pts"]
	game.cup.stickers = {"pair_loose": 1}
	game.form_group([0, 1, 2, 3])
	scene.render()
	data["comun"] = dump(scene)
	await capture("comun")

	# B: mano cargada (full con gemas, elemento, hierro, mejora del 6, sticker y moneda).
	prepare(scene, [6, 6, 6, 2, 2])
	game = scene.game
	game.dice[0].shell = "emerald"
	game.dice[1].shell = "sapphire"
	game.dice[2].shell = "ruby"
	game.dice[3].shell = "diamond"
	game.dice[3].element = "water"
	game.dice[4].material = "steel"
	game.dice[4].encounter_effects["steel_points"] = 6.0
	game.global_points = {"6": 1}
	game.passives = ["full", "full_pts"]
	game.cup.stickers = {"full": 1}
	game.form_group([0, 1, 2, 3, 4])
	scene.render()
	data["cargada"] = dump(scene)
	await capture("cargada")

	var file := FileAccess.open(OUT + "escenarios.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	quit()

func prepare(scene, values: Array) -> void:
	scene.start_new_run(7)
	scene.game.begin_level()
	scene.game.sticker_catalog = Profile.stickers()
	scene.game.roll()
	Fixture.set_results(scene.game, values)
	scene.selected.clear()

func dump(scene) -> Dictionary:
	var game = scene.game
	var score: Dictionary = game.preview()
	assert(score.valid, str(score.errors))
	var sources := {}
	for row in score.rows:
		for die in row.die_rows:
			for entry in die.point_additions + die.point_factors:
				sources[entry.source] = scene.source_name(entry.source)
		for entry in row.multiplier_additions + row.multiplier_factors + row.copies + row.coin_points:
			sources[entry.source] = scene.source_name(entry.source)
	return {"score": score, "names": sources, "points": game.points, "target": game.target(), "hand": game.hand,
		"hands": game.hand_limit(), "cash": game.cash, "rolls": game.rolls_left, "level": game.level_index + 1,
		"rival": game.rival + 1, "rivals": game.level_encounters.size(), "boss": game.boss_rule.name,
		"rule": scene.BossRules.description(game.boss_rule, game.boss_state, game.hand), "message": game.message}

func capture(caption: String) -> void:
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.get_size() != Vector2i(1440, 900): image.resize(1440, 900, Image.INTERPOLATE_NEAREST)
	image.save_png(OUT + "base-" + caption + ".png")
	print("base ", caption)
