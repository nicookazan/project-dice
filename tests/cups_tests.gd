extends RefCounted
## Tema 5 (01/12/2026): vasos. Datos y cadena de desbloqueo, arranque de cada vaso (tope de repetidos, azar propio y
## reproducible), guardado v16, preferencia del último vaso y la pantalla «Elegí un vaso».
const Game = preload("res://scripts/game.gd")
const Cups = preload("res://scripts/cups.gd")
const Achievements = preload("res://scripts/achievements.gd")
const ProfileStore = preload("res://scripts/profile_store.gd")
const Preferences = preload("res://scripts/presentation_preferences.gd")
const Validator = preload("res://scripts/save_validator.gd")
const Migrations = preload("res://scripts/save_migrations.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const CupThrow = preload("res://scripts/cup_throw.gd")
const UI = preload("res://tests/interface_tests.gd")

const SEEDS := [3, 17, 404, 2026, 9001, 31337, 77, 123456, 5, 88]

static func run(scene, check: Callable) -> void:
	var folder := "res://test-results/vasos/" + str(Time.get_ticks_usec())
	_test_data(check)
	_test_start(check)
	_test_save(check)
	_test_preferences(folder, check)
	_test_ui(scene, folder, check)

static func _test_data(check: Callable) -> void:
	check.call(Cups.ORDER == ["classic", "materials", "mixed", "elements", "electrician"] and Cups.ORDER.all(func(id): return Cups.DATA.has(id)), "Vasos: cinco vasos, en el orden de la cadena (cuero, Barril, Remendado, Brasas, Bobina)")
	var art_ok := true
	for id in Cups.ORDER:
		var art: Dictionary = Cups.DATA[id].art
		for key in ["sheet", "calm", "front"]: art_ok = art_ok and ResourceLoader.exists(art[key])
		var sheet: Texture2D = load(art.sheet)
		var calm: Texture2D = load(art.calm)
		art_ok = art_ok and sheet.get_width() == int(art.cols) * 72 and sheet.get_height() == ceili(float(art.frames) / art.cols) * 94
		art_ok = art_ok and calm.get_width() == int(art.calm_cols) * 72 and calm.get_height() == ceili(float(art.calm_frames) / art.calm_cols) * 94
		var last := Cups.frame(id, (art.frames - 1) / float(art.fps), true)
		art_ok = art_ok and Rect2(Vector2.ZERO, sheet.get_size()).encloses(last.region)
	check.call(art_ok, "Vasos: cada hoja tiene sus cuadros de 72×94 completos, su versión tranquila y su pared delantera")
	check.call(Cups.frame("elements", 0.0, false).region.position == Vector2.ZERO and Cups.frame("elements", 1.0, true).region.position == Vector2(720, 0) and Cups.frame("elements", 1.6, true).region.position == Vector2(72, 94), "Vasos: el cuadro sale del reloj (10 por segundo, en grilla); sin movimiento, el primero")
	check.call(Cups.frame("mixed", 3.0, true, true).region.position == Vector2.ZERO and Cups.frame("electrician", 0.5, true, true).texture.resource_path.ends_with("calmo-v1.png"), "Vasos: con «Reducir destellos» el Remendado y la Bobina quedan quietos, sin destello ni chispas")
	check.call(Cups.available({}) == ["classic"], "Vasos: de entrada solo el de cuero")
	check.call(Cups.available({"achievements": ["seed_classic"]}) == ["classic", "materials"] and Cups.available({"achievements": ["seed_classic", "seed_materials", "seed_mixed"]}) == ["classic", "materials", "mixed", "elements"], "Vasos: La Semilla con cada vaso desbloquea el siguiente de la cadena")
	check.call(Cups.available({"achievements": ["seed_elements"]}) == ["classic", "electrician"], "Vasos: la Bobina pide La Semilla con las Brasas")
	check.call(Cups.available({"unlock_all": true}) == Cups.ORDER, "Vasos: «Desbloquear todo» libera los cinco")
	check.call(Cups.unlocked_by_achievement("seed_classic") == "materials" and Cups.unlocked_by_achievement("seed_electrician") == "" and Cups.unlocked_by_achievement("level_3") == "", "Vasos: cada logro de La Semilla dice qué vaso libera (la Bobina, ninguno)")
	check.call(Cups.unlock_hint("mixed") == "Vencé a La Semilla con el Barril." and Cups.unlock_hint("classic") == "", "Vasos: la condición del vaso bloqueado nombra al anterior")
	check.call(Achievements.earned_by({"kind": "seed", "cup": "materials"}, []) == ["seed_materials"] and Achievements.unlocks_of("seed_materials") == ["icon_materials"], "Vasos: La Semilla con el Barril da su logro y su icónica (Copa del mundo)")

static func _count(dice: Array, field: String) -> Dictionary:
	var counts := {}
	for die in dice:
		var value: String = str(die[field])
		counts[value] = counts.get(value, 0) + 1
	return counts

static func _max_repeat(dice: Array, field: String, skip: String) -> int:
	var counts := _count(dice, field)
	var top := 0
	for value in counts:
		if value != skip: top = maxi(top, counts[value])
	return top

static func _test_start(check: Callable) -> void:
	var same_as_before := true
	var untouched := true
	var shapes := {"materials": true, "elements": true, "electrician": true, "mixed": true}
	var repeats := true
	var reproducible := true
	var started := true
	var varied := {}
	for seed in SEEDS:
		var before := Game.new(0)
		before.begin_campaign(seed)
		var classic := Game.new(0)
		classic.begin_campaign(seed, [], "classic")
		same_as_before = same_as_before and before.snapshot() == classic.snapshot() and classic.dice.all(func(die): return die.material == "basic" and die.element == "" and die.shell == "")
		for id in ["materials", "mixed", "elements", "electrician"]:
			var game := Game.new(0)
			started = started and game.begin_campaign(seed, [], id)
			untouched = untouched and game.cup_kind == id and game.rng.state == classic.rng.state and game.selected_bosses == classic.selected_bosses and game.shop_state == classic.shop_state and game.boss_rule == classic.boss_rule
			var dice: Array = game.dice
			match id:
				"materials": shapes[id] = shapes[id] and dice.all(func(die): return die.material in Cups.MATERIALS and die.element == "" and die.shell == "")
				"elements": shapes[id] = shapes[id] and dice.all(func(die): return die.element in Cups.ELEMENTS and die.material == "basic" and die.shell == "")
				"electrician": shapes[id] = shapes[id] and dice.all(func(die): return die.element == "electricity" and die.material in ["steel", "copper", "gold"] and die.shell == "")
				"mixed": shapes[id] = shapes[id] and dice.all(func(die): return int(die.element != "") + int(die.material != "basic") + int(die.shell != "") == 1)
			repeats = repeats and _max_repeat(dice, "material", "basic") <= 2 and _max_repeat(dice, "element", "electricity" if id == "electrician" else "") <= 2 and _max_repeat(dice, "shell", "") <= 2
			var again := Game.new(0)
			again.begin_campaign(seed, [], id)
			reproducible = reproducible and again.dice == game.dice
			varied[id + str(dice.map(func(die): return [die.material, die.element, die.shell]))] = true
	check.call(started, "Vasos: la campaña arranca con cada vaso")
	check.call(same_as_before, "Vasos: con el de cuero la jugada sale idéntica a la de antes (mismos dados, misma tienda, mismo azar)")
	check.call(untouched, "Vasos: elegir otro vaso no corre el azar de la jugada (jefes, tienda y generador iguales)")
	for id in shapes: check.call(shapes[id], "Vasos: %s arranca como dice la tabla" % Cups.name_of(id))
	check.call(repeats, "Vasos: como mucho dos dados con la misma mejora (la electricidad de la Bobina no cuenta)")
	check.call(reproducible, "Vasos: misma semilla y mismo vaso, mismos dados")
	check.call(varied.size() >= 30, "Vasos: el arranque cambia con la semilla")
	var mixed_kinds := {}
	for seed in range(60):
		var game := Game.new(0)
		game.begin_campaign(seed, [], "mixed")
		for die in game.dice:
			if die.shell != "": mixed_kinds["gem"] = true
			if die.material != "basic": mixed_kinds["material"] = true
			if die.element != "": mixed_kinds["element"] = true
	check.call(mixed_kinds.size() == 3, "Vasos: el Remendado reparte gemas, materiales y elementos")
	var game := Game.new(0)
	game.begin_campaign(12, [], "elements")
	game.begin_tutorial(12)
	check.call(game.cup_kind == "classic" and game.dice.all(func(die): return die.element == ""), "Vasos: el tutorial siempre es con el vaso de cuero")
	game.return_to_menu()
	check.call(game.cup_kind == "classic", "Vasos: volver al menú deja el vaso de cuero")
	check.call(not Game.new(0).begin_campaign(1, [], "vaso_raro"), "Vasos: un vaso inexistente no arranca")

static func _test_save(check: Callable) -> void:
	var game := Game.new(0)
	game.begin_campaign(55, [], "electrician")
	var data := {"game": game.snapshot(), "ui": {"selected": [], "repair_selection": [], "shop_section": "components", "pack_panel_open": true}}
	check.call(Validator.validate(data) == "", "Guardado: una jugada con la Bobina es válida")
	var restored = SaveStore.new().restore_game(data)
	check.call(restored != null and restored.cup_kind == "electrician" and restored.dice == game.dice, "Guardado: al restaurar se conserva el vaso y los dados del arranque")
	var bad: Dictionary = data.duplicate(true)
	bad.game.cup_kind = "vaso_raro"
	check.call(Validator.validate(bad) != "", "Guardado: un vaso desconocido es inválido")
	var old: Dictionary = data.game.duplicate(true)
	old.erase("cup_kind")
	check.call(Migrations.cups_v16(old) == "" and old.cup_kind == "classic" and SaveStore.VERSION == 16, "Guardado v16: las jugadas anteriores pasan con el vaso de cuero")

static func _test_preferences(folder: String, check: Callable) -> void:
	var values: Dictionary = Preferences.DEFAULTS.duplicate(true)
	check.call(Preferences.valid(values) and values.last_cups == {}, "Preferencias: el último vaso arranca vacío")
	values.last_cups = {"1": "materials", "3": "elements"}
	check.call(Preferences.valid(values), "Preferencias: un vaso por partida guardada")
	values.last_cups = {"4": "materials"}
	var wrong_slot := not Preferences.valid(values)
	values.last_cups = {"1": 3}
	check.call(wrong_slot and not Preferences.valid(values), "Preferencias: ranura o vaso con forma inválida se rechaza")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var path := folder + "/preferences.cfg"
	var config := ConfigFile.new()
	var older: Dictionary = Preferences.DEFAULTS.duplicate(true)
	older.erase("last_cups")
	config.set_value("presentation", "version", 2)
	config.set_value("presentation", "values", older)
	config.save(ProjectSettings.globalize_path(path))
	var loaded: Dictionary = Preferences.new(path).load_values()
	check.call(loaded.get("last_cups") == {} and loaded.size() == Preferences.DEFAULTS.size(), "Preferencias: un archivo anterior se lee con el último vaso vacío")

static func _test_ui(scene, folder: String, check: Callable) -> void:
	scene.detail.hide()
	scene.cancel_navigation()
	var old_store = scene.profile_store
	var old_campaign: bool = scene.campaign_mode
	var old_preferences_enabled: bool = scene.preferences_enabled
	scene.preferences_enabled = false
	scene.profile_store = ProfileStore.new(folder + "/ui")
	scene.profiles_enabled = true
	scene.campaign_mode = true
	scene.preferences["last_profile"] = 1
	scene.preferences["last_cups"] = {}
	scene.profile_store.create(1)
	scene.tutorial_offer_slot = 0
	# Con un solo vaso libre, «Campaña» arranca directo.
	scene.game.return_to_menu()
	scene.session_started = false
	scene.open_menu_panel("modes")
	scene.choose_campaign()
	check.call(scene.ui.find_child("CupPicker", true, false) == null and scene.game.cup_kind == "classic" and not scene.game.campaign.is_empty(), "Elegir vaso: con solo el de cuero, la campaña arranca directo")
	# La Semilla con el de cuero libera el Barril: aparece la pantalla.
	scene.profile_store.record_progress(1, [{"kind": "seed", "cup": "classic"}])
	scene.profile_store.mark_seen(1)
	scene.game.return_to_menu()
	scene.session_started = false
	scene.open_menu_panel("modes")
	scene.choose_campaign()
	var picker: Node = scene.ui.find_child("CupPicker", true, false)
	check.call(picker != null and scene.menu_panel == "cups", "Elegir vaso: con dos vasos libres aparece «Elegí un vaso»")
	check.call(picker != null and Cups.ORDER.all(func(id): return picker.find_child("Cup_" + id, true, false) != null), "Elegir vaso: están los cinco, en orden")
	check.call(picker.find_child("CupPreview_mixed", true, false).locked and not picker.find_child("CupPreview_materials", true, false).locked, "Elegir vaso: los bloqueados se ven en silueta")
	picker.find_child("Cup_mixed", true, false).pressed.emit()
	var play: Button = picker.find_child("CupPlay", true, false)
	check.call(play.disabled and UI.text_in(picker, "Vencé a La Semilla con el Barril."), "Elegir vaso: uno bloqueado muestra la condición y no se puede jugar")
	picker.find_child("Cup_materials", true, false).pressed.emit()
	check.call(not play.disabled and play.text == "Jugar con el Barril" and UI.text_in(picker, Cups.text_of("materials")), "Elegir vaso: uno libre muestra qué cambia")
	play.pressed.emit()
	check.call(scene.game.cup_kind == "materials" and scene.game.dice.all(func(die): return die.material in Cups.MATERIALS), "Elegir vaso: «Jugar» arranca la campaña con el Barril")
	check.call(scene.preferences.last_cups == {"1": "materials"}, "Elegir vaso: se recuerda el último vaso de esta partida guardada")
	check.call(scene.background.cup_kind == "materials", "Mesa: el fondo dibuja el vaso de la jugada")
	var thrower := CupThrow.new()
	thrower.setup(scene.game.dice, {}, {"kind": "materials", "clock": 0.0})
	check.call(thrower.front_wall.texture.resource_path.ends_with("vaso-materials-frente-v1.png") and thrower.cup_kind == "materials", "Mesa: la tirada usa el vaso y la pared delantera de la jugada")
	thrower.free()
	# Vuelve a abrir con el último elegido.
	scene.game.return_to_menu()
	scene.session_started = false
	scene.open_menu_panel("modes")
	scene.choose_campaign()
	check.call(scene.cup_choice == "materials" and scene.ui.find_child("CupPicker", true, false).find_child("CupPlay", true, false).text == "Jugar con el Barril", "Elegir vaso: la próxima vez queda elegido el último")
	scene.ui.find_child("CupBack", true, false).pressed.emit()
	check.call(scene.menu_panel == "modes" and scene.ui.find_child("CupPicker", true, false) == null, "Elegir vaso: «Volver» vuelve a elegir modo")
	# La ventana de desbloqueos avisa el vaso nuevo.
	scene.profile_store.record_progress(1, [{"kind": "seed", "cup": "materials"}])
	scene.menu_panel = ""
	scene.render()
	var notice: Node = scene.ui.find_child("UnlockNotice", true, false)
	check.call(notice != null and UI.text_in(notice, "Nuevo vaso: Remendado"), "Aviso: La Semilla con el Barril anuncia el Remendado")
	notice.find_child("NoticeOk", true, false).pressed.emit()
	# Jugada debug: todos los vasos, sin recordar la elección.
	scene.cups_debug = false
	scene.open_cups(true)
	picker = scene.ui.find_child("CupPicker", true, false)
	check.call(picker != null and not picker.find_child("CupPreview_electrician", true, false).locked, "Debug: se puede elegir cualquier vaso")
	picker.find_child("Cup_electrician", true, false).pressed.emit()
	picker.find_child("CupPlay", true, false).pressed.emit()
	check.call(scene.game.debug_mode and scene.game.cup_kind == "electrician" and scene.preferences.last_cups == {"1": "materials"}, "Debug: arranca con la Bobina y no cambia el último vaso de la partida")
	# Si el último vaso quedó bloqueado (partida borrada y recreada), se elige el de cuero.
	scene.preferences["last_cups"] = {"1": "electrician"}
	scene.cups_debug = false
	check.call(scene.last_cup() == "classic", "Elegir vaso: si el último vaso está bloqueado, queda elegido el de cuero")
	scene.run_cup = "electrician"
	check.call(scene.cup_for_run() == "classic", "Elegir vaso: una jugada normal no arranca con un vaso bloqueado")
	scene.run_cup = "classic"
	scene.cups_debug = false
	scene.profile_store = old_store
	scene.profiles_enabled = false
	scene.preferences_enabled = old_preferences_enabled
	scene.campaign_mode = old_campaign
	scene.preferences["last_profile"] = 0
	scene.preferences["last_cups"] = {}
	scene.game.return_to_menu()
	scene.session_started = false
	scene.menu_panel = ""
