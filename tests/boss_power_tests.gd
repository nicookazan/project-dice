extends RefCounted
## Fase D de docs/PLAN-JEFES.md, por familias. Cada poder: solo durante el jefe, previsión = anotación,
## guardado a mitad de mano exacto, otro jefe no hereda el efecto y sorteos reproducibles.
const Boss = preload("res://scripts/boss_rules.gd")
const Game = preload("res://scripts/game.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
const SaveTests = preload("res://tests/save_tests.gd")
const Validator = preload("res://scripts/save_validator.gd")
const BossPanel = preload("res://tests/boss_panel_tests.gd")
const CatalogTests = preload("res://tests/boss_catalog_tests.gd")

static func prepared(id: String, at_boss: bool, values: Array, groups: Array):
	var game = BossPanel.forced_boss(id, at_boss)
	game.sticker_catalog = preload("res://tests/sticker_tests.gd").definitions()
	game.cup.stickers = {"trio": 2}
	Fixture.set_values(game, values)
	for ids in groups: game.form_group(ids)
	return game

static func run(check: Callable) -> void:
	_suspensions(check)
	_forbidden_and_value(check)
	_dice(check)
	_memory_economy_info(check)

static func _suspensions(check: Callable) -> void:
	# 2A Don Cebador: sin termo los stickers no aportan.
	var plain = prepared("l2_chamuyero", true, [3, 3, 3, 5, 2], [[0, 1, 2]])
	var thief = prepared("l2_cebador", true, [3, 3, 3, 5, 2], [[0, 1, 2]])
	var rival = prepared("l2_cebador", false, [3, 3, 3, 5, 2], [[0, 1, 2]])
	check.call(plain.preview().rows[0].has("sticker_effect") and rival.preview().rows[0].has("sticker_effect"), "Boss power Cebador: stickers count in a common rival and under a boss without the power")
	check.call(not thief.preview().rows[0].has("sticker_effect") and thief.preview().total < plain.preview().total, "Boss power Cebador: stolen thermos gives no sticker points")
	var forecast: int = thief.preview().total
	thief.score_hand()
	check.call(thief.last_score.total == forecast, "Boss power Cebador: forecast equals the final score")
	var mid = prepared("l2_cebador", true, [3, 3, 3, 5, 2], [[0, 1, 2]])
	check.call(SaveTests.roundtrip(mid, check).preview().total == mid.preview().total, "Boss power Cebador: saving mid-hand keeps the exact forecast")
	check.call(thief.cup.stickers == {"trio": 2}, "Boss power Cebador: stickers stay on the thermos, only suspended")
	# 3B El Conde Sed: fuego apagado.
	var fire_plain = prepared("l2_chamuyero", true, [5, 5, 5, 2, 3], [[0, 1, 2]])
	var fire_count = prepared("l3_conde", true, [5, 5, 5, 2, 3], [[0, 1, 2]])
	var fire_rival = prepared("l3_conde", false, [5, 5, 5, 2, 3], [[0, 1, 2]])
	for game in [fire_plain, fire_count, fire_rival]:
		game.dice[0].element = "fire"
		game.dice[1].element = "water"
	check.call(fire_rival.preview().rows[0].die_rows[0].element_effect.active and fire_plain.preview().rows[0].die_rows[0].element_effect.active, "Boss power Conde: fire counts outside the power")
	var fire_row: Dictionary = fire_count.preview().rows[0]
	check.call(not fire_row.die_rows[0].has("element_effect") and fire_row.die_rows[1].has("element_effect") and fire_count.preview().total < fire_plain.preview().total, "Boss power Conde: only fire is suspended, water keeps working")
	var fire_forecast: int = fire_count.preview().total
	fire_count.score_hand()
	check.call(fire_count.last_score.total == fire_forecast and fire_count.dice[0].element == "fire", "Boss power Conde: forecast equals score and the element stays on the die")
	# 6B Relojero (reemplazo Ruleta): multiplicador por mano, visible y guardado.
	var spin = prepared("l6_relojero", true, [3, 3, 3, 5, 2], [[0, 1, 2]])
	var fixed: Array = spin.boss_state.roulette.duplicate()
	check.call(fixed.size() == 2 and fixed.all(func(value): return value in [0.5, 1.5]), "Boss power Ruleta: two hand multipliers drawn on entry")
	var main_rng: int = spin.rng.state
	spin._refresh_boss_state()
	check.call(spin.boss_state.roulette == fixed and spin.rng.state == main_rng, "Boss power Ruleta: draw reproducible by seed without touching the main RNG")
	spin.boss_state = {"roulette": [0.5, 1.5]}
	var base = prepared("l2_chamuyero", true, [3, 3, 3, 5, 2], [[0, 1, 2]])
	var reference: float = base.preview().total
	check.call(abs(spin.preview().total - reference * 0.5) <= 1.0, "Boss power Ruleta: hand 1 multiplier x0.5 applies to the whole forecast")
	check.call("×0,5" in Boss.description(spin.boss_rule, spin.boss_state, spin.hand), "Boss power Ruleta: the multiplier is shown before rolling")
	var first_forecast: int = spin.preview().total
	spin.score_hand()
	check.call(spin.last_score.total == first_forecast, "Boss power Ruleta: forecast equals the final score")
	spin.next_hand()
	spin.history = [] # Mide solo la ruleta: se rearma el mismo trío.
	Fixture.set_values(spin, [3, 3, 3, 5, 2])
	spin.form_group([0, 1, 2])
	check.call(abs(spin.preview().total - reference * 1.5) <= 1.0 and "×1,5" in Boss.description(spin.boss_rule, spin.boss_state, spin.hand), "Boss power Ruleta: hand 2 uses its own multiplier")
	var saved = SaveTests.roundtrip(spin, check)
	check.call(saved.boss_state == spin.boss_state and saved.preview().total == spin.preview().total, "Boss power Ruleta: saved mid-boss without redrawing")
	var outside = prepared("l6_relojero", false, [3, 3, 3, 5, 2], [[0, 1, 2]])
	check.call(outside.boss_state.is_empty() and outside.preview().total == reference, "Boss power Ruleta: a common rival has no multiplier")
	var distinct := {}
	for seed_value in range(40):
		distinct[str(Boss.draw_state({"id": "l6_relojero", "name": "x", "kind": "boss_power", "target": "time_stop"}, seed_value, 5, 2, []).roulette)] = true
	check.call(distinct.size() >= 3, "Boss power Ruleta: outcomes vary with the seed")
	check.call(not Boss.valid_state(spin.boss_rule, {"roulette": [0.5, 2.0]}, true) and not Boss.valid_state(spin.boss_rule, {"roulette": [0.5]}, true), "Boss power Ruleta: invalid saved multipliers are rejected")

static func _forbidden_and_value(check: Callable) -> void:
	# 4B Patovica: Par y Doble par prohibidos.
	var club = BossPanel.forced_boss("l4_patovica", true)
	Fixture.set_values(club, [2, 2, 5, 5, 3])
	check.call(not club.form_group([0, 1]) and not club.form_group([0, 1, 2, 3]), "Boss power Patovica: pair and double pair are refused")
	check.call(club.form_group([0, 1, 4]) == false and club.groups.is_empty(), "Boss power Patovica: invalid selections stay invalid")
	Fixture.set_values(club, [4, 4, 4, 5, 3])
	check.call(club.form_group([0, 1, 2]), "Boss power Patovica: a trio is still allowed")
	var rival_club = BossPanel.forced_boss("l4_patovica", false)
	Fixture.set_values(rival_club, [2, 2, 5, 5, 3])
	check.call(rival_club.form_group([0, 1]), "Boss power Patovica: a common rival allows pairs")
	var tampered := SaveTests.payload(club)
	tampered.game.groups.append({"ids": [3, 4], "category": "Par", "locked": false})
	check.call(Validator.validate(tampered) != "", "Boss power Patovica: a saved pair under the boss is rejected")
	check.call(SaveTests.roundtrip(club, check).groups == club.groups, "Boss power Patovica: save keeps the allowed groups")
	# 3C Lobizón: las caras 6 valen 0 de cara, las combinaciones no cambian.
	var wolf = bare("l3_lobizon", true, [6, 6, 6, 2, 3], [[0, 1, 2]])
	var plain = bare("l2_chamuyero", true, [6, 6, 6, 2, 3], [[0, 1, 2]])
	check.call(plain.preview().rows[0].category == "Trío" and wolf.preview().rows[0].category == "Trío", "Boss power Lobizon: combinations do not change")
	check.call(plain.preview().total - wolf.preview().total == 18, "Boss power Lobizon: three sixes lose their 18 face points")
	var wolf_forecast: int = wolf.preview().total
	wolf.score_hand()
	check.call(wolf.last_score.total == wolf_forecast and wolf.last_score.rows[0].die_rows[0].points == 0.0, "Boss power Lobizon: forecast equals the score and shows 0 for a six")
	var wolf_five = bare("l3_lobizon", true, [5, 5, 5, 2, 3], [[0, 1, 2]])
	var plain_five = bare("l2_chamuyero", true, [5, 5, 5, 2, 3], [[0, 1, 2]])
	check.call(wolf_five.preview().total == plain_five.preview().total, "Boss power Lobizon: other faces are untouched")
	# 6A Horizonte: 5 y 6 valen la mitad de cara.
	var horizon = bare("l6_horizonte", true, [5, 6, 1, 2, 3], [])
	var horizon_plain = bare("l2_chamuyero", true, [5, 6, 1, 2, 3], [])
	check.call(horizon_plain.preview().total == 17 and horizon.preview().total == 12, "Boss power Horizonte: a five and a six lose half of their face (2.5 + 3)")
	var horizon_rival = bare("l6_horizonte", false, [5, 6, 1, 2, 3], [])
	check.call(horizon_rival.preview().total == horizon_plain.preview().total, "Boss power Horizonte: common rivals keep full faces")
	var horizon_forecast: int = horizon.preview().total
	horizon.score_hand()
	check.call(horizon.last_score.total == horizon_forecast, "Boss power Horizonte: forecast equals the final score")
	# 2B Chamuyero: prohíbe el segundo grupo más anotado de la partida.
	check.call(Boss.ranked({"Par": 3, "Trío": 5, "Full": 3, "Póker": 0}) == ["Trío", "Full", "Par"], "Boss: categories rank by times scored, ties to the stronger one")
	var talker = counted("l2_chamuyero", {"Trío": 3, "Par": 2, "Full": 1})
	check.call(talker.boss_state == {"locked": "Par"}, "Boss power Chamuyero: the second most scored category is banned on entry")
	Fixture.set_values(talker, [4, 4, 1, 2, 3])
	check.call(not talker.form_group([0, 1]) and "par" in talker.message, "Boss power Chamuyero: the banned category cannot be formed and the player is told why")
	Fixture.set_values(talker, [4, 4, 4, 1, 2])
	check.call(talker.form_group([0, 1, 2]), "Boss power Chamuyero: the most scored category stays available")
	var forecast: int = talker.preview().total
	var reloaded = SaveTests.roundtrip(talker, check)
	check.call(reloaded.boss_state == {"locked": "Par"} and reloaded.preview().total == forecast, "Boss power Chamuyero: the ban survives saving and loading")
	talker.score_hand()
	check.call(talker.last_score.total == forecast and talker.boss_state == {"locked": "Par"} and talker.category_counts.Trío == 4, "Boss power Chamuyero: forecast equals the score and the ban stays fixed while the tally grows")
	check.call(counted("l2_chamuyero", {"Trío": 3}).boss_state == {"locked": ""}, "Boss power Chamuyero: with a single category scored nothing is banned")

## Jefe `id` al que se llega con `counts` como historial de categorías de la partida.
static func counted(id: String, counts: Dictionary):
	var game = BossPanel.forced_boss(id, true)
	game.category_counts = counts.duplicate()
	game._refresh_boss_state()
	return game

static func bare(id: String, at_boss: bool, values: Array, groups: Array):
	var game = prepared(id, at_boss, values, groups)
	game.cup.stickers = {}
	return game

static func _dice(check: Callable) -> void:
	# 1C Rey de las Palomas: la paloma ladrona se lleva un dado al vaso en la primera tirada.
	var scared = BossPanel.forced_boss("l1_palomas", true)
	var marked: int = scared.boss_state.die
	check.call(marked >= 0 and marked <= 4 and scared.boss_marks() == {marked: "scared"}, "Boss power Palomas: one die is marked each hand and shown")
	var rng_before: int = scared.rng.state
	scared.start_hand()
	check.call(scared.boss_state.die == marked and scared.rng.state == rng_before, "Boss power Palomas: the draw is reproducible and never touches the main RNG")
	scared.roll()
	check.call(scared.dice[marked].zone == "cup" and not scared.move_die(marked, "reserve"), "Boss power Palomas: after roll 1 the thief pigeon took the marked die to the cup")
	check.call(SaveTests.roundtrip(scared, check).boss_state == scared.boss_state, "Boss power Palomas: saved mid-hand without redrawing")
	scared.roll()
	check.call(scared.rolls_made == 2 and scared.dice[marked].zone == "reserve", "Boss power Palomas: only the first roll of each hand")
	check.call(scared.dice[marked].zone == "reserve" and scared.move_die(marked, "reserve"), "Boss power Palomas: free to keep after the first roll")
	var other = BossPanel.forced_boss("l1_palomas", false)
	other.roll()
	check.call(other.dice.all(func(die): return die.zone == "reserve"), "Boss power Palomas: a common rival has no restriction")
	scared.score_hand()
	scared.next_hand()
	check.call(scared.boss_state.die == Boss.draw_hand_die(scared.boss_rule, scared.run_seed, scared.level_index, scared.rival, 2), "Boss power Palomas: hand 2 draws its own marked die from the seed")
	# 4A Tahúr: un dado queda fijo en 1.
	var gambler = BossPanel.forced_boss("l4_tahur", true)
	var loaded: int = gambler.boss_state.die
	gambler.roll()
	check.call(gambler.dice[loaded].value == 1 and gambler.dice[loaded].faces[gambler.dice[loaded].face_index] == 1, "Boss power Tahur: the marked die shows 1")
	check.call(not gambler.move_die(loaded, "cup"), "Boss power Tahur: the loaded die cannot be rerolled")
	for die in gambler.dice:
		if die.id != loaded: gambler.move_die(die.id, "cup")
	gambler.roll()
	check.call(gambler.dice[loaded].value == 1 and SaveTests.roundtrip(gambler, check).dice == gambler.dice, "Boss power Tahur: stays at 1 and survives saving")
	# 4C Payaso: tras cada tirada, un dado tirado pasa a su cara opuesta.
	var base = CatalogTests.forced_boss("l4_payaso", false, 950)
	var clown = CatalogTests.forced_boss("l4_payaso", true, 950)
	base.roll()
	clown.roll()
	var changed: Array = []
	for index in range(5):
		if base.dice[index].value != clown.dice[index].value: changed.append(index)
	check.call(changed.size() == 1 and clown.dice[changed[0]].value == 7 - base.dice[changed[0]].value, "Boss power Payaso: exactly one die flips to 7 - x after the roll")
	check.call(base.rng.state == clown.rng.state, "Boss power Payaso: the flip never touches the main RNG")
	check.call(SaveTests.roundtrip(clown, check).dice == clown.dice, "Boss power Payaso: flipped dice save and load exactly")
	# 3A Gótico: el dado más alto de la 1.ª tirada queda en 1.
	var plain = CatalogTests.forced_boss("l3_gotico", false, 951)
	var gothic = CatalogTests.forced_boss("l3_gotico", true, 951)
	plain.roll()
	gothic.roll()
	var top := 0
	for die in plain.dice:
		if die.value > plain.dice[top].value: top = die.id
	var same := true
	for index in range(5):
		if index != top and plain.dice[index].value != gothic.dice[index].value: same = false
	check.call(gothic.dice[top].value == 1 and same, "Boss power Gotico: only the highest die of roll 1 drops to 1")
	gothic.move_die(top, "cup")
	gothic.roll()
	check.call(gothic.dice[top].faces[gothic.dice[top].face_index] == gothic.dice[top].value, "Boss power Gotico: it is rolled normally again afterwards")
	# 5B Farolero: solo se pueden conservar hasta 3 dados.
	var lamp = BossPanel.forced_boss("l5_farolero", true)
	lamp.roll()
	lamp.move_die(0, "cup")
	var rolls_before: int = lamp.rolls_left
	check.call(not lamp.roll() and lamp.rolls_left == rolls_before, "Boss power Farolero: keeping four dice is refused without spending a roll")
	lamp.move_die(1, "cup")
	check.call(lamp.roll() and lamp.rolls_left == rolls_before - 1, "Boss power Farolero: keeping three dice is allowed")
	var lamp_rival = BossPanel.forced_boss("l5_farolero", false)
	lamp_rival.roll()
	lamp_rival.move_die(0, "cup")
	check.call(lamp_rival.roll(), "Boss power Farolero: a common rival allows rerolling a single die")
	# 5A Visitante: un dado abducido no cuenta.
	var alien = BossPanel.bare_boss("l5_visitante", [3, 3, 3, 5, 2])
	var taken: int = alien.boss_state.die
	check.call(alien.boss_marks() == {taken: "abducted"} and not alien.move_die(taken, "cup"), "Boss power Visitante: the abducted die is marked and cannot be moved")
	var visible_total := 0
	for die in alien.dice:
		if die.id != taken: visible_total += die.value
	check.call(alien.preview().total == visible_total, "Boss power Visitante: four dice count, the abducted one adds nothing")
	var grouped: Array = []
	for index in range(5):
		if index != taken: grouped.append(index)
	check.call(not alien.form_group([taken, (taken + 1) % 5]), "Boss power Visitante: the abducted die cannot join a group")
	var tampered := SaveTests.payload(alien)
	tampered.game.groups = [{"ids": [taken, (taken + 1) % 5], "category": "Par", "locked": false}]
	check.call(Validator.validate(tampered) != "", "Boss power Visitante: a saved group with the abducted die is rejected")
	var forecast: int = alien.preview().total
	alien.score_hand()
	check.call(alien.last_score.total == forecast and SaveTests.roundtrip(BossPanel.bare_boss("l5_visitante", [3, 3, 3, 5, 2]), check) != null, "Boss power Visitante: forecast equals the final score")

static func _memory_economy_info(check: Callable) -> void:
	# 5C La Sonda: prohíbe el grupo más anotado de la partida, en todas las manos.
	var computer = counted("l5_computadora", {"Trío": 3, "Par": 2})
	check.call(computer.boss_state == {"locked": "Trío"}, "Boss power Computadora: the most scored category is banned on entry")
	Fixture.set_values(computer, [4, 4, 4, 1, 1])
	check.call(not computer.form_group([0, 1, 2]) and "trío" in computer.message and computer.form_group([3, 4]), "Boss power Computadora: the trio is blocked from hand 1, other categories are not")
	var reloaded = SaveTests.roundtrip(computer, check)
	check.call(reloaded.boss_state == {"locked": "Trío"}, "Boss power Computadora: the block survives saving and loading")
	var tampered := SaveTests.payload(computer)
	tampered.game.groups = [{"ids": [0, 1, 2], "category": "Trío", "locked": false}]
	check.call(Validator.validate(tampered) != "", "Boss power Computadora: a saved blocked group is rejected")
	computer.score_hand()
	computer.next_hand()
	Fixture.set_values(computer, [4, 4, 4, 1, 2])
	check.call(not computer.form_group([0, 1, 2]), "Boss power Computadora: the block also holds in hand 2")
	check.call(counted("l5_computadora", {}).boss_state == {"locked": ""}, "Boss power Computadora: with nothing scored nothing is banned")
	check.call("Prohibido: Trío" in Boss.description(computer.boss_rule, computer.boss_state, computer.hand), "Boss power Computadora: the banned category is announced")
	# La cuenta de la partida sale de lo anotado.
	var tally = Game.new(77)
	Fixture.set_values(tally, [3, 3, 3, 5, 2])
	tally.form_group([0, 1, 2])
	tally.score_hand()
	check.call(tally.category_counts == {"Trío": 1}, "Boss: scoring a group adds it to the run tally, loose dice do not")
	# 1A Kioskero: cada anotación cuesta $2, sin dejar saldo negativo por el cobro.
	var kiosk = prepared("l1_kioskero", true, [3, 3, 3, 5, 2], [[0, 1, 2]])
	kiosk.cash = 10
	kiosk.score_hand()
	check.call(kiosk.cash == 8 and kiosk.boss_state == {"tax": 2} and "Impuesto al kiosco" in kiosk.message, "Boss power Kioskero: a scoring charges $2 and warns")
	kiosk.next_hand()
	Fixture.set_values(kiosk, [3, 3, 3, 5, 2])
	kiosk.form_group([0, 1, 2])
	kiosk.cash = 1
	kiosk.score_hand()
	check.call(kiosk.cash == 0 and kiosk.boss_state == {"tax": 3}, "Boss power Kioskero: only what the player has is charged")
	var broke = prepared("l1_kioskero", true, [3, 3, 3, 5, 2], [[0, 1, 2]])
	broke.cash = -5
	broke.score_hand()
	check.call(broke.cash == -5 and broke.boss_state == {"tax": 0}, "Boss power Kioskero: debt is never deepened by the tax")
	var rival = prepared("l1_kioskero", false, [3, 3, 3, 5, 2], [[0, 1, 2]])
	rival.cash = 10
	rival.score_hand()
	check.call(rival.cash == 10, "Boss power Kioskero: a common rival charges nothing")
	check.call(SaveTests.roundtrip(prepared("l1_kioskero", true, [3, 3, 3, 5, 2], [[0, 1, 2]]), check) != null, "Boss power Kioskero: saved mid-hand")
	# 6C Durmiente: la previsión se oculta; la anotación no cambia.
	var sleeper = prepared("l6_durmiente", true, [3, 3, 3, 5, 2], [[0, 1, 2]])
	var visible = prepared("l6_relojero", false, [3, 3, 3, 5, 2], [[0, 1, 2]])
	check.call(Boss.forecast_hidden(sleeper.boss_context()) and not Boss.forecast_hidden(visible.boss_context()), "Boss power Durmiente: the forecast is hidden only under the boss")
	check.call(sleeper.preview().total == visible.preview().total, "Boss power Durmiente: the calculation itself does not change")
	var sleeper_total: int = sleeper.preview().total
	sleeper.score_hand()
	check.call(sleeper.last_score.total == sleeper_total, "Boss power Durmiente: scoring reveals the same total the hidden forecast had")
