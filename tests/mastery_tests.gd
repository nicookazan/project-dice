extends RefCounted
## Tema 8 (02/12/2026): grupos anotados en la partida guardada, las siete medallas de maestría (a los 50 usos), la
## Calavera (a las 10 derrotas), sus logros y «Estadísticas» en dos hojas.
const Game = preload("res://scripts/game.gd")
const Coins = preload("res://scripts/coins.gd")
const Rules = preload("res://scripts/rules.gd")
const Achievements = preload("res://scripts/achievements.gd")
const ProfileStore = preload("res://scripts/profile_store.gd")
const Validator = preload("res://scripts/save_validator.gd")
const StartMenu = preload("res://scripts/start_menu.gd")
const SkipPerks = preload("res://scripts/skip_perks.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
const SaveTests = preload("res://tests/save_tests.gd")
const Skip = preload("res://tests/skip_tests.gd")
const UI = preload("res://tests/interface_tests.gd")

const LOW = [1, 1, 1, 1, 1]
const STORE_DIR := "user://test-results/maestria-partidas"

static func run(scene, check: Callable) -> void:
	_test_catalog(check)
	_test_profile(check)
	_test_payout(check)
	_test_mirror(check)
	_test_rewards(check)
	_test_skip(check)
	_test_packs(check)
	_test_blank(check)
	_test_skull(check)
	_test_ui(scene, check)

static func _test_catalog(check: Callable) -> void:
	var mastery := ["mastery_pair", "mastery_twopair", "mastery_trio", "mastery_straight", "mastery_full", "mastery_poker", "mastery_generala"]
	check.call(mastery.all(func(id): return Coins.rarity_of(id) == "epic" and Coins.locked(id) and Coins.definition(id).type == "passive"), "Maestría: siete medallas épicas, bloqueadas")
	check.call(Coins.rarity_of("skull") == "rare" and Coins.locked("skull") and not Coins.stackable("skull"), "Calavera: rara, bloqueada y de una sola copia")
	check.call(mastery.all(func(id): return Achievements.unlocker_of(id) == id) and Achievements.unlocker_of("skull") == "losses_10", "Maestría: cada medalla la desbloquea su logro; la Calavera, «Duro de matar»")

static func _store() -> ProfileStore:
	var store := ProfileStore.new(STORE_DIR)
	store.delete(1)
	store.create(1)
	return store

static func _hands(category: String, count: int) -> Array:
	var facts: Array = []
	for i in count: facts.append({"kind": "hand", "category": category})
	return facts

static func _test_profile(check: Callable) -> void:
	var store := _store()
	store.record_progress(1, _hands("Par", 49) + [{"kind": "hand", "category": ""}])
	var data: Dictionary = store.read(1).data
	check.call(data[ProfileStore.USES_KEY] == {"Par": 49} and "mastery_pair" not in data.achievements, "Maestría: 49 pares no alcanzan; «Sin combinación» no cuenta")
	var result: Dictionary = store.record_progress(1, _hands("Par", 1))
	data = store.read(1).data
	check.call("mastery_pair" in result.added and "mastery_pair" in data.unlocked_coins and data[ProfileStore.USES_KEY].Par == 50, "Maestría: el par número 50 da el logro y desbloquea Yunta")
	store.record_progress(1, _hands("Par", 3))
	check.call(store.read(1).data[ProfileStore.USES_KEY].Par == 53 and ProfileStore.valid_data(store.read(1).data), "Maestría: el conteo sigue después de 50 y la partida sigue siendo válida")
	for category in ["Doble par", "Trío", "Escalera", "Full", "Póker"]: store.record_progress(1, _hands(category, 50))
	check.call("mastery_all" not in store.read(1).data.achievements, "Maestro: con seis de siete todavía no")
	result = store.record_progress(1, _hands("Generala", 50))
	data = store.read(1).data
	check.call("mastery_generala" in result.added and "mastery_all" in result.added and "mastery_generala" in data.unlocked_coins, "Maestro: la generala número 50 da su logro (medalla en blanco) y «Maestro» en la misma escritura")
	# Derrotas: 10 partidas perdidas desbloquean la Calavera.
	store = _store()
	for i in 9: store.record_run(1, {"won": false, "level": 1})
	store.record_run(1, {"won": true, "level": 7})
	check.call("losses_10" not in store.read(1).data.achievements, "Calavera: 9 derrotas no alcanzan (las ganadas no cuentan)")
	store.record_run(1, {"won": false, "level": 2})
	data = store.read(1).data
	check.call("losses_10" in data.achievements and "skull" in data.unlocked_coins and "losses_10" in data.unseen, "Calavera: la décima derrota da «Duro de matar» y la desbloquea")
	for i in 6: store.record_progress(1, [{"kind": "skull"}])
	check.call(data.get(ProfileStore.SKULL_KEY, 0) == 0 and store.read(1).data[ProfileStore.SKULL_KEY] == 6 and "skull_7" not in store.read(1).data.achievements, "Siete vidas: seis salvadas no alcanzan")
	store.record_progress(1, [{"kind": "skull"}])
	check.call("skull_7" in store.read(1).data.achievements, "Siete vidas: la séptima salvada da el logro")
	store.record_progress(1, [{"kind": "endless", "best_hand": 10, "total": 10, "level": 14}])
	check.call("endless_14" in store.read(1).data.achievements and "endless_21" not in store.read(1).data.achievements, "Sin fin: llegar al nivel 14 da «Más allá»")
	store.record_progress(1, [{"kind": "endless", "best_hand": 10, "total": 10, "level": 21}])
	check.call("endless_21" in store.read(1).data.achievements, "Sin fin: llegar al nivel 21 da «Sin fin»")
	# Partidas viejas: una con 10 derrotas ya hechas la desbloquea con el próximo registro.
	store = _store()
	var old: Dictionary = store.read(1).data
	store.unlock_everything(1)
	store.record_progress(1, _hands("Full", 50))
	data = store.read(1).data
	check.call(data[ProfileStore.USES_KEY].Full == 50 and "mastery_full" not in data.achievements, "Maestría: con «Desbloquear todo» se cuentan los grupos pero no se suman logros")
	var bad := old.duplicate(true)
	bad[ProfileStore.USES_KEY] = {"Truco": 3}
	check.call(not ProfileStore.valid_data(bad), "Maestría: un grupo desconocido invalida la partida guardada")
	check.call(Achievements.progress_of("mastery_trio", [], [], {"category_uses": {"Trío": 23}}) == {"done": 23, "total": 50} and Achievements.progress_of("losses_10", [], [], {"plays": 20, "wins": 3}) == {"done": 10, "total": 10}, "Maestría: la vitrina muestra el avance (23/50) con los datos de la partida")
	store.delete(1)

static func _test_payout(check: Callable) -> void:
	var plain := Rules.reward(0, 240, 100, 1, 8)
	var ladder := Rules.reward(0, 240, 100, 1, 8, ["mastery_straight"])
	check.call(plain.excess == 3 and ladder.excess == 28, "Escalafón: el exceso paga el doble y sin tope (14 tramos de 10 → $28, en vez de $3)")
	var house := Rules.reward(0, 100, 100, 2, 8, ["mastery_full"])
	check.call(plain.hands == 2 and house.hands == 10, "Casa llena: cada mano sin usar paga $5")

static func _global_amount(score: Dictionary, row_index: int, die_index: int) -> float:
	for entry in score.rows[row_index].die_rows[die_index].point_additions:
		if str(entry.source).begins_with("number:global:"): return entry.amount
	return 0.0

static func _test_mirror(check: Callable) -> void:
	var scores: Array = []
	for coins in [[], ["mastery_twopair"]]:
		var game = Game.new(42)
		game.passives = coins
		Fixture.set_values(game, [4, 4, 1, 2, 3])
		game.global_points = {"4": 3, "1": 2}
		game.form_group([0, 1])
		scores.append(game.preview())
	var plain: Dictionary = scores[0]
	var mirror: Dictionary = scores[1]
	check.call(_global_amount(plain, 0, 0) == 3 and _global_amount(mirror, 0, 0) == 6 and mirror.total > plain.total, "Espejo: las mejoras de número de los dados de la combinación cuentan el doble")
	check.call(plain.rows.size() > 1 and _global_amount(plain, 1, 0) == 2 and _global_amount(mirror, 1, 0) == 2, "Espejo: en los sobrantes no cambia")

static func _test_rewards(check: Callable) -> void:
	var game = Skip.campaign_game(31)
	game.passives = ["mastery_pair"]
	game.play_next()
	game.roll()
	game.points = game.target()
	game.score_hand()
	game.close_encounter()
	if game.phase == "repair": game.resolve_repairs([])
	var choices: Array = game.pending_reward.get("choices", [])
	var keys: Array = choices.map(func(offer): return [offer.kind, offer.effect])
	var unique := true
	for key in keys:
		if keys.count(key) > 1: unique = false
	check.call(choices.size() == 3 and unique, "Yunta: la recompensa del rival trae tres opciones distintas")
	game.continue_after_reward()
	check.call(Validator.validate(SaveTests.payload(game)) == "", "Yunta: la recompensa con tres opciones se puede guardar")
	var plain = Skip.campaign_game(31)
	plain.play_next()
	plain.roll()
	plain.points = plain.target()
	plain.score_hand()
	plain.close_encounter()
	if plain.phase == "repair": plain.resolve_repairs([])
	check.call(plain.pending_reward.get("choices", []).size() == 2 and plain.pending_reward.choices == choices.slice(0, 2), "Yunta: sin ella siguen siendo dos, las mismas")

static func _test_skip(check: Callable) -> void:
	var game = Skip.game_with("cash")
	if game == null:
		check.call(false, "Tercero en discordia: no se encontró una ventaja en plata")
		return
	game.passives = ["mastery_trio"]
	var cash: int = game.cash
	game.skip_encounter()
	check.call(game.claim_cash_perk() and game.phase == "perk" and game.claim_cash_perk() and game.phase == "lobby" and game.cash == cash + SkipPerks.CASH * 2, "Tercero en discordia: la ventaja en plata se cobra dos veces")
	var stickers = Skip.game_with("stickers")
	if stickers == null: return
	stickers.passives = ["mastery_trio"]
	stickers.skip_encounter()
	var first: Array = stickers.pending_sticker_pack.items.duplicate()
	var opened := 0
	while stickers.phase == "perk" and opened < 10:
		opened += 1
		check.call(Validator.validate(SaveTests.payload(stickers)) == "" if opened == 3 else true, "Tercero en discordia: a mitad de la segunda vuelta se puede guardar")
		stickers.choose_sticker(stickers.pending_sticker_pack.items[0])
	check.call(opened == SkipPerks.STICKER_PACKS * 2 and stickers.phase == "lobby", "Tercero en discordia: los paquetes de la ventaja se abren dos veces")
	check.call(not first.is_empty(), "Tercero en discordia: la primera vuelta es la de siempre")

static func _test_packs(check: Callable) -> void:
	var game = Skip.campaign_game(32)
	game.passives = ["mastery_poker"]
	var generator := RandomNumberGenerator.new()
	generator.seed = 5
	var items: Array = game._with_pack_extras(["pair_loose", "trio", "full"], generator)
	check.call(items.size() == 4 and items.slice(0, 3) == ["pair_loose", "trio", "full"] and items.count(items[3]) == 1, "Mazo marcado: el paquete trae un sticker más, distinto de los tres")
	check.call(Validator.pack_items(items, game.sticker_catalog) and not Validator.pack_items(["trio", "trio", "full"], game.sticker_catalog), "Mazo marcado: el guardado acepta cuatro candidatos distintos")
	var stickers = Skip.game_with("stickers")
	if stickers == null: return
	stickers.passives = ["mastery_poker"]
	stickers.skip_encounter()
	check.call(stickers.pending_sticker_pack.items.size() == 4 and Validator.validate(SaveTests.payload(stickers)) == "", "Mazo marcado: también en los paquetes de saltear")

static func _test_blank(check: Callable) -> void:
	var game = Game.new(33)
	game.passives = ["mastery_generala", "flat_mult", "icon_debut"]
	var blank_id: int = game.coin_inventory.equipped[0].instance_id
	check.call(game.blank_choices(blank_id) == ["flat_mult"], "Medalla en blanco: copia entre las otras medallas, sin las icónicas")
	var rng_state: int = game.rng.state
	check.call(game.copy_blank(blank_id) and game.passives == ["flat_mult", "flat_mult", "icon_debut"] and game.coin_inventory.equipped[0].get("copy", false) and game.rng.state == rng_state, "Medalla en blanco: queda convertida en la copia, sin tocar el azar de la jugada")
	check.call(not game.copy_blank(blank_id), "Medalla en blanco: no se copia dos veces")
	check.call(Validator.validate(SaveTests.payload(game)) == "", "Medalla en blanco: dos medallas iguales (una copia) se pueden guardar")
	var forged := SaveTests.payload(game)
	forged.game.coin_inventory.equipped[0].erase("copy")
	forged.game.coin_inventory.equipped[1]["copy"] = false
	check.call(Validator.validate(forged) != "", "Medalla en blanco: dos iguales sin copia se rechazan")
	var twin = Game.new(33)
	twin.passives = ["mastery_generala", "flat_mult", "icon_debut"]
	twin.copy_blank(twin.coin_inventory.equipped[0].instance_id)
	check.call(twin.passives == game.passives, "Medalla en blanco: con la misma semilla copia lo mismo")
	var lonely = Game.new(34)
	lonely.passives = ["mastery_generala", "icon_debut"]
	check.call(lonely.blank_choices(lonely.coin_inventory.equipped[0].instance_id).is_empty() and not lonely.copy_blank(lonely.coin_inventory.equipped[0].instance_id), "Medalla en blanco: sin otra medalla que copiar no hace nada")
	var totals: Array = []
	for coins in [["flat_mult"], ["flat_mult", "flat_mult"]]:
		var scorer = Game.new(42)
		scorer.passives = coins
		Fixture.set_values(scorer, [4, 4, 1, 2, 3])
		scorer.form_group([0, 1])
		totals.append(scorer.preview().total)
	check.call(totals[1] > totals[0], "Medalla en blanco: la copia suma como la original (+1 mult otra vez)")

static func _lose_hand(game) -> void:
	Fixture.set_values(game, LOW)
	game.score_hand()

static func _test_skull(check: Callable) -> void:
	var game = Game.new(35)
	game.passives = ["skull", "flat_mult"]
	game.begin_level()
	_lose_hand(game)
	game.next_hand()
	_lose_hand(game)
	check.call(game.phase == "hand_result" and game.bonus_hands == 1 and game.passives == ["flat_mult"] and game.progress_facts.any(func(fact): return fact.kind == "skull"), "Calavera: al perder se rompe y da una mano más")
	check.call(Validator.validate(SaveTests.payload(game)) == "", "Calavera: la mano de más se puede guardar")
	check.call(game.next_hand() and game.hand == 3, "Calavera: se juega la tercera mano")
	_lose_hand(game)
	check.call(game.phase == "lost", "Calavera: una sola mano: si se pierde otra vez, se pierde")
	var twice = Game.new(36)
	twice.passives = ["skull", "mastery_generala"]
	twice.copy_blank(twice.coin_inventory.equipped[1].instance_id)
	twice.begin_level()
	_lose_hand(twice)
	twice.next_hand()
	_lose_hand(twice)
	var after_first: int = twice.passives.count("skull")
	twice.next_hand()
	_lose_hand(twice)
	check.call(after_first == 1 and twice.phase == "hand_result" and twice.bonus_hands == 2 and twice.passives.count("skull") == 0, "Calavera: con dos, se gasta una por vez y salvan dos veces")

static func _test_ui(scene, check: Callable) -> void:
	var saved_profiles: bool = scene.profiles_enabled
	var store := _store()
	store.record_progress(1, _hands("Par", 50) + _hands("Trío", 12))
	var real_store = scene.profile_store
	scene.profile_store = store
	scene.profiles_enabled = true
	scene.profile_slot = 1
	scene.preferences["last_profile"] = 1
	scene.back_to_start()
	scene.open_menu_panel("stats")
	var general: Node = scene.ui.find_child("MenuNotebook", true, false)
	check.call(general.find_child("Stat_Partidas", true, false) != null and UI.find_button(scene.ui, "Grupos →") != null and UI.find_button(scene.ui, "← Volver") != null, "Estadísticas: la hoja General tiene sus datos, «← Volver» y «Grupos →»")
	var labels := general.find_children("StatLabel", "Label", true, false)
	check.call(not labels.is_empty() and labels.all(func(label): return label.get_theme_font("font") == preload("res://scripts/notebook.gd").BOLD), "Estadísticas: las etiquetas van en negrita")
	var row: Control = general.find_child("Stat_Partidas", true, false)
	var marker: Control = row.get_node("Marker")
	check.call(not marker.visible, "Estadísticas: sin el mouse encima no hay resaltador")
	row.mouse_entered.emit()
	var lit: bool = marker.visible
	row.mouse_exited.emit()
	check.call(lit and not marker.visible, "Estadísticas: el resaltador aparece solo con el mouse encima")
	UI.find_button(scene.ui, "Grupos →").pressed.emit()
	check.call(scene.menu_panel == "stats_groups" and UI.text_in(scene.ui, "50") and UI.text_in(scene.ui, "12/50") and UI.text_in(scene.ui, "0/50") and UI.find_button(scene.ui, "General →") != null, "Estadísticas: la hoja Grupos muestra cada grupo contra 50")
	scene.open_menu_panel("")
	scene.profiles_enabled = saved_profiles
	scene.profile_store = real_store
	scene.profile_slot = 0
	store.delete(1)
	# Recompensa con tres opciones y paquete con cuatro stickers.
	var game = Skip.campaign_game(31)
	game.passives = ["mastery_pair"]
	game.play_next()
	game.roll()
	game.points = game.target()
	game.score_hand()
	game.close_encounter()
	if game.phase == "repair": game.resolve_repairs([])
	game.continue_after_reward()
	scene.game = game
	scene.session_started = true
	scene.render()
	var modal: Control = scene.ui.find_child("RewardChoice", true, false)
	var inside := true
	if modal != null:
		for child in modal.get_children():
			if child is Control and child.name.begins_with("RewardOption"): inside = inside and Rect2(Vector2.ZERO, modal.size).encloses(child.get_rect())
	check.call(modal != null and inside, "Yunta: la ventana muestra las tres opciones adentro")
	var pack = Skip.game_with("stickers")
	if pack != null:
		pack.passives = ["mastery_poker"]
		pack.skip_encounter()
		scene.game = pack
		scene.render()
		var choice: Control = scene.ui.find_child("StickerChoice", true, false)
		var cards := choice.find_children("Sticker_*", "Button", true, false) if choice != null else []
		check.call(cards.size() == 4 and cards.all(func(card): return Rect2(Vector2.ZERO, choice.size).encloses(card.get_rect())), "Mazo marcado: el paquete muestra los cuatro stickers adentro de la ventana")
	var blank = Game.new(37)
	blank.passives = ["mastery_generala", "flat_mult"]
	blank.begin_level()
	scene.game = blank
	scene.render()
	var medal: Button = scene.ui.find_child("EquippedCoin_0", true, false)
	if medal != null: medal.pressed.emit()
	check.call(scene.game.passives == ["flat_mult", "flat_mult"], "Medalla en blanco: el clic en la mesa la convierte en la copia")
	scene.back_to_start()
