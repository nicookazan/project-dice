extends SceneTree
## Capturas reales de la mesa para los bocetos de animaciones de sinergias (tema 7). No toca el proyecto.
## Uso: godot --path . --resolution 1440x900 --script res://tools/art/bocetos-sinergias/capture.gd (sin --headless).
## Escribe en test-results/bocetos-sinergias/cap: un PNG por escena y dados.json con el rectángulo de cada dado.
var OUT := ProjectSettings.globalize_path("res://test-results/bocetos-sinergias/cap/")
const Game = preload("res://scripts/game.gd")
const Profile = preload("res://scripts/validation_profile.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
var scene
var rects := {}

## Cada escena: valores, [material, elemento] por dado y los dados seleccionados (el grupo armado).
const SCENES := {
	"mismo": {"values": [5, 5, 2, 6, 3], "dice": [["steel", "fire"], ["copper", "electricity"], ["", ""], ["wood", "earth"], ["", ""]], "selected": []},
	"entre": {"values": [4, 4, 4, 2, 6], "dice": [["steel", ""], ["", "water"], ["wood", ""], ["", ""], ["", ""]], "selected": [0, 1, 2]},
	"entre2": {"values": [3, 3, 5, 5, 1], "dice": [["copper", ""], ["", "earth"], ["gold", ""], ["", "water"], ["", ""]], "selected": [0, 1, 2, 3]},
	# Ronda 2 (por elemento). Mismo dado: los dados 0 y 4 tienen material y elemento. Entre dados: 0 → 1 y 3 → 4.
	"m-fire": {"values": [5, 2, 3, 1, 6], "dice": [["steel", "fire"], ["", ""], ["", ""], ["", ""], ["wood", "fire"]], "selected": []},
	"m-water": {"values": [2, 5, 4, 6, 1], "dice": [["copper", "water"], ["", ""], ["", ""], ["", ""], ["gold", "water"]], "selected": []},
	"m-electricity": {"values": [3, 1, 5, 2, 6], "dice": [["copper", "electricity"], ["", ""], ["", ""], ["", ""], ["gold", "electricity"]], "selected": []},
	"m-earth": {"values": [4, 1, 2, 5, 3], "dice": [["wood", "earth"], ["", ""], ["", ""], ["", ""], ["steel", "earth"]], "selected": []},
	"m-wind": {"values": [6, 3, 1, 4, 2], "dice": [["steel", "wind"], ["", ""], ["", ""], ["", ""], ["wood", "wind"]], "selected": []},
	"e-fire": {"values": [5, 5, 1, 6, 6], "dice": [["copper", ""], ["", "fire"], ["", ""], ["steel", ""], ["", "fire"]], "selected": [0, 1, 3, 4]},
	"e-water": {"values": [2, 2, 6, 3, 3], "dice": [["steel", ""], ["", "water"], ["", ""], ["gold", ""], ["", "water"]], "selected": [0, 1, 3, 4]},
	"e-electricity": {"values": [4, 4, 1, 6, 6], "dice": [["wood", ""], ["", "electricity"], ["", ""], ["steel", ""], ["", "electricity"]], "selected": [0, 1, 3, 4]},
	"e-earth": {"values": [3, 3, 6, 5, 5], "dice": [["steel", ""], ["", "earth"], ["", ""], ["copper", ""], ["", "earth"]], "selected": [0, 1, 3, 4]},
	"e-wind": {"values": [1, 1, 4, 2, 2], "dice": [["copper", ""], ["", "wind"], ["", ""], ["gold", ""], ["", "wind"]], "selected": [0, 1, 3, 4]}}

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	scene = load("res://main.tscn").instantiate()
	scene.profiles_enabled = false
	scene.preferences_enabled = false
	scene.preferences.muted = true
	scene.preferences.reduced_motion = true
	scene.preferences.speed = 0
	root.add_child(scene)
	await process_frame
	for name in SCENES: await capture(name, SCENES[name])
	var f := FileAccess.open(OUT + "dados.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rects, "\t"))
	f.close()
	print("CAPTURE OK")
	quit(0)

func capture(name: String, data: Dictionary) -> void:
	var g = Game.new(521)
	Profile.apply(g)
	for i in range(5):
		g.dice[i].material = data.dice[i][0] if data.dice[i][0] != "" else "basic"
		g.dice[i].element = data.dice[i][1]
	Fixture.set_values(g, data.values)
	scene.game = g
	scene.selected = data.selected.duplicate()
	scene.render()
	await create_timer(0.3).timeout
	scene.background.set_process(false)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
	var list := []
	for i in range(5):
		var d: Control = scene.table_dice[i]
		var t := d.get_global_transform()
		var c: Vector2 = t * (d.size / 2.0)
		list.append([c.x, c.y, d.size.x * t.get_scale().x, t.get_rotation()])
	rects[name] = list
