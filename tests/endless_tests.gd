extends RefCounted
## Tema 2 (01/12/2026): seguir jugando después de La Semilla (docs/MODO-SIN-FIN.md). Niveles 8+ que recorren la campaña
## en orden, objetivos que crecen desde el de La Semilla, jefes sin repetir, hechos y récords en la partida guardada,
## guardado de la jugada, recompensas con «Seguir jugando», derrota y la pantalla «Estadísticas».
const Game = preload("res://scripts/game.gd")
const Campaign = preload("res://scripts/campaign.gd")
const BossCatalog = preload("res://scripts/boss_catalog.gd")
const Validator = preload("res://scripts/save_validator.gd")
const Migrations = preload("res://scripts/save_migrations.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const ProfileStore = preload("res://scripts/profile_store.gd")
const Presentation = preload("res://scripts/presentation_state.gd")
const StartMenu = preload("res://scripts/start_menu.gd")
const SaveTests = preload("res://tests/save_tests.gd")
const Semilla = preload("res://tests/la_semilla_tests.gd")
const UI = preload("res://tests/interface_tests.gd")

static func run(scene, check: Callable) -> void:
	_test_data(check)
	_test_flow(check)
	_test_bosses(check)
	_test_facts(check)
	_test_saves(check)
	_test_profile(check)
	_test_ui(scene, check)

## Una jugada con La Semilla ya vencida (fase «won»).
static func after_seed(seed_value: int):
	var game = Semilla.at_guardian_reward(seed_value)
	game.skip_shop()
	Semilla.beat(game)
	return game

## Una jugada en el modo sin fin, ya en el nivel `number` (en «level_intro»).
static func at_level(seed_value: int, number: int):
	var game = after_seed(seed_value)
	game.continue_endless()
	game.leave_shop()
	while game.level_index + 1 < number: clear_level(game)
	return game

## Gana los tres encuentros del nivel en curso sin pasar por la tienda; queda al comienzo del siguiente.
static func clear_level(game) -> void:
	for i in range(3):
		Semilla.beat(game)
		game.skip_shop()

static func _test_data(check: Callable) -> void:
	check.call([8, 9, 14, 15, 21, 22, 29].map(func(n): return Campaign.base_level_of(n)) == [1, 2, 7, 1, 7, 1, 1], "Sin fin: el nivel 8 usa el nivel 1, el 14 el 7 y el 15 vuelve al 1")
	check.call(Campaign.endless_target(1275, 0) == 1275 and Campaign.endless_target(1275, 1) == 1465 and Campaign.endless_target(1275, 2) == 1685 and Campaign.endless_target(1275, 14) == 9020, "Sin fin: objetivos de la tabla (La Semilla × 1,15 por encuentro, redondeado a 5)")
	check.call(Campaign.endless_target(1275, 2, 1.2) == BossCatalog.round5(1275 * pow(1.15, 2) * 1.2), "Sin fin: el jefe multiplica además por su dificultad")
	check.call(Campaign.endless_target(1275, 10000) == Campaign.ENDLESS_TARGET_CAP, "Sin fin: los objetivos tienen tope y no desbordan")
	var game = after_seed(801)
	var seed_target: int = game.target()
	var level := Campaign.endless_level(game.campaign, game.selected_bosses, game.run_seed, 8)
	check.call(level.targets[0] == seed_target and level.environment == game.campaign[0].environment and level.base_level == 1 and level.name == "Nivel 8", "Sin fin: el primer rival del nivel 8 pide lo mismo que La Semilla, con el fondo del nivel 1")
	var ids: Array = level.candidates.map(func(entry): return entry.id)
	check.call(ids == game.campaign[0].candidates.map(func(entry): return entry.id) and level.boss in ids, "Sin fin: el jefe sale de los tres del nivel 1")
	check.call(level == Campaign.endless_level(game.campaign, game.selected_bosses, game.run_seed, 8), "Sin fin: el mismo nivel se arma siempre igual (azar propio por semilla y número)")

static func _test_flow(check: Callable) -> void:
	var game = after_seed(802)
	check.call(game.phase == "won" and not game.endless, "Sin fin: ganarle a La Semilla sigue terminando en victoria")
	check.call(game.continue_endless() and game.endless and game.phase == "shop" and not game.is_seed(), "Sin fin: «Seguir jugando» lleva a la tienda y La Semilla deja de estar en juego")
	check.call(Presentation.finale_stage(game) == "" and game.environment_id() == "cielo", "Sin fin: la tienda de después ya no es la Matrix")
	check.call(not game.continue_endless(), "Sin fin: no se puede seguir dos veces")
	check.call(game.has_next_encounter() and game.leave_shop() and game.level_index == 7 and game.phase == "level_intro", "Sin fin: al salir de la tienda arranca el nivel 8")
	check.call(game.environment_id() == game.campaign[0].environment and game.level_encounters.size() == 3 and game.target() == Campaign.seed_target(Campaign.candidate(game.campaign[6], game.selected_bosses["6"]).target), "Sin fin: nivel 8 con el fondo del día, tres encuentros y el objetivo de La Semilla")
	Semilla.beat(game)
	check.call(game.phase == "reward" and game.has_next_encounter(), "Sin fin: ganar un encuentro nunca termina la jugada")
	var later = at_level(803, 15)
	check.call(later.level_index == 14 and later.environment_id() == later.campaign[0].environment and later.endless_levels.size() == 8, "Sin fin: el nivel 15 vuelve al fondo del nivel 1")
	var at14 = at_level(803, 14)
	check.call(at14.environment_id() == "cielo" and Presentation.profile(at14).level == 6, "Sin fin: el nivel 14 es el cielo y la mesa lo dibuja como el nivel 7")
	var targets: Array = []
	var walker = at_level(804, 8)
	for n in range(3):
		for encounter in walker.level_encounters: targets.append(encounter.target)
		clear_level(walker)
	var growing := true
	for i in range(1, targets.size()):
		if i % 3 != 0 and targets[i] <= targets[i - 1] * 0.95: growing = false
	check.call(targets.size() == 9 and targets[3] > targets[0] and targets[6] > targets[3] and growing, "Sin fin: los objetivos suben de nivel en nivel")
	# Perder termina la jugada.
	var loser = at_level(805, 8)
	loser.begin_level()
	loser.roll()
	loser.score_hand()
	loser.next_hand()
	loser.roll()
	loser.score_hand()
	check.call(loser.phase == "lost" and loser.endless, "Sin fin: se juega hasta perder")

static func _test_bosses(check: Callable) -> void:
	var game = at_level(806, 22)
	var by_level: Dictionary = {}
	for key in game.selected_bosses:
		var row := BossCatalog.entry(game.selected_bosses[key])
		if not by_level.has(row.level): by_level[row.level] = []
		by_level[row.level].append(game.selected_bosses[key])
	var unique := true
	for level in by_level:
		var first_three: Array = by_level[level].slice(0, 3)
		var seen: Array = []
		for id in first_three:
			if id in seen: unique = false
			seen.append(id)
	check.call(unique and by_level[1].size() == 4 and by_level[7].size() == 3, "Sin fin: ningún jefe se repite en la jugada hasta usar los tres de su nivel")
	check.call(game.level_index == 21 and game.selected_bosses["21"] in by_level[1].slice(0, 3), "Sin fin: en el nivel 22 vuelven a habilitarse los tres jefes del nivel 1")

static func _test_facts(check: Callable) -> void:
	var game = after_seed(807)
	game.progress_facts.clear()
	game.continue_endless()
	game.leave_shop()
	var kinds: Array = game.progress_facts.map(func(fact): return fact.kind)
	check.call(kinds == ["endless"] and game.progress_facts[0].level == 8, "Sin fin: entrar a un nivel no da logros de nivel; solo actualiza el récord")
	game.progress_facts.clear()
	game.begin_level()
	game.roll()
	game.score_hand()
	kinds = game.progress_facts.map(func(fact): return fact.kind)
	check.call(kinds == ["hand", "endless"] and game.progress_facts[0].keys() == ["kind", "category"] and game.endless_stats.best_hand == game.last_score.total and game.endless_stats.total == game.last_score.total, "Sin fin: anotar una mano no da logros (solo cuenta el grupo); suma a la mejor mano y al total")
	var boss_game = at_level(807, 8)
	boss_game.progress_facts.clear()
	for i in range(2):
		Semilla.beat(boss_game)
		boss_game.skip_shop()
	Semilla.beat(boss_game)
	check.call(boss_game.progress_facts.any(func(fact): return fact.kind == "boss" and fact.id == boss_game.selected_bosses["7"]) and not boss_game.progress_facts.any(func(fact): return fact.kind in ["level", "seed"] or (fact.kind == "hand" and fact.size() > 2)), "Sin fin: vencer al jefe cuenta como jefe vencido (para las legendarias); nada más")

static func _test_saves(check: Callable) -> void:
	var game = after_seed(808)
	game.continue_endless()
	var restored = SaveTests.roundtrip(game, check)
	check.call(restored != null and restored.endless and restored.phase == "shop", "Sin fin: la tienda de después de La Semilla se puede guardar y continuar")
	game = at_level(809, 9)
	game.begin_level()
	Semilla.beat(game)
	game.continue_after_reward()
	if game.phase == "bonus": game.skip_reward()
	restored = SaveTests.roundtrip(game, check)
	check.call(restored != null and restored.snapshot() == game.snapshot(), "Sin fin: guardar y continuar en el nivel 9 da exactamente lo mismo")
	if restored != null:
		for twin in [restored, game]:
			twin.play_next()
			Semilla.beat(twin)
			twin.skip_shop()
			Semilla.beat(twin)
			twin.skip_shop()
		check.call(restored.snapshot() == game.snapshot() and restored.level_index == 9, "Sin fin: después de continuar, la jugada sigue igual (no se re-sortea nada)")
	var data := SaveTests.payload(at_level(810, 9))
	data.game.endless_levels[0].boss = "l1_payador" if data.game.endless_levels[0].boss != "l1_payador" else "l1_kioskero"
	check.call(Validator.validate(data) != "", "Sin fin: un nivel guardado que no coincide con su sorteo se rechaza")
	data = SaveTests.payload(at_level(811, 8))
	data.game.endless = false
	check.call(Validator.validate(data) != "", "Sin fin: un nivel 8 sin modo sin fin se rechaza")
	data = SaveTests.payload(after_seed(812))
	data.game.endless = true
	check.call(Validator.validate(data) != "", "Sin fin: «won» con modo sin fin se rechaza")
	var old := SaveTests.payload(Game.new(813))
	for key in ["endless", "endless_levels", "endless_stats"]: old.game.erase(key)
	check.call(Migrations.endless_v17(old.game) == "" and Validator.validate(old) == "" and old.game.endless == false, "Sin fin: un guardado v16 carga sin modo sin fin")

static func _test_profile(check: Callable) -> void:
	var store := ProfileStore.new("user://test-results/sin-fin-partidas")
	store.delete(1)
	store.create(1)
	check.call(ProfileStore.endless_records(store.read(1).data) == {"best_hand": 0, "total": 0, "level": 0}, "Sin fin: una partida nueva no tiene récords")
	store.record_progress(1, [{"kind": "endless", "best_hand": 300, "total": 900, "level": 8}])
	store.record_progress(1, [{"kind": "endless", "best_hand": 200, "total": 1500, "level": 8}])
	var data: Dictionary = store.read(1).data
	check.call(ProfileStore.endless_records(data) == {"best_hand": 300, "total": 1500, "level": 8} and data.achievements.is_empty(), "Sin fin: cada récord solo sube, por separado, y no da logros")
	check.call(ProfileStore.valid_data(data) and store.read(1).ok, "Sin fin: los récords se guardan en la partida sin cambiar su versión")
	store.unlock_everything(1)
	store.record_progress(1, [{"kind": "endless", "best_hand": 999, "total": 0, "level": 9}])
	check.call(ProfileStore.endless_records(store.read(1).data).best_hand == 999, "Sin fin: con «Desbloquear todo» los récords se siguen guardando")
	var bad := data.duplicate(true)
	bad[ProfileStore.ENDLESS_KEY] = {"best_hand": -1, "total": 0, "level": 0}
	check.call(not ProfileStore.valid_data(bad), "Sin fin: un récord negativo invalida la partida guardada")
	var lines := StartMenu.stats_lines(store.read(1).data)
	check.call(["Mejor mano", "999"] in lines and ["Nivel", "9"] in lines and ["Total", "1500"] in lines, "Sin fin: «Estadísticas» muestra los récords de después de La Semilla")
	check.call(["Mejor mano", "—"] in StartMenu.stats_lines(ProfileStore.empty_data()), "Sin fin: sin récords, «Estadísticas» muestra «—»")
	store.delete(1)

static func _test_ui(scene, check: Callable) -> void:
	var saved_preferences: Dictionary = scene.preferences.duplicate()
	var saved_profiles: bool = scene.profiles_enabled
	scene.profiles_enabled = false
	scene.preferences.reduced_motion = true
	var winner = after_seed(820)
	scene.game = winner
	scene.session_started = true
	scene.finale_shown = "ending"
	scene.run_recorded = true
	scene.show_credits()
	scene.show_rewards()
	check.call(scene.ui.find_child("KeepPlaying", true, false) != null and scene.ui.find_child("CreditsBack", true, false) != null, "Sin fin: las recompensas ofrecen «Seguir jugando» y «Terminar»")
	check.call(UI.text_in(scene.ui, "Vaso: Barril") and UI.text_in(scene.ui, "Medalla icónica"), "Sin fin: las recompensas muestran el vaso siguiente y la icónica del vaso")
	var keep: Button = scene.ui.find_child("KeepPlaying", true, false)
	if keep != null: keep.pressed.emit()
	check.call(scene.game.endless and scene.game.phase == "shop" and not scene.showing_credits and not scene.showing_rewards and scene.ui.position == Vector2.ZERO, "Sin fin: «Seguir jugando» vuelve a la mesa y abre la tienda")
	check.call(scene.background.finale_stage == "" and scene.ui.get_node_or_null("Credits") == null, "Sin fin: sin Matrix ni créditos al seguir")
	scene.act(scene.game.exit_shop)
	scene.act(scene.game.play_next)
	check.call(scene.game.level_index == 7 and scene.background.environment_id == scene.game.campaign[0].environment, "Sin fin: el nivel 8 se juega sobre el fondo del día")
	# Derrota en el modo sin fin.
	var lost = at_level(821, 8)
	lost.endless_stats.previous = {"best_hand": 0, "total": 0, "level": 0}
	lost.begin_level()
	lost.roll()
	lost.score_hand()
	lost.next_hand()
	lost.roll()
	lost.score_hand()
	scene.game = lost
	scene.run_recorded = true
	scene.render()
	check.call(scene.ui.find_child("EndlessEnd", true, false) != null and UI.text_in(scene.ui, "Nuevo récord") and UI.find_button(scene.ui, "Reintentar misma semilla") == null, "Sin fin: al perder se ve hasta dónde se llegó y los récords nuevos")
	# Perder después de La Semilla no suma otra jugada.
	var store := ProfileStore.new("user://test-results/sin-fin-partidas")
	store.delete(1)
	store.create(1)
	var real_store = scene.profile_store
	var real_runs = scene.run_store
	scene.profile_store = store
	scene.run_store = SaveStore.new("user://test-results/sin-fin-partidas/jugada.json")
	scene.profiles_enabled = true
	scene.profile_slot = 1
	scene.preferences["last_profile"] = 1
	scene.record_finished_run()
	check.call(store.read(1).data.plays == 0, "Sin fin: perder después de La Semilla no suma otra jugada")
	scene.game.progress_facts.append({"kind": "endless", "best_hand": 77, "total": 77, "level": 8})
	scene.flush_progress()
	check.call(ProfileStore.endless_records(store.read(1).data).best_hand == 77, "Sin fin: los récords pasan a la partida guardada")
	# Estadísticas en el menú inicial.
	scene.back_to_start()
	scene.open_menu_panel("stats")
	check.call(scene.ui.find_child("MainMenu", true, false) != null and UI.text_in(scene.ui, "Mejor mano") and UI.text_in(scene.ui, "77"), "Sin fin: «Estadísticas» se abre desde el menú principal")
	scene.open_menu_panel("")
	check.call(UI.find_button(scene.ui, "Estadísticas") != null, "Sin fin: el menú principal tiene «Estadísticas»")
	scene.profiles_enabled = false
	scene.profile_store = real_store
	scene.run_store = real_runs
	scene.profile_slot = 0
	store.delete(1)
	# Debug: saltar al modo sin fin.
	var jumper = Game.new(822)
	jumper.begin_campaign(822)
	check.call(jumper.jump_to_endless() and jumper.endless and jumper.level_index == 7 and Validator.validate(SaveTests.payload(jumper)) == "", "Sin fin: el debug salta al nivel 8 con una jugada coherente")
	check.call(jumper.jump_to_level(2) and not jumper.endless and jumper.endless_levels.is_empty() and Validator.validate(SaveTests.payload(jumper)) == "", "Sin fin: volver a un nivel de la campaña sale del modo sin fin")
	scene.preferences = saved_preferences
	scene.profiles_enabled = saved_profiles
	scene.finale_shown = ""
	scene.finale_anim = ""
	scene.background.finale.stop()
	scene.back_to_start()
