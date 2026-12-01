extends RefCounted
## TX4: metales nuevos en el juego. Cada uno da lo mismo que su metal base; nada de reglas nuevas.
const Game = preload("res://scripts/game.gd")
const Materials = preload("res://scripts/materials.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
const Validator = preload("res://scripts/save_validator.gd")
const SaveTests = preload("res://tests/save_tests.gd")
const Shop = preload("res://scripts/shop.gd")
const Profile = preload("res://scripts/validation_profile.gd")
const BossRules = preload("res://scripts/boss_rules.gd")

static func _play(material: String) -> Dictionary:
	var game = Game.new(42)
	game.dice[0].material = material
	game.roll()
	Fixture.set_results(game, [4, 1, 2, 3, 5])
	game.move_die(1, "cup")
	game.roll()
	game.move_die(1, "cup")
	game.move_die(2, "cup")
	game.roll()
	return {"game": game, "preview": game.preview(), "points": Materials.steel_points(game.dice[0]), "mult": Materials.copper_multiplier(game.dice[0])}

static func run(check: Callable) -> void:
	# Tema 7 (7.9): el oro ya no acumula como el hierro; paga plata en la mano ganadora (synergy_tests.gd).
	var gold: Dictionary = _play("gold")
	var steel: Dictionary = _play("steel")
	check.call(gold.points == 0.0 and steel.points > 0.0, "TX4: el oro ya no acumula puntos de hierro (%s; el hierro %s)" % [gold.points, steel.points])
	check.call(gold.preview.total < steel.preview.total, "TX4: en la previsión el oro no suma lo del hierro")
	var info: Dictionary = Materials.inspect(gold.game.dice[0])
	check.call(info.id == "gold" and info.name == "Oro" and info.gain == 0.0, "TX4: el oro se inspecciona con su nombre y sin ganancia de puntos")
	# Guardado: un metal nuevo se guarda y vuelve igual; partidas viejas y valores inválidos.
	for id in Materials.METALS:
		var game = Game.new(7)
		game.dice[0].material = id
		var payload: Dictionary = SaveTests.payload(game)
		check.call(Validator.validate(payload) == "", "TX4: el guardado acepta el material %s" % id)
		check.call(SaveTests.roundtrip(game, check).dice[0].material == id, "TX4: el material %s vuelve igual tras guardar" % id)
	var tampered: Dictionary = SaveTests.payload(Game.new(7))
	tampered.game.dice[0].material = "platino"
	check.call(Validator.validate(tampered) != "", "TX4: un material desconocido se rechaza")
	# Tienda: los tres entran con el mismo precio y peso que su base.
	var candidates: Array = Profile.tables().components
	var ids := {}
	for entry in candidates:
		if entry.kind == "material": ids[entry.effect.id] = entry
	check.call(ids.size() == 4, "TX4: la tienda de prueba ofrece los cuatro materiales")
	check.call(ids.has("gold") and ids.gold.price == ids.steel.price and ids.gold.weight == ids.steel.weight, "TX4: precio y peso del oro igualan a los del hierro")
	for id in Materials.METALS:
		check.call(Shop.valid_candidate("components", {"kind": "material", "price": 3, "weight": 1.0, "effect": {"id": id}}, {}), "TX4: la tienda acepta ofertas de %s" % id)
	# Jefes: suspender el metal base suspende también a sus variantes.
	var boss := {"kind": "suspend_material", "target": "steel"}
	check.call(not BossRules.suspended(boss, "material", Materials.base_of("gold")) and not BossRules.suspended(boss, "material", Materials.base_of("copper")), "TX4: el jefe que suspende hierro ya no alcanza al oro (tema 7) ni al cobre")
	# Guardados con la tabla vieja (solo hierro y cobre): al continuar se suman los metales nuevos, una sola vez.
	var old := {"shop_tables": {"coins": [], "components": [{"kind": "material", "price": 3, "weight": 1.0, "effect": {"id": "steel"}}, {"kind": "material", "price": 5, "weight": 2.0, "effect": {"id": "copper"}}, {"kind": "element", "price": 3, "weight": 1.0, "effect": {"id": "fire"}}]}}
	preload("res://scripts/save_migrations.gd").coins_v9(old)
	preload("res://scripts/save_migrations.gd").coins_v9(old)
	var materials: Array = old.shop_tables.components.filter(func(entry): return entry.kind == "material")
	check.call(materials.size() == 3, "TX4: la migración suma el oro a una tienda guardada, sin duplicar (%d)" % materials.size())
	check.call(materials.any(func(entry): return entry.effect.id == "gold" and entry.price == 3 and entry.weight == 1.0), "TX4: el oro hereda precio y peso del hierro en la tabla guardada")
