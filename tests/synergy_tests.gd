extends RefCounted
## Tema 7 (01/12/2026): sinergias material × elemento, oro nuevo, medallas y logros de sinergias, tienda después del
## jefe con elementos y animaciones. Contrato en docs/SINERGIAS.md.
const Game = preload("res://scripts/game.gd")
const Rules = preload("res://scripts/rules.gd")
const Synergies = preload("res://scripts/synergies.gd")
const Materials = preload("res://scripts/materials.gd")
const Coins = preload("res://scripts/coins.gd")
const CoinArt = preload("res://scripts/coin_art.gd")
const AchievementArt = preload("res://scripts/achievement_art.gd")
const Achievements = preload("res://scripts/achievements.gd")
const ProfileStore = preload("res://scripts/profile_store.gd")
const Validator = preload("res://scripts/save_validator.gd")
const SaveTests = preload("res://tests/save_tests.gd")
const SynergyFx = preload("res://scripts/synergy_fx.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
const ValidationProfile = preload("res://scripts/validation_profile.gd")

static func run(scene, check: Callable) -> void:
	_test_data(check)
	_test_same(check)
	_test_pairs(check)
	_test_medals(check)
	_test_rolls(check)
	_test_gold(check)
	_test_achievements(check)
	_test_shop(check)
	_test_game_flow(check)
	_test_fx(scene, check)

# ---------------------------------------------------------------- ayudas

## Dados con valores, material y elemento: specs = [[valor, material, elemento], ...].
static func dice_of(specs: Array) -> Array:
	var dice := Fixture.dice_with_values(specs.map(func(spec): return spec[0]))
	for i in specs.size():
		dice[i].material = specs[i][1] if specs[i][1] != "" else "basic"
		dice[i].element = specs[i][2]
	return dice

static func score(dice: Array, ids: Array, category: String, passives: Array = [], boss := {}) -> Dictionary:
	return Rules.score(dice, [Fixture.group(ids, category)], passives, [], false, {}, {}, {}, boss)

## Suma de los aportes de una fuente (puntos propios y multiplicador) en la combinación.
static func amount(result: Dictionary, prefix: String, kind := "points") -> float:
	var total := 0.0
	for row in result.rows:
		if kind == "points":
			for die in row.get("die_rows", []):
				for entry in die.point_additions:
					if str(entry.source).begins_with(prefix): total += entry.amount
		else:
			for entry in row.get("multiplier_additions", []):
				if str(entry.source).begins_with(prefix): total += entry.amount
	return total

static func active_ids(result: Dictionary) -> Array:
	var ids: Array = []
	for row in result.rows:
		for entry in row.get("synergies", []): if entry.id not in ids: ids.append(entry.id)
	return ids

# ---------------------------------------------------------------- datos

static func _test_data(check: Callable) -> void:
	check.call(Synergies.ids().size() == 20, "Sinergias: son 20")
	var pairs: Dictionary = {}
	for id in Synergies.ids(): pairs[Synergies.material_of(id) + ":" + Synergies.element_of(id)] = id
	check.call(pairs.size() == 20 and Synergies.MATERIALS.all(func(m): return Synergies.ELEMENTS.all(func(e): return pairs.has(m + ":" + e))), "Sinergias: una por cada par material × elemento (4 × 5)")
	check.call(Synergies.ids().filter(func(id): return Synergies.kind_of(id) == "same").size() == 12 and Synergies.ids().filter(func(id): return Synergies.kind_of(id) == "pair").size() == 8, "Sinergias: 12 de mismo dado y 8 entre dados")
	check.call(Synergies.ids().all(func(id): return Synergies.text_of(id) != "" and Synergies.name_of(id) != id), "Sinergias: todas tienen nombre y texto")
	check.call(Materials.base_of("gold") == "gold" and Materials.steel_points({"material": "gold", "encounter_effects": {"steel_points": 9.0}}) == 0.0, "Oro: tiene base propia y ya no acumula puntos de hierro")

# ---------------------------------------------------------------- mismo dado

static func _test_same(check: Callable) -> void:
	# Forja: hierro + fuego con 6 de hierro; el fuego se activa con el 5 y duplica el hierro.
	var dice := dice_of([[5, "steel", "fire"], [5, "", ""], [2, "", ""], [3, "", ""], [1, "", ""]])
	dice[0].encounter_effects["steel_points"] = 6.0
	var with_fire := score(dice, [0, 1], "Par")
	check.call(amount(with_fire, "synergy:forge:0") == 6.0 and "forge" in active_ids(with_fire), "Forja: con el fuego activo el hierro cuenta el doble (+6 sobre 6)")
	dice[0].value = 2
	dice[1].value = 2
	dice[2].value = 5
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:forge") == 0.0, "Forja: sin el fuego activo (muestra 2) no duplica")
	check.call(Rules.score(dice, [], [], [], false).rows.all(func(row): return not row.has("synergies")), "Sinergias: los sobrantes no activan ninguna")
	# Electroimán: hierro + electricidad; un 3 igual (+3 normal) y un cobre de otro número (+3 de la sinergia).
	dice = dice_of([[3, "steel", "electricity"], [3, "", ""], [5, "copper", ""], [5, "", ""], [1, "", ""]])
	var magnet := score(dice, [0, 1, 2, 3], "Doble par")
	check.call(amount(magnet, "element:electricity:0") == 3.0 and amount(magnet, "synergy:electromagnet:0") == 3.0, "Electroimán: el cobre de otro número cuenta como coincidencia (+3)")
	# Contacto: oro + electricidad, una coincidencia: +5 en vez de +3.
	dice = dice_of([[4, "gold", "electricity"], [4, "", ""], [1, "", ""], [2, "", ""], [6, "", ""]])
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:contact:0") == 2.0, "Contacto: cada coincidencia de la electricidad vale +5 (+2 de la sinergia)")
	# Conductor: cobre + electricidad, una coincidencia: +0,5 mult.
	dice = dice_of([[4, "copper", "electricity"], [4, "", ""], [1, "", ""], [2, "", ""], [6, "", ""]])
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:conductor:0", "mult") == 0.5, "Conductor: +0,5 mult por coincidencia")
	# Pátina: cobre + agua con un 2: el agua se activa y suma +0,5 mult.
	dice = dice_of([[2, "copper", "water"], [2, "", ""], [1, "", ""], [5, "", ""], [6, "", ""]])
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:patina:0", "mult") == 0.5, "Pátina: con el agua activa, +0,5 mult")
	# Leña: madera + fuego que recuerda 7: el fuego activo la duplica.
	dice = dice_of([[5, "wood", "fire"], [5, "", ""], [1, "", ""], [2, "", ""], [3, "", ""]])
	dice[0].hand_effects = {"wood_points": 7.0}
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:firewood:0") == 7.0, "Leña: con el fuego activo la madera cuenta el doble")
	# Barrilete: madera + viento que recuerda dos números: +0,5 mult.
	dice = dice_of([[5, "wood", "wind"], [5, "", ""], [1, "", ""], [2, "", ""], [3, "", ""]])
	dice[0].hand_effects = {"wood_points": 7.0, "wood_count": 2, "wood_mem_3": 1, "wood_mem_4": 1}
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:kite:0", "mult") == 0.5, "Barrilete: +0,25 mult por número recordado")
	# Jefe: si apaga el elemento, la sinergia no está.
	dice = dice_of([[5, "steel", "fire"], [5, "", ""], [2, "", ""], [3, "", ""], [1, "", ""]])
	dice[0].encounter_effects["steel_points"] = 6.0
	var boss := {"id": "test", "name": "Prueba", "kind": "suspend_element", "target": "fire"}
	check.call(active_ids(score(dice, [0, 1], "Par", [], boss)).is_empty(), "Sinergias: un jefe que apaga el elemento apaga la sinergia")

# ---------------------------------------------------------------- entre dados

static func _test_pairs(check: Callable) -> void:
	# Temple: dos dados de hierro con agua, 3 de hierro cada uno: cada uno suma +3 más.
	var dice := dice_of([[2, "steel", "water"], [2, "steel", "water"], [5, "", ""], [6, "", ""], [1, "", ""]])
	dice[0].encounter_effects["steel_points"] = 3.0
	dice[1].encounter_effects["steel_points"] = 3.0
	var temper := score(dice, [0, 1], "Par")
	check.call(amount(temper, "synergy:temper") == 6.0 and "temper" in active_ids(temper), "Temple: dos dados iguales, el hierro de cada uno cuenta el doble")
	dice[1].element = "fire"
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:temper") == 0.0, "Temple: con un solo dado de hierro con agua no se activa")
	check.call(amount(score(dice, [0, 1], "Par", ["syn_forge"]), "synergy:temper") == 3.0, "Fragua: deja activar Temple con un solo dado")
	dice[1].element = "water"
	dice[1].value = 1
	check.call(amount(score(dice, [0, 4], "Par"), "synergy:temper") == 0.0, "Entre dados: el otro dado en los sobrantes no cuenta")
	# Veta: hierro 3 y tierra 4 en cada uno: +7 cada uno.
	dice = dice_of([[6, "steel", "earth"], [6, "steel", "earth"], [5, "", ""], [2, "", ""], [1, "", ""]])
	for i in 2:
		dice[i].encounter_effects["steel_points"] = 3.0
		dice[i].hand_effects = {"earth_points": 4.0}
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:vein") == 14.0, "Veta: el hierro y la tierra de cada dado cuentan el doble")
	# Soldadura: dos cobres con fuego que muestran 2: el fuego igual se activa (+5) y +1 mult cada uno.
	dice = dice_of([[2, "copper", "fire"], [2, "copper", "fire"], [5, "", ""], [6, "", ""], [1, "", ""]])
	var solder := score(dice, [0, 1], "Par")
	check.call(amount(solder, "element:fire") == 10.0 and amount(solder, "synergy:solder", "mult") == 2.0, "Soldadura: el fuego se activa con cualquier número y suma +1 mult por dado")
	# Descarga a tierra: +1 mult de cobre acumulado en cada uno: +10 puntos cada uno.
	dice = dice_of([[3, "copper", "earth"], [3, "copper", "earth"], [5, "", ""], [6, "", ""], [1, "", ""]])
	for i in 2: dice[i].encounter_effects["copper_multiplier"] = 1.0
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:grounding") == 20.0, "Descarga a tierra: +10 puntos por cada +1 mult de cobre")
	# Riego: maderas que recuerdan 4 y 6 comparten memoria.
	dice = dice_of([[3, "wood", "water"], [3, "wood", "water"], [5, "", ""], [6, "", ""], [1, "", ""]])
	dice[0].hand_effects = {"wood_points": 4.0, "wood_count": 1, "wood_mem_4": 1}
	dice[1].hand_effects = {"wood_points": 6.0, "wood_count": 1, "wood_mem_6": 1}
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:irrigation:0") == 6.0 and amount(score(dice, [0, 1], "Par"), "synergy:irrigation:1") == 4.0, "Riego: cada madera suma lo que recuerda la otra")
	# Rayo: dos maderas con electricidad que muestran 4; una recuerda un 4: coincidencia de más (+3) y el doble.
	dice = dice_of([[4, "wood", "electricity"], [4, "wood", "electricity"], [5, "", ""], [6, "", ""], [1, "", ""]])
	dice[0].hand_effects = {"wood_points": 4.0, "wood_count": 1, "wood_mem_4": 1}
	# Cada dado: 1 coincidencia normal + 1 recordada = 2; +3 por la recordada y +6 por el doble.
	check.call(amount(score(dice, [0, 1], "Par"), "synergy:lightning:0") == 9.0, "Rayo: lo recordado cuenta como coincidencia y la electricidad cuenta el doble")

# ---------------------------------------------------------------- medallas

static func _test_medals(check: Callable) -> void:
	var ids := ["syn_affinity", "syn_forge", "syn_cable", "syn_goldsmith", "syn_carpenter", "syn_stove", "syn_cistern", "syn_rod", "syn_furrow", "syn_whirl", "syn_chain", "syn_alchemist"]
	check.call(ids.all(func(id): return id in Coins.PASSIVES and Coins.locked(id) and Achievements.unlocker_of(id) != "" and id in CoinArt.MEDAL_IDS), "Medallas de sinergia: 12, bloqueadas, cada una con su logro y su arte")
	var codes: Array = ids.map(func(id): return Coins.DATA[id].code)
	check.call(codes == ["C88", "C89", "C90", "C91", "C92", "C93", "C94", "C95", "C96", "C97", "C98", "C99"], "Medallas de sinergia: códigos C88–C99")
	# Doble efecto (7.15): Herrería (+4 por dado de hierro) en un dado con Forja activa cuenta +8.
	var dice := dice_of([[5, "steel", "fire"], [5, "steel", ""], [2, "", ""], [3, "", ""], [1, "", ""]])
	var forged := score(dice, [0, 1], "Par", ["iron_forge"])
	var on_zero := 0.0
	var on_one := 0.0
	for entry in forged.rows[0].die_rows[0].point_additions: if entry.source == "coin:iron_forge": on_zero += entry.amount
	for entry in forged.rows[0].die_rows[1].point_additions: if entry.source == "coin:iron_forge": on_one += entry.amount
	check.call(on_zero == 8.0 and on_one == 4.0, "Medalla y sinergia sobre lo mismo: la sinergia duplica el efecto de la medalla en ese dado")
	# Afinidad, Alquimista y Reacción en cadena cuentan las sinergias de la combinación.
	dice = dice_of([[4, "steel", "fire"], [4, "copper", "electricity"], [4, "wood", "wind"], [2, "", ""], [1, "", ""]])
	var three := score(dice, [0, 1, 2], "Trío", ["syn_affinity", "syn_alchemist", "syn_chain"])
	var row: Dictionary = three.rows[0]
	var affinity: float = row.coin_points.filter(func(entry): return entry.source == "coin:syn_affinity").reduce(func(sum, entry): return sum + entry.amount, 0.0)
	check.call(active_ids(three).size() == 3 and affinity == 9.0, "Afinidad: +3 puntos por sinergia activa (3 → +9)")
	check.call(amount(three, "coin:syn_alchemist", "mult") == 3.0, "Alquimista: +1 mult por sinergia activa")
	check.call(row.multiplier_factors.any(func(entry): return entry.source == "coin:syn_chain" and entry.amount == 1.5), "Reacción en cadena: con 3 sinergias, ×1,5 mult")
	# Fogón: el fuego de un dado con sinergia de fuego se activa con un 2.
	dice = dice_of([[2, "steel", "fire"], [2, "", ""], [5, "", ""], [6, "", ""], [1, "", ""]])
	check.call(amount(score(dice, [0, 1], "Par", ["syn_stove"]), "element:fire:0") == 5.0 and amount(score(dice, [0, 1], "Par"), "element:fire:0") == 0.0, "Fogón: en un dado con sinergia de fuego, el fuego vale con cualquier número")
	# Pararrayos: una coincidencia de más.
	dice = dice_of([[4, "copper", "electricity"], [4, "", ""], [1, "", ""], [2, "", ""], [6, "", ""]])
	check.call(amount(score(dice, [0, 1], "Par", ["syn_rod"]), "coin:syn_rod") == 3.0, "Pararrayos: la electricidad con sinergia cuenta una coincidencia de más")
	# Surco: la pareja de tierra se completa con un dado sobrante.
	dice = dice_of([[3, "steel", "earth"], [3, "", ""], [5, "steel", "earth"], [6, "", ""], [1, "", ""]])
	for i in [0, 2]: dice[i].encounter_effects["steel_points"] = 3.0
	check.call("vein" in active_ids(score(dice, [0, 1], "Par", ["syn_furrow"])) and not "vein" in active_ids(score(dice, [0, 1], "Par")), "Surco: la pareja de tierra cuenta un dado de los sobrantes")

# ---------------------------------------------------------------- partes de tirada

static func reroll(game, rolled: Array, kept: Array) -> void:
	game._after_roll({"type": Game.REROLL, "payload": {"rolled_ids": rolled, "kept_ids": kept}})

static func _test_rolls(check: Callable) -> void:
	var game := Game.new(77)
	Fixture.set_values(game, [5, 5, 2, 3, 1])
	game.dice[0].material = "steel"
	game.dice[0].element = "wind"
	game.dice[0].encounter_effects["steel_points"] = 6.0
	game.dice[1].material = "steel"
	game.dice[1].encounter_effects["steel_points"] = 6.0
	reroll(game, [0, 1], [2, 3, 4])
	check.call(Materials.steel_points(game.dice[0]) == 6.0 and Materials.steel_points(game.dice[1]) == 0.0, "Veleta: relanzar el dado no borra su hierro (el de un hierro común sí)")
	game.dice[2].material = "wood"
	game.dice[2].element = "earth"
	game.dice[3].material = "wood"
	reroll(game, [4], [0, 1, 2, 3])
	check.call(Materials.wood_points(game.dice[2]) == 2.0 and Materials.wood_points(game.dice[3]) == 0.0, "Raíz: la madera conservada recuerda su número")
	game.dice[4].material = "gold"
	game.dice[4].element = "wind"
	var cash: int = game.cash
	for i in 5: reroll(game, [4], [0, 1, 2, 3])
	check.call(game.cash - cash == 3 and int(game.dice[4].encounter_effects.gold_dust) == 3, "Polvo de oro: +$1 por relanzamiento propio, como mucho $3 por encuentro")
	# Temple: con la pareja en la mesa, relanzar no borra el hierro.
	var temper := Game.new(78)
	Fixture.set_values(temper, [2, 2, 5, 6, 1])
	for i in 2:
		temper.dice[i].material = "steel"
		temper.dice[i].element = "water"
		temper.dice[i].encounter_effects["steel_points"] = 3.0
	reroll(temper, [0], [1, 2, 3, 4])
	check.call(Materials.steel_points(temper.dice[0]) == 3.0, "Temple: con la pareja en la mesa, relanzar no borra el hierro")
	# Turbina: el viento del cobre con viento pasa a la mano siguiente.
	var turbine := Game.new(79)
	Fixture.set_values(turbine, [2, 2, 5, 6, 1])
	turbine.dice[0].material = "copper"
	turbine.dice[0].element = "wind"
	turbine.dice[0].hand_effects = {"wind_multiplier": 1.5}
	turbine.dice[1].element = "wind"
	turbine.dice[1].hand_effects = {"wind_multiplier": 1.0}
	turbine.hand = 2
	turbine.start_hand()
	check.call(float(turbine.dice[0].hand_effects.get("wind_multiplier", 0.0)) == 1.5 and not turbine.dice[1].hand_effects.has("wind_multiplier"), "Turbina: el viento del dado dura el encuentro (el de un viento común se borra)")
	# Remolino: el viento de un dado con sinergia de viento gana el doble.
	var whirl := Game.new(80)
	Fixture.set_values(whirl, [2, 2, 5, 6, 1])
	whirl.dice[0].material = "copper"
	whirl.dice[0].element = "wind"
	whirl.coin_inventory.equipped.append(Coins.instance("syn_whirl", 1))
	reroll(whirl, [0], [1, 2, 3, 4])
	check.call(float(whirl.dice[0].hand_effects.get("wind_multiplier", 0.0)) == 1.0, "Remolino: el viento con sinergia gana +1 por relanzamiento")
	check.call(Materials.wood_count({"material": "wood", "hand_effects": {"wood_count": 2}}) == 2, "Madera: lleva la cuenta de lo que recuerda")

# ---------------------------------------------------------------- oro

static func _gold_game(specs: Array, seed_value: int):
	var game = Fixture.RepeatGame.new(seed_value)
	ValidationProfile.apply(game)
	var values: Array = specs.map(func(spec): return spec[0])
	Fixture.set_values(game, values)
	for i in specs.size():
		game.dice[i].material = specs[i][1] if specs[i][1] != "" else "basic"
		game.dice[i].element = specs[i][2]
	return game

static func _test_gold(check: Callable) -> void:
	var game = _gold_game([[6, "gold", ""], [6, "gold", ""], [6, "", ""], [6, "", ""], [2, "gold", ""]], 41)
	game.form_group([0, 1, 2, 3])
	game.score_hand()
	game.points = maxi(game.points, game.target())
	check.call(game.close_encounter() and int(game.payout.get("gold", 0)) == 6, "Oro: +$3 por cada dado de oro de la combinación ganadora (el sobrante no cobra)")
	game = _gold_game([[5, "gold", "fire"], [5, "", ""], [6, "", ""], [2, "", ""], [1, "", ""]], 42)
	game.form_group([0, 1])
	game.score_hand()
	game.points = maxi(game.points, game.target())
	game.close_encounter()
	check.call(int(game.payout.get("gold", 0)) == 6, "Crisol: con el fuego activo en la mano ganadora, el oro paga el doble")
	game = _gold_game([[3, "gold", "earth"], [3, "gold", "earth"], [6, "", ""], [2, "", ""], [1, "", ""]], 43)
	var before: int = game.cash
	game.form_group([0, 1])
	game.score_hand()
	check.call(game.cash - before == 6 and int(game.history[-1].gold_on_win) == 0, "Yacimiento: el oro paga en la misma mano anotada")
	game = _gold_game([[3, "gold", "water"], [3, "gold", "water"], [6, "", ""], [2, "", ""], [1, "", ""]], 44)
	game.form_group([0, 1])
	game.score_hand()
	check.call(int(game.history[-1].gold_on_win) == 12, "Batea: cada oro de la pareja paga +$6 en la mano ganadora")
	# Fiebre del oro cuenta doble en un dado de oro con sinergia activa.
	game = _gold_game([[5, "gold", "fire"], [5, "gold", ""], [6, "", ""], [2, "", ""], [1, "", ""]], 45)
	game.coin_inventory.equipped.append(Coins.instance("gold_fever", 9))
	game.form_group([0, 1])
	game.score_hand()
	game.points = maxi(game.points, game.target())
	game.close_encounter()
	check.call(int(game.payout.get("coins", 0)) == 3, "Fiebre del oro: +$2 en el oro con sinergia y +$1 en el otro")

# ---------------------------------------------------------------- logros y partida guardada

static func _test_achievements(check: Callable) -> void:
	var dice := dice_of([[5, "steel", "fire"], [5, "", ""], [2, "", ""], [3, "", ""], [1, "", ""]])
	var fact := Achievements.hand_fact(score(dice, [0, 1], "Par"), dice, ["Par"])
	check.call(fact.synergies == ["forge"] and fact.synergy_count == 1, "Logros: el hecho de la mano trae las sinergias activas")
	check.call("synergy_first" in Achievements.earned_by(fact, [], ["forge"]), "Logros: «Primera sinergia» con la primera")
	check.call(not "synergy_steel" in Achievements.earned_by(fact, [], ["forge"]) and "synergy_steel" in Achievements.earned_by(fact, [], Synergies.of_material("steel")), "Logros: «Herrero» pide las 5 del hierro")
	check.call(Achievements.progress_of("synergy_fire", [], ["forge", "solder"]) == {"done": 2, "total": 4}, "Logros: progreso de las sinergias de un elemento")
	check.call("synergy_three" in Achievements.earned_by({"kind": "hand", "synergies": ["forge", "conductor", "kite"], "synergy_count": 3}, [], ["forge"]), "Logros: tres sinergias en una combinación")
	check.call(Achievements.ids().all(func(id): return id in AchievementArt.IDS) and AchievementArt.IDS.size() == Achievements.ids().size(), "Logros: cada logro (con los 12 de sinergias) tiene su ícono")
	var folder := "res://test-results/sinergias/" + str(Time.get_ticks_usec())
	var store := ProfileStore.new(folder)
	store.create(1)
	var recorded := store.record_progress(1, [fact])
	var data: Dictionary = store.read(1).data
	check.call(recorded.ok and "synergy_first" in recorded.added and data.get("synergies_seen", []) == ["forge"] and "syn_affinity" in data.unlocked_coins, "Partida guardada: guarda las sinergias vistas y desbloquea Afinidad")
	check.call(ProfileStore.valid_data(data) and not ProfileStore.valid_data(data.merged({"synergies_seen": ["nada"]}, true)), "Partida guardada: valida las sinergias vistas")
	var old := ProfileStore.empty_data()
	check.call(ProfileStore.valid_data(old), "Partida guardada: una sin sinergias vistas sigue valiendo")

# ---------------------------------------------------------------- tienda

static func _test_shop(check: Callable) -> void:
	var barrel := Game.new(0)
	barrel.begin_campaign(808, [], "materials")
	ValidationProfile.apply(barrel)
	# Recién vencido el jefe del nivel: la selección abre la tienda (sin jugar la mano, que depende del jefe sorteado).
	barrel.rival = barrel.level_encounters.size() - 1
	barrel.phase = "lobby"
	barrel.shop_closed = false
	barrel.open_shop()
	var offers: Array = barrel.shop_state.get("components", {}).get("slots", []).filter(func(offer): return not offer.is_empty())
	check.call(barrel.phase == "shop" and barrel.elements_only_shop() and not offers.is_empty() and offers.all(func(offer): return offer.kind == "element"), "Tienda después del jefe (Barril): componentes abre y vende solo elementos")
	barrel.cash = 100
	var renewed: bool = barrel.refresh_shop("components")
	var after: Array = barrel.shop_state.components.slots.filter(func(offer): return not offer.is_empty())
	check.call(renewed and after.all(func(offer): return offer.kind == "element"), "Tienda después del jefe: renovar componentes trae solo elementos")
	var classic := Game.new(0)
	classic.begin_campaign(808)
	check.call(not classic.elements_only_shop(), "Tienda: con el vaso de cuero no hay tienda de solo elementos")

# ---------------------------------------------------------------- partida

static func _test_game_flow(check: Callable) -> void:
	var game = _gold_game([[5, "steel", "fire"], [5, "copper", "electricity"], [2, "", ""], [3, "", ""], [1, "", ""]], 46)
	game.dice[0].encounter_effects["steel_points"] = 3.0
	game.form_group([0, 1])
	var forecast: Dictionary = game.preview()
	game.score_hand()
	check.call(forecast.total == game.last_score.total and "forge" in active_ids(game.last_score), "Sinergias: la previsión coincide con la anotación")
	# Una sinergia está activa cuando sus dados están en la combinación anotada, aunque esa mano no sume nada por ella.
	check.call(game.progress_facts[-1].get("synergies", []) == ["forge", "conductor"], "Sinergias: la mano anotada deja el hecho para los logros")
	var reason: String = Validator.validate(SaveTests.payload(game))
	check.call(reason == "", "Sinergias: la partida sigue siendo válida para guardar (%s)" % reason)

# ---------------------------------------------------------------- animaciones

static func _test_fx(scene, check: Callable) -> void:
	var fx := SynergyFx.new()
	for element in Synergies.ELEMENTS:
		check.call(fx.has_method("_same_" + element) and fx.has_method("_link_" + element), "Animación: %s tiene chispa y conexión" % element)
	fx.free()
	if scene == null: return
	scene.game = _gold_game([[5, "steel", "fire"], [5, "steel", "water"], [2, "steel", "water"], [3, "", ""], [1, "", ""]], 47)
	scene.selected = [1, 2]
	scene.render()
	var node = scene.ui.find_child("SynergyFx", true, false)
	check.call(node != null and node.same.has(0) and node.links.size() == 1 and node.links[0][2] == "water", "Mesa: chispa en el dado con Forja y conexión entre los dos dados de hierro con agua seleccionados")
	scene.selected = []
	scene.render()
