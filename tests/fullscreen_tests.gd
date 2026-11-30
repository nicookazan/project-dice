extends RefCounted
## Pantalla completa (30/11): preferencia guardada, encendida por defecto, F11 y Alt+Enter, interruptor en Opciones.
## El cambio real de la ventana se verifica en `level_flow_review.gd` (necesita ventana); acá, sin ventana, solo datos y UI.
const Prefs = preload("res://scripts/presentation_preferences.gd")
const Main = preload("res://scripts/main.gd")

static func key(code: Key, alt := false, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.alt_pressed = alt
	event.echo = echo
	return event

static func run(scene, check: Callable) -> void:
	scene.detail.hide()
	scene.confirmation.hide()
	scene.preferences_enabled = false
	check.call(Prefs.DEFAULTS.fullscreen == true and Prefs.valid(Prefs.DEFAULTS), "Pantalla completa: encendida por defecto")
	var wrong: Dictionary = Prefs.DEFAULTS.duplicate()
	wrong.fullscreen = 1
	check.call(not Prefs.valid(wrong), "Pantalla completa: la preferencia tiene que ser verdadero o falso")
	# Preferencias guardadas antes de esta opción: cargan y arrancan en pantalla completa.
	var old_keys: Dictionary = Prefs.DEFAULTS.duplicate()
	old_keys.erase("fullscreen")
	var store = Prefs.new("user://prefs_fullscreen_test.cfg")
	var config := ConfigFile.new()
	config.set_value("presentation", "version", 2)
	config.set_value("presentation", "values", old_keys)
	config.save(store.path)
	var loaded: Dictionary = store.load_values()
	check.call(Prefs.valid(loaded) and loaded.fullscreen == true and store.last_error == "", "Pantalla completa: preferencias viejas sin la clave cargan con pantalla completa")
	var edited: Dictionary = Prefs.DEFAULTS.duplicate()
	edited.fullscreen = false
	check.call(store.save_values(edited) and store.load_values().fullscreen == false, "Pantalla completa: apagarla se recuerda")
	DirAccess.remove_absolute(store.path)
	# Atajos.
	check.call(Main.is_fullscreen_shortcut(key(KEY_F11)) and Main.is_fullscreen_shortcut(key(KEY_ENTER, true)) and Main.is_fullscreen_shortcut(key(KEY_KP_ENTER, true)), "Pantalla completa: F11 y Alt+Enter la alternan")
	check.call(not Main.is_fullscreen_shortcut(key(KEY_ENTER)) and not Main.is_fullscreen_shortcut(key(KEY_F11, false, true)) and not Main.is_fullscreen_shortcut(key(KEY_SPACE, true)), "Pantalla completa: Enter solo, teclas repetidas y otras teclas no la tocan")
	# Opciones: el interruptor existe, refleja la preferencia y no pisa el texto de abajo.
	var before: Dictionary = scene.game.snapshot()
	scene.preferences.fullscreen = false
	scene.show_options()
	var toggle: CheckButton = scene.settings_panel.get_node_or_null("fullscreen")
	var footer: Label
	for child in scene.settings_panel.get_children():
		if child is Label and child.text.begins_with("Las señales"): footer = child
	check.call(toggle != null and toggle.text == "Pantalla completa" and not toggle.button_pressed and footer != null and toggle.position.y + toggle.get_combined_minimum_size().y <= scene.settings_panel.get_node("reduced_motion").position.y, "Pantalla completa: interruptor en Opciones, arriba de los demás")
	var last: CheckButton = scene.settings_panel.get_node("plays_list")
	check.call(last.position.y + last.get_combined_minimum_size().y <= footer.position.y and "Alt+Enter" in scene.detail_text, "Pantalla completa: la lista de opciones termina arriba del texto y la ayuda nombra Alt+Enter")
	toggle.button_pressed = true
	check.call(scene.preferences.fullscreen == true and scene.game.snapshot() == before, "Pantalla completa: el interruptor cambia la preferencia sin tocar la partida")
	scene.detail.hide()
