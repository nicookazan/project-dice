extends RefCounted
## Tema 4 (30/11/2026): logros, desbloqueos, partida guardada v2, «Desbloquear todo», aviso del menú y vitrina.
const Game = preload("res://scripts/game.gd")
const Coins = preload("res://scripts/coins.gd")
const Shop = preload("res://scripts/shop.gd")
const Campaign = preload("res://scripts/campaign.gd")
const ProfileStore = preload("res://scripts/profile_store.gd")
const Achievements = preload("res://scripts/achievements.gd")
const AchievementArt = preload("res://scripts/achievement_art.gd")
const CoinArt = preload("res://scripts/coin_art.gd")
const BossCatalog = preload("res://scripts/boss_catalog.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
const CampaignTests = preload("res://tests/campaign_tests.gd")
const UI = preload("res://tests/interface_tests.gd")
const BossRules = preload("res://scripts/boss_rules.gd")

static func run(scene, check: Callable) -> void:
	var folder := "res://test-results/logros/" + str(Time.get_ticks_usec())
	_test_data(check)
	_test_facts(check)
	_test_store(folder, check)
	_test_migration(folder, check)
	_test_shop(check)
	_test_ui(scene, folder, check)

static func _test_data(check: Callable) -> void:
	check.call(AchievementArt.IDS == Achievements.ids(), "Logros: cada logro tiene su celda en logros-v1.png, en el orden de la vitrina")
	check.call(Achievements.ids().size() == Achievements.DATA.size() and Achievements.DATA.size() == 54, "Logros: 54 logros (30, 12 de sinergias, 10 de maestría y 2 del modo sin fin), todos en algún grupo de la vitrina")
	var locked_by_achievements: Array = Achievements.unlocked_coins(Achievements.DATA.keys())
	locked_by_achievements.sort()
	var locked: Array = Coins.LOCKED.duplicate()
	locked.sort()
	check.call(locked_by_achievements == locked, "Logros: toda moneda bloqueada tiene un logro que la desbloquea, y solo esas")
	check.call(Coins.LOCKED.size() == 48 and ["extra_roll_perm", "extra_hand", "napa", "all_seeing_eye", "icon_debut", "icon_mixed"].all(func(id): return Coins.locked(id)), "Logros: quedan bloqueadas las 2 legendarias viejas, las 7 por nivel, las 5 icónicas, el regalo del vendedor, 13 medallas de logros y 12 de sinergias")
	var shown := {"all_bosses": "bosshunter", "five_fire": "fire_brazier", "five_wood": "wood_quebracho", "sixes_generala": "sixes", "served_generala": "served", "full_notebook": "collection"}
	check.call(shown.keys().all(func(id): return Achievements.unlocks_of(id) == [shown[id]]), "Logros: cada logro desbloquea la medalla que muestra su ícono")
	check.call(Achievements.DATA.keys().filter(func(id): return Achievements.unlocks_of(id).is_empty()) == ["level_3", "level_7", "endless_14", "endless_21", "mastery_all", "skull_7"], "Logros: solo Nivel 3, Nivel 7, los del modo sin fin, Maestro y Siete vidas no desbloquean nada")
	_test_shine(check)

## Brillo de las icónicas (01/12/2026).
static func _shine_of(id: String, shine := true) -> Material:
	var art = CoinArt.new()
	art.coin_id = id
	art.shine = shine
	art.size = Vector2(96, 108)
	art._ready()
	var result: Material = art.material
	art.free()
	return result

static func _test_shine(check: Callable) -> void:
	var old: bool = CoinArt.reduced_motion
	CoinArt.reduced_motion = false
	check.call(["icon_debut", "icon_elements", "icon_materials", "icon_electrician", "icon_mixed"].all(func(id): return _shine_of(id) is ShaderMaterial), "Icónicas: las cinco brillan")
	check.call(_shine_of("napa") == null and _shine_of("full") == null and _shine_of("boost") == null, "Icónicas: las demás medallas y monedas no brillan")
	check.call(_shine_of("icon_debut", false) == null, "Icónicas: en silueta (bloqueada) no brilla")
	CoinArt.reduced_motion = true
	check.call(_shine_of("icon_debut") == null, "Icónicas: con movimiento reducido no brilla")
	CoinArt.reduced_motion = old
	var drawn := CoinArt.medal_rect(Vector2(96, 108))
	var shine: ShaderMaterial = _shine_of("icon_mixed")
	check.call(shine.get_shader_parameter("art_rect") == Vector4(drawn.position.x, drawn.position.y, drawn.size.x, drawn.size.y), "Icónicas: el brillo sigue la grilla de píxeles de la medalla")
	check.call(Coins.PASSIVES.filter(func(id): return Coins.rarity_of(id) in ["legendary", "iconic"]).all(func(id): return Coins.locked(id)), "Logros: ninguna legendaria ni icónica está disponible de entrada")
	check.call(Achievements.unlocks_of("level_5") == ["extra_roll_perm"] and Achievements.unlocks_of("atheist") == ["extra_hand"], "Logros: Tirada permanente con «Nivel 5» y Mano extra con «Ateo»")
	var names := ["Obelisco", "Asado", "Copa del mundo", "Tango", "Mate"]
	check.call(["icon_debut", "icon_elements", "icon_materials", "icon_electrician", "icon_mixed"].map(func(id): return Coins.definition(id).name) == names, "Logros: las icónicas se llaman Obelisco, Asado, Copa del mundo, Tango y Mate")
	for level in range(1, 8):
		check.call(Achievements.level_bosses(level).size() == 3, "Logros: el nivel %d tiene 3 jefes para su legendaria" % level)
	check.call(Achievements.all_boss_ids().size() == 21, "Logros: 21 jefes en total")
	check.call(Achievements.unlock_hint("full_moon", ["l3_gotico"]) == "Vencé a los 3 jefes del nivel 3. (1/3)", "Logros: la ficha de una legendaria bloqueada muestra el progreso")

static func _dice(values: Array, field := "", value := "") -> Array:
	var dice: Array = []
	for id in values.size():
		var die := {"id": id, "value": values[id], "element": "", "material": "basic"}
		if field != "": die[field] = value
		dice.append(die)
	return dice

static func _test_facts(check: Callable) -> void:
	var all5 := [0, 1, 2, 3, 4]
	var fire := Achievements.hand_fact({"rows": [{"category": "Full", "ids": all5}], "served": false}, _dice([2, 2, 3, 3, 3], "element", "fire"), ["Full"])
	check.call(fire.get("five_element", "") == "fire" and Achievements.earned_by(fire, []) == ["five_fire"], "Logros: un full con los 5 dados de fuego da «Cinco de fuego»")
	var poker := Achievements.hand_fact({"rows": [{"category": "Póker", "ids": [0, 1, 2, 3]}, {"category": "Sin combinación", "ids": [4]}], "served": false}, _dice([5, 5, 5, 5, 1], "element", "fire"), ["Póker"])
	check.call(Achievements.earned_by(poker, []).is_empty(), "Logros: los 5 dados tienen que estar en la misma combinación (un póker no alcanza)")
	var mixed := _dice([1, 2, 3, 4, 5], "material", "copper")
	mixed[4].material = "steel"
	check.call(Achievements.earned_by(Achievements.hand_fact({"rows": [{"category": "Escalera", "ids": all5}], "served": false}, mixed, []), []).is_empty(), "Logros: con un dado de otro material no hay logro")
	var wood := Achievements.hand_fact({"rows": [{"category": "Escalera", "ids": all5}], "served": false}, _dice([1, 2, 3, 4, 5], "material", "wood"), [])
	check.call(Achievements.earned_by(wood, []) == ["five_wood"], "Logros: una escalera de 5 dados de madera da «Cinco de madera»")
	var served := Achievements.hand_fact({"rows": [{"category": "Generala", "ids": all5}], "served": true}, _dice([6, 6, 6, 6, 6]), [])
	check.call(Achievements.earned_by(served, []) == ["sixes_generala", "served_generala"], "Logros: generala de seises servida da los dos logros")
	var notebook := Achievements.hand_fact({"rows": [{"category": "Par", "ids": [0, 1]}], "served": false}, _dice([2, 2, 3, 4, 5]), ["Par", "Doble par", "Trío", "Escalera", "Full", "Póker", "Generala"])
	check.call(Achievements.earned_by(notebook, []) == ["full_notebook"], "Logros: anotar las 7 categorías en la partida da «Libreta llena»")
	check.call(Achievements.earned_by({"kind": "level", "level": 5}, []) == ["level_3", "level_5"], "Logros: llegar al nivel 5 da Nivel 3 y Nivel 5")
	var level1 := Achievements.level_bosses(1)
	check.call(Achievements.earned_by({"kind": "boss", "id": level1[2]}, level1.slice(0, 2)).is_empty(), "Logros: dos de tres jefes del nivel no alcanzan")
	check.call(Achievements.earned_by({"kind": "boss", "id": level1[2]}, level1) == ["level_1_bosses"], "Logros: el tercer jefe del nivel 1 da «Nivel 1 completo»")
	check.call(Achievements.earned_by({"kind": "boss", "id": "l7_dios_dados"}, ["l7_dios_dados"]) == ["atheist"], "Logros: vencer a cualquier Dios da «Ateo»")
	check.call(Achievements.earned_by({"kind": "seed", "cup": "classic"}, []) == ["seed_classic"], "Logros: vencer a La Semilla con el vaso actual da su logro (y Obelisco)")
	# La jugada produce los hechos: nivel, mano, jefe vencido.
	var game = Game.new(4401)
	game.begin_campaign(4401)
	check.call(game.progress_facts == [{"kind": "level", "level": 1}], "Logros: al entrar a un nivel la jugada anota el nivel alcanzado")
	game.progress_facts.clear()
	game.begin_level()
	Fixture.set_values(game, [4, 4, 4, 4, 4])
	game.form_group([0, 1, 2, 3, 4])
	game.score_hand()
	check.call(game.progress_facts.size() == 1 and game.progress_facts[0].kind == "hand", "Logros: anotar una mano deja un hecho de mano")
	var boss_game = CampaignTests.advance_model(Campaign.prototype(), 2)
	boss_game.progress_facts.clear()
	boss_game.global_points = {"4": 900}
	Fixture.set_values(boss_game, [4, 4, 4, 4, 4])
	if BossRules.forbidden(boss_game.boss_context(), "Generala"):
		boss_game.form_group([0, 1, 2])
		boss_game.form_group([3, 4])
	else: boss_game.form_group([0, 1, 2, 3, 4])
	boss_game.score_hand()
	check.call(boss_game.is_boss() and boss_game.close_encounter(), "Logros: (preparación) se le gana al jefe del nivel 1")
	var bosses: Array = boss_game.progress_facts.filter(func(fact): return fact.kind == "boss")
	check.call(bosses.size() == 1 and bosses[0].id == boss_game.selected_bosses["0"], "Logros: vencer al jefe del nivel anota cuál fue")
	check.call(not "progress_facts" in boss_game.snapshot(), "Logros: los hechos no se guardan con la jugada")

static func _test_store(folder: String, check: Callable) -> void:
	var store := ProfileStore.new(folder + "/v2")
	store.create(1)
	var level1 := Achievements.level_bosses(1)
	var result: Dictionary = store.record_progress(1, [{"kind": "boss", "id": level1[0]}])
	check.call(result.ok and result.added.is_empty() and store.read(1).data.bosses_defeated == [level1[0]], "Partida v2: un jefe vencido queda anotado en el momento")
	store.record_progress(1, [{"kind": "boss", "id": level1[1]}])
	result = store.record_progress(1, [{"kind": "boss", "id": level1[2]}, {"kind": "level", "level": 2}])
	var data: Dictionary = store.read(1).data
	check.call(result.added == ["level_1_bosses"] and "napa" in data.unlocked_coins and data.unseen == ["level_1_bosses"], "Partida v2: los 3 jefes del nivel 1 (en jugadas distintas) desbloquean Ñapa y dejan el aviso")
	check.call(store.record_progress(1, [{"kind": "boss", "id": level1[0]}]).added.is_empty() and store.read(1).data.bosses_defeated.size() == 3, "Partida v2: repetir un jefe no duplica nada")
	check.call(store.mark_seen(1).ok and store.read(1).data.unseen.is_empty() and "level_1_bosses" in store.read(1).data.achievements, "Partida v2: cerrar el aviso lo vacía y conserva el logro")
	store.record_run(1, {"won": false, "level": 2})
	check.call(store.read(1).data.plays == 1 and "napa" in store.read(1).data.unlocked_coins, "Partida v2: terminar la jugada conserva lo desbloqueado")
	check.call(not store.record_progress(1, [{"kind": "boss", "id": "no_existe"}]).added.size() and store.read(1).data.bosses_defeated.size() == 3, "Partida v2: un jefe desconocido se ignora")
	# Desbloquear todo: irreversible, por ranura, sin logros nuevos.
	store.create(2)
	check.call(store.unlock_everything(2).ok, "Desbloquear todo: se aplica a una ranura")
	var all_data: Dictionary = store.read(2).data
	check.call(all_data.unlock_all and all_data.unlocked_coins.size() == Coins.LOCKED.size(), "Desbloquear todo: todas las bloqueadas quedan disponibles")
	check.call(store.record_progress(2, [{"kind": "level", "level": 7}, {"kind": "boss", "id": "l7_dios_dados"}]).added.is_empty() and store.read(2).data.achievements.is_empty() and store.read(2).data.bosses_defeated.is_empty(), "Desbloquear todo: esa partida ya no suma logros ni jefes")
	store.record_run(2, {"tutorial": true})
	check.call(store.read(2).data.achievements.is_empty() and store.read(2).data.unlock_all, "Desbloquear todo: ni el tutorial da logro y no se puede deshacer")
	check.call(not store.read(1).data.unlock_all, "Desbloquear todo: no toca las otras ranuras")
	check.call("todo desbloqueado" in ProfileStore.summary(store.read(2).data), "Desbloquear todo: el resumen de la ranura lo dice")
	# Validación estricta.
	var bad := ProfileStore.empty_data()
	bad.unseen = ["level_3"]
	check.call(not ProfileStore.valid_data(bad), "Partida v2: un aviso de un logro que no se tiene es inválido")
	bad = ProfileStore.empty_data()
	bad.bosses_defeated = ["tutorial_vendedor"]
	check.call(not ProfileStore.valid_data(bad), "Partida v2: el jefe del tutorial no cuenta como jefe vencido")
	bad = ProfileStore.empty_data()
	bad.unlock_all = 1
	check.call(not ProfileStore.valid_data(bad), "Partida v2: «Desbloquear todo» tiene que ser sí o no")

static func _write_v1(store, slot: int, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(store.directory)
	var body := JSON.stringify(data, "", true)
	var file := FileAccess.open(store.path_of(slot), FileAccess.WRITE)
	file.store_string(JSON.stringify({"format": ProfileStore.FORMAT, "version": 1, "sha256": body.sha256_text(), "data": body}))
	file.close()

static func _test_migration(folder: String, check: Callable) -> void:
	var store := ProfileStore.new(folder + "/v1")
	_write_v1(store, 1, {"plays": 9, "wins": 2, "best_level": 6, "achievements": ["tutorial_completed"], "unlocked_coins": ["vendor_gift"], "seed_finale_seen": true})
	var found: Dictionary = store.read(1)
	check.call(found.ok and found.migrated and found.data.plays == 9 and found.data.wins == 2 and found.data.best_level == 6 and found.data.seed_finale_seen, "Migración v1: conserva jugadas, victorias, nivel más alto y el final visto")
	check.call(found.data.achievements == ["tutorial_completed"] and found.data.unlocked_coins == ["vendor_gift"] and found.data.bosses_defeated.is_empty() and not found.data.unlock_all, "Migración v1: arranca con el set básico (solo el logro del tutorial)")
	var raw := FileAccess.get_file_as_string(store.path_of(1))
	check.call('"version":1' in raw.replace(" ", ""), "Migración v1: leer no reescribe el archivo")
	store.record_run(1, {"won": false, "level": 3})
	raw = FileAccess.get_file_as_string(store.path_of(1))
	check.call('"version":2' in raw.replace(" ", "") and store.read(1).data.plays == 10 and not store.read(1).get("migrated", false), "Migración v1: al guardar se reescribe en v2")
	_write_v1(store, 2, {"plays": 1, "wins": 0, "best_level": 1, "achievements": [], "unlocked_coins": [], "extra": 1})
	var broken: Dictionary = store.read(2)
	check.call(not broken.ok and FileAccess.file_exists(store.path_of(2)), "Migración v1: un archivo v1 con datos raros es inválido y se conserva")
	check.call(not store.mark_seen(2).ok and not store.record_progress(2, [{"kind": "level", "level": 3}]).ok, "Migración v1: un archivo inválido nunca se sobrescribe")

static func _test_shop(check: Callable) -> void:
	var tables: Dictionary = Shop.default_tables()
	var locked_seen := false
	var unlocked_seen := false
	for serial in range(60):
		var plain: Dictionary = Shop.generate("coins", tables, {}, [], 9000 + serial, serial, [], ["vendor_gift"])
		for offer in plain.section.slots:
			if offer.get("effect", {}).get("coin_id", "") in Coins.LOCKED and offer.effect.coin_id != "vendor_gift": locked_seen = true
		var open: Dictionary = Shop.generate("coins", tables, {}, [], 9000 + serial, serial, [], Coins.LOCKED)
		for offer in open.section.slots:
			if Coins.rarity_of(offer.get("effect", {}).get("coin_id", "")) in ["legendary", "iconic"]: unlocked_seen = true
	check.call(not locked_seen, "Tienda: sin desbloquear, no salen legendarias ni icónicas")
	check.call(unlocked_seen, "Tienda: desbloqueadas, las legendarias e icónicas pueden salir")

static func _test_ui(scene, folder: String, check: Callable) -> void:
	scene.detail.hide()
	scene.cancel_navigation()
	var old_store = scene.profile_store
	var old_campaign: bool = scene.campaign_mode
	scene.profile_store = ProfileStore.new(folder + "/ui")
	scene.profiles_enabled = true
	scene.campaign_mode = true
	scene.preferences["last_profile"] = 1
	scene.profile_store.create(1)
	# Registro inmediato desde la mesa.
	scene.start_new_run(4402)
	check.call(scene.profile_slot == 1 and scene.game.progress_facts.is_empty(), "Logros: al dibujar la mesa, los hechos pasan a la partida guardada")
	scene.game.progress_facts.append({"kind": "level", "level": 5})
	scene.render()
	check.call(["level_3", "level_5"].all(func(id): return id in scene.profile_store.read(1).data.achievements) and scene.game.progress_facts.is_empty(), "Logros: llegar al nivel 5 se guarda en el momento, sin terminar la jugada")
	check.call("extra_roll_perm" in scene.profile_store.read(1).data.unlocked_coins and not "extra_roll_perm" in scene.game.unlocked_coins, "Logros: lo desbloqueado no cambia la tienda de la jugada en curso")
	# Jugada con semilla elegida o debug: no suma.
	scene.game.seeded = true
	scene.game.progress_facts.append({"kind": "level", "level": 7})
	scene.render()
	check.call(not "level_7" in scene.profile_store.read(1).data.achievements, "Logros: la jugada con semilla elegida no suma logros")
	scene.game.seeded = false
	scene.game.debug_mode = true
	scene.game.progress_facts.append({"kind": "level", "level": 7})
	scene.render()
	check.call(not "level_7" in scene.profile_store.read(1).data.achievements, "Logros: la jugada debug no suma logros")
	scene.game.debug_mode = false
	# Aviso al volver al menú.
	scene.game.return_to_menu()
	scene.session_started = false
	scene.menu_panel = ""
	scene.render()
	var notice: Node = scene.ui.find_child("UnlockNotice", true, false)
	check.call(notice != null and UI.text_in(notice, "Nivel 3") and UI.text_in(notice, "Tirada permanente"), "Aviso: al volver al menú se muestra lo desbloqueado y la medalla nueva")
	var medals: Array = notice.find_children("NoticeMedal_*", "", true, false)
	check.call(not medals.is_empty() and medals.all(func(medal): return medal.mouse_filter == Control.MOUSE_FILTER_STOP and medal.tooltip_text.contains("\n") and medal.tooltip_text.length() > 20), "Aviso: al pasar el mouse por cada medalla se lee su nombre y lo que hace")
	notice.find_child("NoticeOk", true, false).pressed.emit()
	check.call(scene.ui.find_child("UnlockNotice", true, false) == null and scene.profile_store.read(1).data.unseen.is_empty(), "Aviso: «Seguir» lo cierra y no vuelve a aparecer")
	# Vitrina en Colecciones.
	scene.profile_store.record_progress(1, [{"kind": "boss", "id": "l3_gotico"}])
	scene.profile_store.mark_seen(1)
	scene.open_menu_panel("collections")
	var entry: Button = UI.find_button(scene.ui, "Logros")
	check.call(entry != null, "Vitrina: Colecciones tiene la sección Logros")
	entry.pressed.emit()
	var shelf: Node = scene.ui.find_child("AchievementShelf", true, false)
	check.call(shelf != null and shelf.find_child("Achievement_level_3", true, false) != null and shelf.find_child("Achievement_tutorial_completed", true, false) == null, "Vitrina: la primera página muestra los primeros 30 logros")
	check.call(shelf.earned == ["level_3", "level_5"] and UI.text_in(shelf, "2 / 54 logros"), "Vitrina: cuenta lo conseguido")
	shelf.show_page(2)
	check.call(shelf.find_child("Achievement_tutorial_completed", true, false) != null and shelf.find_child("Achievement_synergy_all", true, false) != null and shelf.find_child("Achievement_skull_7", true, false) != null and UI.text_in(shelf, "página 3 / 3"), "Vitrina: la tercera página trae la última de sinergias, la maestría y el tutorial")
	shelf.show_page(0)
	var gotico: Node = shelf.find_child("Achievement_level_3_bosses", true, false)
	gotico.pressed.emit()
	check.call(UI.text_in(shelf, "Falta (1/3)") and UI.text_in(shelf, "Luna llena"), "Vitrina: un logro de jefes muestra el progreso y la legendaria que desbloquea")
	shelf.close_shelf()
	await_free(shelf)
	var coins = scene.ui.find_child("CoinShelf", true, false)
	if coins == null:
		UI.find_button(scene.ui, "Medallas y monedas").pressed.emit()
		coins = scene.ui.find_child("CoinShelf", true, false)
	check.call(coins != null and coins.is_locked("full_moon") and not coins.is_locked("full"), "Estante: las legendarias bloqueadas se ven en silueta")
	coins.select("full_moon")
	check.call(UI.text_in(coins, "Bloqueada: Vencé a los 3 jefes del nivel 3. (1/3)"), "Estante: la ficha dice qué logro la desbloquea y cuánto falta")
	coins.close_shelf()
	await_free(coins)
	# Desbloquear todo desde el panel de partidas, con doble confirmación.
	scene.open_menu_panel("")
	scene.show_profiles()
	var unlock: Button = scene.profiles_panel.find_child("UnlockAll_1", true, false)
	check.call(unlock != null and not unlock.disabled, "Desbloquear todo: el botón está en cada ranura")
	unlock.pressed.emit()
	check.call(scene.pending_navigation == "unlock1_1" and scene.confirmation.visible, "Desbloquear todo: pide una primera confirmación")
	scene.confirmation.get_ok_button().pressed.emit()
	check.call(scene.pending_navigation == "unlock2_1" and not scene.profile_store.read(1).data.unlock_all, "Desbloquear todo: y una segunda, sin aplicar todavía")
	scene.confirmation.get_ok_button().pressed.emit()
	check.call(scene.profile_store.read(1).data.unlock_all and scene.profiles_panel.find_child("UnlockAll_1", true, false).disabled, "Desbloquear todo: aplicado, el botón queda apagado")
	scene.detail.hide()
	scene.profile_store = old_store
	scene.profiles_enabled = false
	scene.campaign_mode = old_campaign
	scene.preferences["last_profile"] = 0
	scene.game.return_to_menu()
	scene.session_started = false
	scene.menu_panel = ""

static func await_free(node: Node) -> void:
	if is_instance_valid(node) and node.get_parent() != null: node.get_parent().remove_child(node)
