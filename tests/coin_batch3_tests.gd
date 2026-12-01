extends RefCounted
## Segunda tanda de medallas y monedas (30/11/2026): elementos y materiales puntuales, números, stickers, jefes, riesgo,
## legendarias por nivel, icónicas por vaso y diez monedas de un uso. Cada prueba compara la misma mano con y sin la pieza.
const Game = preload("res://scripts/game.gd")
const CoinEffects = preload("res://scripts/coin_effects.gd")
const Coins = preload("res://scripts/coins.gd")
const CoinArt = preload("res://scripts/coin_art.gd")
const Rules = preload("res://scripts/rules.gd")
const Elements = preload("res://scripts/elements.gd")
const Validator = preload("res://scripts/save_validator.gd")
const Migrations = preload("res://scripts/save_migrations.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
const CatalogTests = preload("res://tests/boss_catalog_tests.gd")
const StickerTests = preload("res://tests/sticker_tests.gd")

const MEDALS = ["fire_brazier", "water_sudestada", "earth_terruno", "wind_pampero", "electric_storm", "iron_forge", "copper_wire",
	"gold_fever", "wood_quebracho", "aces", "lucky_number", "long_brew", "yerba", "fans", "counterpower", "on_credit", "all_or_nothing"]
const LEGENDARY = ["napa", "eternal_brewer", "full_moon", "the_house", "orbit", "instant", "all_seeing_eye"]
const ICONIC = ["icon_debut", "icon_elements", "icon_materials", "icon_electrician", "icon_mixed"]
const USES = ["downpour", "clod", "file_up", "tip", "infusion", "lent_sticker", "wild_once", "double_or_nothing", "set_six", "second_chance"]
const UI_STATE = {"selected": [], "repair_selection": [], "shop_section": "coins", "pack_panel_open": false}

static func _payload(game) -> Dictionary:
	return {"game": game.snapshot(), "ui": UI_STATE.duplicate(true)}

## Partida con medallas, componentes por dado ({id: {"element": …, "material": …}}) y la mano ya tirada.
static func _game(coins: Array, values: Array, parts: Dictionary = {}, seed_value := 51):
	var game = Game.new(seed_value)
	game.passives = coins
	game.sticker_catalog = StickerTests.definitions()
	for id in parts:
		for key in parts[id]: game.dice[id][key] = parts[id][key]
	Fixture.set_values(game, values)
	return game

static func _preview(coins: Array, values: Array, group: Array, parts: Dictionary = {}, setup: Callable = func(_g): pass) -> Dictionary:
	var game = _game(coins, values, parts)
	setup.call(game)
	if not group.is_empty(): game.form_group(group)
	return game.preview()

static func _combo(score: Dictionary) -> Dictionary:
	return score.rows[0] if not score.rows.is_empty() else {}

static func run(check: Callable) -> void:
	_test_catalog(check)
	_test_elements(check)
	_test_materials(check)
	_test_numbers(check)
	_test_stickers(check)
	_test_bosses(check)
	_test_risk(check)
	_test_legendary(check)
	_test_iconic(check)
	_test_uses(check)
	_test_save(check)

static func _test_catalog(check: Callable) -> void:
	var codes: Dictionary = {}
	for id in Coins.DATA: codes[Coins.DATA[id].code] = true
	check.call(codes.size() == Coins.DATA.size(), "Tanda 2: ningún código se repite (%d)" % codes.size())
	var all_passives: Array = MEDALS + LEGENDARY + ICONIC
	check.call(all_passives.all(func(id): return id in Coins.PASSIVES and id not in Coins.CONSUMABLES and Coins.SHORT.has(id)), "Tanda 2: las 29 medallas son pasivas con abreviatura")
	check.call(USES.all(func(id): return id in Coins.CONSUMABLES and Coins.definition(id).type == "consumable" and Coins.SHORT.has(id)), "Tanda 2: las 10 monedas son de un uso con abreviatura")
	var counts := {"common": 0, "rare": 0, "epic": 0}
	for id in MEDALS: counts[Coins.rarity_of(id)] += 1
	check.call(counts == {"common": 6, "rare": 6, "epic": 5}, "Tanda 2: 6 comunes, 6 raras y 5 épicas (%s)" % str(counts))
	check.call(LEGENDARY.all(func(id): return Coins.rarity_of(id) == "legendary") and ICONIC.all(func(id): return Coins.rarity_of(id) == "iconic"), "Tanda 2: 7 legendarias y 5 icónicas")
	var iconic := Coins.definition("icon_debut")
	check.call(iconic.price == 18 and iconic.resale == 9 and Coins.RARITY_NAMES.iconic == "Icónica", "Icónica: $18, reventa $9")
	check.call(all_passives.all(func(id): return CoinArt.is_medal(id)), "Tanda 2: toda medalla nueva tiene insignia")
	check.call(USES.all(func(id): return id in CoinArt.ALL_IDS), "Tanda 2: toda moneda nueva tiene ficha")
	for id in ["file_up", "infusion", "set_six"]: check.call(Coins.targeted(id), "%s pide elegir un dado" % id)
	check.call(Coins.once_per_run("second_chance"), "Segunda oportunidad aparece una sola vez por partida")

static func _test_elements(check: Callable) -> void:
	var fire := {0: {"element": "fire"}, 1: {"element": "fire"}}
	var plain := _preview([], [2, 2, 3, 4, 6], [0, 1], fire)
	var brazier := _preview(["fire_brazier"], [2, 2, 3, 4, 6], [0, 1], fire)
	check.call(_combo(brazier).multiplier == _combo(plain).multiplier + 2.0, "Brasero: +1 mult por cada dado de fuego en la combinación")
	var count = CatalogTests.forced_boss("l3_conde", true)
	count.passives = ["fire_brazier"]
	for id in [0, 1]: count.dice[id].element = "fire"
	Fixture.set_values(count, [2, 2, 3, 4, 6])
	count.form_group([0, 1])
	var count_plain = CatalogTests.forced_boss("l3_conde", true)
	for id in [0, 1]: count_plain.dice[id].element = "fire"
	Fixture.set_values(count_plain, [2, 2, 3, 4, 6])
	count_plain.form_group([0, 1])
	check.call(count.preview().total == count_plain.preview().total, "Brasero no aporta mientras El Conde Sed apaga el fuego")
	var water := {0: {"element": "water"}}
	var dry := _preview([], [5, 5, 1, 2, 3], [0, 1], water)
	var storm := _preview(["water_sudestada"], [5, 5, 1, 2, 3], [0, 1], water)
	check.call(_combo(storm).total == _combo(dry).total + 5.0, "Sudestada: el agua suma +5 con un 5")
	var downpour := _preview([], [5, 5, 1, 2, 3], [0, 1], water, func(g):
		g.consumable = "downpour"
		g.use_consumable(0))
	check.call(_combo(downpour).total == _combo(storm).total, "Chaparrón da lo mismo que Sudestada durante la mano")
	# Tierra: el dado 0 queda conservado junto al 1 mientras se relanzan los otros tres.
	var soil = _game(["earth_terruno"], [2, 2, 3, 4, 6], {0: {"element": "earth"}})
	for id in [2, 3, 4]: soil.dice[id].zone = "cup"
	soil.roll()
	check.call(Elements.earth_points(soil.dice[0]) == 3.0, "Terruño: la tierra gana 3 por dado conservado (%s)" % Elements.earth_points(soil.dice[0]))
	var clod = _game(["earth_terruno"], [2, 2, 3, 4, 6], {0: {"element": "earth"}})
	clod.consumable = "clod"
	clod.use_consumable(0)
	for id in [2, 3, 4]: clod.dice[id].zone = "cup"
	clod.roll()
	check.call(Elements.earth_points(clod.dice[0]) == 6.0, "Terrón duplica la ganancia de la tierra (con Terruño, 6)")
	for coin in [["wind_pampero", "wind", "wind_multiplier", "element"], ["wood_quebracho", "wood", "wood_points", "material"]]:
		for with_medal in [true, false]:
			var game = _game([coin[0]] if with_medal else [], [2, 2, 3, 4, 6], {0: {coin[3]: coin[1]}})
			game.dice[0].hand_effects[coin[2]] = 2.0
			game.hand = 2
			game.start_hand()
			var kept: bool = game.dice[0].hand_effects.get(coin[2], 0.0) == 2.0
			check.call(kept == with_medal, "%s: %s conserva lo acumulado entre manos solo con la medalla" % [coin[0], coin[1]])
	var charged := {0: {"element": "electricity"}, 1: {"element": "electricity"}, 2: {"element": "electricity"}}
	var calm := _preview([], [3, 3, 3, 1, 5], [0, 1, 2], charged)
	var thunder := _preview(["electric_storm"], [3, 3, 3, 1, 5], [0, 1, 2], charged)
	check.call(_combo(thunder).multiplier == _combo(calm).multiplier + 6.0, "Tormenta: tres dados eléctricos se dan +2 mult cada uno (+6)")

static func _test_materials(check: Callable) -> void:
	var steel := {0: {"material": "steel"}, 1: {"material": "steel"}}
	var plain := _preview([], [2, 2, 3, 4, 6], [0, 1], steel)
	var forge := _preview(["iron_forge"], [2, 2, 3, 4, 6], [0, 1], steel)
	check.call(_combo(forge).total == _combo(plain).total + 8.0, "Herrería: +4 puntos por cada dado de hierro")
	var copper := {0: {"material": "copper"}}
	check.call(_combo(_preview(["copper_wire"], [2, 2, 3, 4, 6], [0, 1], copper)).multiplier == _combo(_preview([], [2, 2, 3, 4, 6], [0, 1], copper)).multiplier + 1.0, "Alambre de cobre: +1 mult por dado de cobre")
	var gold = _game(["gold_fever"], [2, 2, 3, 4, 6], {0: {"material": "gold"}, 3: {"material": "gold"}})
	gold.form_group([0, 1])
	gold.points = gold.target()
	gold.score_hand()
	gold.close_encounter()
	check.call(gold.payout.get("coins", 0) == 2, "Fiebre del oro: +$1 por cada dado de oro al ganar (%s)" % str(gold.payout.get("coins", 0)))

static func _test_numbers(check: Callable) -> void:
	check.call(_combo(_preview(["aces"], [1, 1, 3, 4, 6], [0, 1])).multiplier == _combo(_preview([], [1, 1, 3, 4, 6], [0, 1])).multiplier + 2.0, "Ases: +1 mult por cada 1 en la combinación")
	var probe = _game([], [1, 1, 1, 1, 1])
	var lucky: int = probe.lucky_number()
	check.call(lucky >= 1 and lucky <= 6 and Game.new(51).lucky_number() == lucky, "Número de la suerte: del 1 al 6 y el mismo con la misma semilla")
	var other: int = 1 if lucky != 1 else 2
	var values := [lucky, lucky, other, other, other]
	check.call(_combo(_preview(["lucky_number"], values, [0, 1])).multiplier == _combo(_preview([], values, [0, 1])).multiplier + 3.0, "Número de la suerte: +1,5 mult por cada dado con ese número")
	var moon := _preview(["full_moon"], [6, 6, 1, 2, 3], [0, 1])
	var bare := _preview([], [6, 6, 1, 2, 3], [0, 1])
	check.call(_combo(moon).multiplier == _combo(bare).multiplier + 2.0 and _combo(moon).added == _combo(bare).added + 12.0, "Luna llena: cada 6 suma +6 y +1 mult")

static func _test_stickers(check: Callable) -> void:
	var with_sticker := func(g): g.cup.stickers = {"trio": 2}
	var brew := _preview(["long_brew"], [3, 3, 3, 1, 5], [0, 1, 2], {}, with_sticker)
	var plain := _preview([], [3, 3, 3, 1, 5], [0, 1, 2], {}, with_sticker)
	check.call(_combo(brew).added == _combo(plain).added + 8.0, "Cebada larga: +4 puntos por nivel del sticker (nivel 2: +8)")
	var eternal := _preview(["eternal_brewer"], [3, 3, 3, 1, 5], [0, 1, 2], {}, with_sticker)
	check.call(_combo(eternal).sticker_effect.level == 4, "Cebador eterno: el sticker cuenta el doble de niveles")
	var lent := _preview([], [3, 3, 3, 1, 5], [0, 1, 2], {}, func(g):
		g.consumable = "lent_sticker"
		g.use_consumable(0))
	check.call(_combo(lent).has("sticker_effect") and _combo(lent).sticker_effect.level == 1, "Sticker prestado: sin sticker cuenta como nivel 1")
	var yerba = _game(["yerba"], [3, 3, 3, 1, 5])
	var trio := {"rows": [{"ids": [0, 1, 2], "category": "Trío"}]}
	yerba.phase = "hand_result"
	for i in range(3): yerba._after_coin_hand(trio)
	check.call(yerba.cup.stickers.get("trio", 0) == 1 and yerba.coin_inventory.equipped[0].state.trio == 0, "Yerba: tres tríos le dan al termo el sticker de trío")
	for i in range(3): yerba._after_coin_hand({"rows": [{"ids": [0, 1, 2, 3], "category": "Doble par"}]})
	check.call(yerba.cup.stickers.size() == 1, "Yerba: el doble par no tiene sticker y no crece nada")

static func _test_bosses(check: Callable) -> void:
	var boss = CatalogTests.forced_boss("l1_kioskero", true)
	boss.passives = ["fans"]
	Fixture.set_values(boss, [2, 2, 3, 4, 6])
	boss.form_group([0, 1])
	var rival = _game(["fans"], [2, 2, 3, 4, 6])
	rival.form_group([0, 1])
	check.call(_combo(boss.preview()).multiplier == 2.0 and _combo(rival.preview()).multiplier == 1.0, "Hinchada: +1 mult solo contra un jefe")
	var payador = CatalogTests.forced_boss("l1_payador", true)
	payador.passives = ["counterpower"]
	Fixture.set_values(payador, [4, 4, 4, 4, 4])
	check.call(not payador.boss_power_on() and payador.form_group([0, 1, 2, 3, 4]), "Contrapoder: en la mano 1 el Payador no prohíbe la generala")
	check.call(Validator.validate(_payload(payador)) == "", "Contrapoder: la generala armada en la mano 1 se guarda (%s)" % Validator.validate(_payload(payador)))
	payador.groups = []
	payador.hand = 2
	check.call(payador.boss_power_on() and not payador.form_group([0, 1, 2, 3, 4]), "Contrapoder: en la mano 2 el poder vuelve")

static func _test_risk(check: Callable) -> void:
	var credit = _game(["on_credit"], [2, 2, 3, 4, 6])
	credit.cash = 10
	credit.form_group([0, 1])
	var multiplier: float = _combo(credit.preview()).multiplier
	credit.score_hand()
	check.call(multiplier == 3.0 and credit.cash == 8, "Fiado: +2 mult y cobra $2 por mano")
	var broke = _game(["on_credit"], [2, 2, 3, 4, 6])
	broke.cash = 1
	broke.form_group([0, 1])
	broke.score_hand()
	check.call(broke.cash == 0, "Fiado: con menos de $2 cobra lo que haya")
	var pair := _preview([], [2, 2, 3, 4, 6], [0, 1])
	var lose := _preview(["all_or_nothing"], [2, 2, 3, 4, 6], [0, 1])
	check.call(lose.raw_total == pair.raw_total * 0.5, "Todo o nada: un par vale la mitad")
	var full := _preview([], [2, 2, 3, 3, 3], [0, 1, 2, 3, 4])
	var win := _preview(["all_or_nothing"], [2, 2, 3, 3, 3], [0, 1, 2, 3, 4])
	check.call(win.raw_total == full.raw_total * 2.0, "Todo o nada: un full vale el doble")
	var gamble := _preview([], [2, 2, 3, 4, 6], [0, 1], {}, func(g):
		g.consumable = "double_or_nothing"
		g.use_consumable(0))
	check.call(gamble.raw_total == pair.raw_total * 0.5, "Doble o nada: sin full o mejor la mano vale la mitad")

static func _test_legendary(check: Callable) -> void:
	var game = _game(["napa"], [1, 1, 1, 1, 1])
	check.call(game.offer_price(10, true) == 5 and game.offer_price(10, false) == 10, "Ñapa: solo las sueltas a mitad de precio")
	var house := _preview(["the_house"], [2, 2, 3, 4, 6], [0, 1])
	check.call(house.raw_total == _preview([], [2, 2, 3, 4, 6], [0, 1]).raw_total * 1.5, "La casa: la mano vale ×1,5")
	var orbit := _preview(["orbit"], [2, 2, 3, 4, 6], [0, 1], {}, func(g): g.category_counts = {"Par": 1, "Trío": 2})
	check.call(_combo(orbit).multiplier == 2.0, "Órbita: +0,5 mult por categoría distinta de la jugada")
	var instant = _game(["instant"], [1, 2, 3, 4, 6])
	instant.level_encounters[instant.rival].target = 100000
	instant.rolls_left = 2
	instant.score_hand()
	instant.next_hand()
	check.call(instant.rolls_left == 5, "Instante: las 2 tiradas sobrantes pasan a la mano siguiente (%d)" % instant.rolls_left)
	var eye = CatalogTests.forced_boss("l1_payador", true)
	eye.passives = ["all_seeing_eye"]
	Fixture.set_values(eye, [4, 4, 4, 4, 4])
	check.call(eye.form_group([0, 1, 2, 3, 4]) and _combo(eye.preview()).multiplier == 2.0, "Ojo que todo lo ve: generala permitida y con mult ×2")
	check.call(Validator.validate(_payload(eye)) == "", "Ojo que todo lo ve: la generala prohibida se guarda (%s)" % Validator.validate(_payload(eye)))

static func _test_iconic(check: Callable) -> void:
	# Poderes del 01/12/2026.
	var plain := _preview(["flat_mult"], [2, 2, 3, 4, 6], [0, 1])
	var squared := _preview(["flat_mult", "icon_debut"], [2, 2, 3, 4, 6], [0, 1])
	check.call(_combo(plain).multiplier == 2.0 and _combo(squared).multiplier == 4.0, "Obelisco: el mult de la combinación se eleva al cuadrado (×2 → ×4)")
	check.call(_combo(squared).multiplier_factors.any(func(entry): return entry.source == "coin:icon_debut" and entry.amount == 2.0), "Obelisco: la libreta lo muestra como un ×mult igual al mult")
	var water := {0: {"element": "water"}, 1: {"element": "water"}}
	var single := _preview([], [1, 1, 3, 4, 6], [0, 1], water)
	var triple := _preview(["icon_elements"], [1, 1, 3, 4, 6], [0, 1], water)
	check.call(_combo(triple).total == _combo(single).total + 20.0, "Asado: el agua suma tres veces (+15 por dado)")
	var steel := {0: {"material": "steel", "encounter_effects": {"steel_points": 3.0}}}
	check.call(_combo(_preview(["icon_materials"], [2, 2, 3, 4, 6], [0, 1], steel)).total == _combo(_preview([], [2, 2, 3, 4, 6], [0, 1], steel)).total + 6.0, "Copa del mundo: el hierro suma tres veces")
	var wired := {0: {"material": "copper", "element": "electricity"}}
	var base_mult: float = _combo(_preview([], [4, 4, 3, 1, 6], [0, 1], wired)).multiplier
	check.call(is_equal_approx(_combo(_preview(["icon_electrician"], [4, 4, 3, 1, 6], [0, 1], wired)).multiplier, (base_mult + 2.0) * 2.0), "Tango: cobre y electricidad son 2 modificadores: +2 mult y ×2")
	check.call(CoinEffects.modifier_count([{"shell": "ruby", "material": "gold", "element": "fire"}, {"shell": "ruby", "shell_broken": true}, {"element": "water", "off_element": true}]) == 3, "Tango: cuentan gema, material y elemento; no la gema rota ni lo suspendido")
	check.call(_combo(_preview(["icon_electrician"], [2, 2, 3, 4, 6], [0, 1])).multiplier == 1.0, "Tango: sin modificadores no hace nada")
	var mixed := {0: {"element": "fire"}, 1: {"material": "steel"}}
	var mate: Dictionary = _combo(_preview(["icon_mixed"], [2, 2, 3, 4, 6], [0, 1], mixed))
	check.call(mate.multiplier == 3.0 and mate.multiplier_factors.any(func(entry): return entry.source == "coin:icon_mixed" and entry.amount == 3.0), "Mate: fuego y hierro dan ×3 (1 + 1 + 1)")
	check.call(_combo(_preview(["flat_mult", "icon_mixed"], [2, 2, 3, 4, 6], [0, 1], mixed)).multiplier == 6.0, "Mate: multiplica el mult, no lo suma (+1 mult ×3 = 6)")
	var inventory := Coins.empty_inventory()
	inventory.equipped.append(Coins.instance("icon_mixed", 1))
	check.call(not Coins.can_store(inventory, "icon_debut") and Coins.can_store(inventory, "napa"), "Icónicas: como mucho una equipada")
	var two = _game(["icon_mixed", "icon_debut"], [1, 1, 1, 1, 1])
	check.call(Validator.validate(_payload(two)) == "más de una medalla icónica", "Icónicas: un guardado con dos no valida")

static func _test_uses(check: Callable) -> void:
	var file = _game([], [3, 2, 1, 5, 6])
	file.consumable = "file_up"
	check.call(file.use_consumable(0, 0) and file.dice[0].value == 4 and file.dice[0].face_index == file.dice[0].faces.find(4), "Lima: el dado pasa de 3 a 4")
	var top = _game([], [6, 2, 1, 5, 6])
	top.consumable = "file_up"
	check.call(not top.use_consumable(0, 0) and top.consumable == "file_up", "Lima: un 6 no sube y la moneda no se gasta")
	var six = _game([], [3, 2, 1, 5, 6])
	six.consumable = "set_six"
	check.call(six.use_consumable(0, 1) and six.dice[1].value == 6, "Al seis: el dado pasa a 6")
	var faceless = _game([], [3, 2, 1, 5, 2])
	faceless.dice[1].faces = [1, 2, 3, 4, 5, 2]
	faceless.dice[1].face_index = 1
	faceless.consumable = "set_six"
	check.call(not faceless.use_consumable(0, 1), "Al seis: un dado sin cara 6 no cambia")
	var tip = _game(["aces", "fans", "orbit"], [1, 1, 1, 1, 1])
	tip.cash = 0
	tip.consumable = "tip"
	check.call(tip.use_consumable(0) and tip.cash == 3, "Propina: +$1 por medalla equipada")
	var infused = _game([], [1, 2, 3, 4, 5], {}, 77)
	infused.consumable = "infusion"
	var again = _game([], [1, 2, 3, 4, 5], {}, 77)
	again.consumable = "infusion"
	check.call(infused.use_consumable(0, 2) and again.use_consumable(0, 2) and infused.dice[2].element != "" and infused.dice[2].element == again.dice[2].element, "Infusión: elemento al azar reproducible por semilla")
	var full = _game([], [1, 2, 3, 4, 5])
	full.dice[0].element = "fire"
	full.consumable = "infusion"
	check.call(not full.use_consumable(0, 0), "Infusión: un dado con elemento no la acepta")
	var wild = _game([], [1, 3, 3, 4, 5])
	check.call(not wild.form_group([0, 1, 2]), "sin comodín, 1-3-3 no es un trío")
	wild.consumable = "wild_once"
	wild.use_consumable(0)
	check.call(wild.form_group([0, 1, 2]) and wild.groups[0].category == "Trío", "Comodín de un uso: el 1 completa el trío")
	check.call(Validator.validate(_payload(wild)) == "", "Comodín de un uso: la mano en juego se guarda (%s)" % Validator.validate(_payload(wild)))
	wild.score_hand()
	check.call(wild.hand_flags.is_empty(), "Las monedas de la mano se limpian al anotar")
	var chance = _game([], [1, 2, 3, 4, 6])
	chance.consumable = "second_chance"
	chance.use_consumable(0)
	check.call(chance.hand_limit() == 3 and chance.bonus_hands == 1, "Segunda oportunidad: +1 mano en el encuentro")
	check.call(Validator.validate(_payload(chance)) == "", "Segunda oportunidad: se guarda (%s)" % Validator.validate(_payload(chance)))

static func _test_save(check: Callable) -> void:
	var game = _game(["instant", "yerba", "lucky_number"], [2, 2, 3, 4, 6])
	game.consumable = "clod"
	game.use_consumable(0)
	check.call(Validator.validate(_payload(game)) == "", "Tanda 2: estados nuevos válidos en el guardado (%s)" % Validator.validate(_payload(game)))
	var old: Dictionary = game.snapshot()
	old.erase("hand_flags")
	old.erase("bonus_hands")
	check.call(Migrations.medals_v15(old) == "" and old.hand_flags == [] and old.bonus_hands == 0, "v15: la migración agrega los campos nuevos vacíos")
	var bad: Dictionary = _payload(game)
	bad.game.hand_flags = ["no_existe"]
	check.call(Validator.validate(bad) != "", "v15: una moneda de mano desconocida no valida")
