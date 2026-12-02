extends SceneTree
## Revisión visual de la recompensa del rival (elegir el número de la mejora global y del cambio de cara).
## Uso (con GPU, sin --headless): godot --path . --script res://tests/recompensas_review.gd
const EncounterChoice = preload("res://tests/encounter_choice_tests.gd")
const OUT := "res://test-results/recompensas"
var scene

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1440, 900))
	root.size = Vector2i(1440, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	scene = load("res://main.tscn").instantiate()
	scene.preferences_enabled = false
	scene.preferences.muted = true
	scene.preferences.reduced_motion = true
	root.add_child(scene)
	await process_frame
	scene.game = EncounterChoice.reward_game()
	scene.game.continue_after_reward()
	scene.render()
	await shot("01-opciones")
	scene.game.choose_reward(0)
	scene.game.set_reward_target({"number": 3})
	scene.render()
	await shot("02-mejora-global")
	scene.game.choose_reward(1)
	scene.game.set_reward_target({"die_id": 1, "face_index": 1, "number": 6})
	scene.render()
	await shot("03-cambio-de-cara")
	quit()

func shot(name: String) -> void:
	for i in 3: await process_frame
	root.get_texture().get_image().save_png(OUT + "/" + name + ".png")
	print("captura ", name)
