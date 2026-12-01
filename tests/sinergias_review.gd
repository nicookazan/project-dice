extends SceneTree
## Capturas del tema 7 (sinergias) en el juego real: animaciones de la mesa (cuadros para armar GIF), libreta, ficha del
## dado, Colecciones (sinergias, logros, medallas) y la tienda después del jefe con un vaso nuevo. Requiere GPU (sin
## --headless). Escribe en test-results/sinergias/.
const Fixture = preload("res://tests/support/game_fixture.gd")
const Game = preload("res://scripts/game.gd")
const T = preload("res://tests/felt_drop_tests.gd")
const ValidationProfile = preload("res://scripts/validation_profile.gd")
const SynergyBook = preload("res://scripts/synergy_book.gd")
const AchievementShelf = preload("res://scripts/achievement_shelf.gd")
const CoinShelf = preload("res://scripts/coin_shelf.gd")
const Synergies = preload("res://scripts/synergies.gd")
const Coins = preload("res://scripts/coins.gd")
const Achievements = preload("res://scripts/achievements.gd")
var OUT := ProjectSettings.globalize_path("res://test-results/sinergias/")
var scene

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT + "frames")
	scene = load("res://main.tscn").instantiate()
	scene.profiles_enabled = false
	scene.preferences_enabled = false
	scene.preferences.muted = true
	scene.preferences.speed = 1
	scene.preferences.reduced_motion = false
	scene.preferences.reduced_flashes = false
	root.add_child(scene)
	await process_frame
	# 1. Mismo dado: fuego, agua, electricidad, tierra y viento, cada uno con su chispa.
	await table("mismo", [[5, "steel", "fire"], [2, "copper", "water"], [4, "gold", "electricity"], [3, "wood", "earth"], [6, "steel", "wind"]], [], [])
	# 2. Entre dados: dos parejas en el grupo armado (hierro con agua y madera con electricidad) y un cobre con viento.
	await table("entre-1", [[2, "steel", "water"], [2, "steel", "water"], [1, "copper", "wind"], [6, "wood", "electricity"], [6, "wood", "electricity"]], [0, 1, 3, 4], [])
	# 3. Entre dados: cobre con fuego y cobre con tierra.
	await table("entre-2", [[3, "copper", "fire"], [3, "copper", "fire"], [1, "", ""], [5, "copper", "earth"], [5, "copper", "earth"]], [0, 1, 3, 4], [])
	# 4. Libreta con Forja y la ficha del dado.
	scene.game = make_game([[5, "steel", "fire"], [5, "", ""], [2, "", ""], [3, "", ""], [1, "", ""]])
	scene.game.dice[0].encounter_effects["steel_points"] = 6.0
	scene.game.form_group([0, 1])
	scene.render()
	await create_timer(0.3).timeout
	var center: Vector2 = scene.table_dice[0].get_global_transform() * Vector2(31, 31)
	await T.motion(scene, center)
	scene.update_hover_description()
	await shot("libreta-y-ficha")
	await T.motion(scene, Vector2(1300, 120))
	# 5. Colecciones: sinergias, logros (página 2) y medallas nuevas.
	var book := SynergyBook.new()
	book.synergies_seen = ["forge", "temper", "conductor", "lightning", "root"]
	scene.ui.add_child(book)
	await create_timer(0.3).timeout
	book.select("temper")
	await shot("colecciones-sinergias")
	book.queue_free()
	var shelf := AchievementShelf.new()
	shelf.earned = ["level_3", "synergy_first"]
	shelf.synergies_seen = ["forge", "temper", "conductor"]
	scene.ui.add_child(shelf)
	await process_frame
	shelf.show_page(1)
	shelf.select("synergy_steel")
	await shot("colecciones-logros")
	shelf.queue_free()
	var coins := CoinShelf.new()
	coins.unlocked = ["syn_affinity", "syn_forge"]
	scene.ui.add_child(coins)
	await process_frame
	coins.show_page(Coins.DATA.keys().find("syn_affinity") / CoinShelf.PER_PAGE)
	coins.select("syn_forge")
	await shot("colecciones-medallas")
	coins.show_page(Coins.DATA.keys().find("syn_alchemist") / CoinShelf.PER_PAGE)
	coins.select("syn_chain")
	await shot("colecciones-medallas-2")
	coins.queue_free()
	# 6. Tienda después del jefe con el Barril: componentes abre, solo con elementos.
	var barrel = Game.new(0)
	barrel.begin_campaign(808, [], "materials")
	ValidationProfile.apply(barrel)
	barrel.rival = barrel.level_encounters.size() - 1
	barrel.phase = "lobby"
	barrel.shop_closed = false
	barrel.open_shop()
	barrel.cash = 30
	scene.game = barrel
	scene.render()
	await create_timer(0.4).timeout
	await shot("tienda-post-jefe")
	print("SINERGIAS REVIEW OK")
	quit(0)

func make_game(specs: Array):
	var game = Fixture.RepeatGame.new(46)
	ValidationProfile.apply(game)
	Fixture.set_values(game, specs.map(func(spec): return spec[0]))
	for i in specs.size():
		game.dice[i].material = specs[i][1] if specs[i][1] != "" else "basic"
		game.dice[i].element = specs[i][2]
	return game

## Mesa con esos dados; `group` se arma; se guardan 36 cuadros cada 70 ms de la zona de los dados.
func table(name: String, specs: Array, group: Array, selected: Array) -> void:
	scene.game = make_game(specs)
	if not group.is_empty(): scene.game.form_group(group)
	scene.selected = selected
	scene.render()
	await create_timer(0.4).timeout
	await shot(name)
	for frame in 36:
		await create_timer(0.07).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(370, 320, 720, 340)).save_png(OUT + "frames/%s-%02d.png" % [name, frame])

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
