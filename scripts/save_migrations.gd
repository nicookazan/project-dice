extends RefCounted
## Compatibility only: current gameplay has no per-die numeric upgrade state.
const Numbers = preload("res://scripts/number_upgrades.gd")

static func global_offer(offer: Dictionary) -> void:
	if offer.get("kind") != "local": return
	offer.kind = "global"
	var rarity: String = offer.get("rarity", "common")
	if Numbers.GLOBAL_RANGES.has(rarity) and offer.get("effect") is Dictionary and offer.effect.get("amount") is int:
		var bounds: Array = Numbers.GLOBAL_RANGES[rarity]
		offer.effect.amount = clampi(offer.effect.amount, bounds[0], bounds[1])

static func global_numbers(game: Dictionary) -> String:
	if not game.get("dice") is Array or not Numbers.valid_points(game.get("global_points")): return "mejoras numéricas anteriores inválidas"
	for die in game.dice:
		if not die is Dictionary or not Numbers.valid_points(die.get("local_points", {})): return "mejora numérica anterior inválida"
		for number in die.get("local_points", {}):
			var amount: int = die.local_points[number]
			if amount > 0 and not Numbers.apply_global(game.global_points, int(number), amount): return "desborde de mejora anterior"
		die.erase("local_points")
	if game.get("shop_tables") is Dictionary and game.shop_tables.get("numbers") is Array:
		for offer in game.shop_tables.numbers:
			if offer is Dictionary: global_offer(offer)
	if game.get("shop_state") is Dictionary and game.shop_state.get("numbers") is Dictionary and game.shop_state.numbers.get("slots") is Array:
		for offer in game.shop_state.numbers.slots:
			if offer is Dictionary: global_offer(offer)
	if game.get("pending_purchase") is Dictionary and game.pending_purchase.get("offer") is Dictionary and game.pending_purchase.offer.get("kind") == "local":
		game.pending_purchase = {}
		if game.phase == "purchase_target": game.phase = "shop"
	return ""

## v6 -> v7: impulses become a list, new per-hand coin counters, per-gem protection mark,
## staged coin stock tables. Wallet, inventory, stock and RNG are never touched.
static func coins_v7(game: Dictionary) -> String:
	# Idempotent: only fills what an older save lacks.
	if not game.get("dice") is Array: return "dados anteriores inválidos"
	if not game.has("impulses"):
		if not game.get("boost") is bool: return "impulso anterior inválido"
		game["impulses"] = ["boost"] if game.boost else []
	game.erase("boost")
	for key in ["double_mult", "free_reroll_used"]:
		if not game.has(key): game[key] = false
	for key in ["free_reroll_tokens", "free_renewals"]:
		if not game.has(key): game[key] = 0
	for die in game.dice:
		if not die is Dictionary: return "dado anterior inválido"
		if not die.has("shell_saved"): die["shell_saved"] = false
	if game.get("shop_tables") is Dictionary and not game.shop_tables.has("coin_type_weights"):
		var staged: Dictionary = preload("res://scripts/shop.gd").default_tables()
		game.shop_tables["coins"] = staged.coins
		game.shop_tables["coin_type_weights"] = staged.coin_type_weights
		game.shop_tables["coin_rarity_weights"] = staged.coin_rarity_weights
	return ""

## v8 -> v9 (etapa de monedas): campos nuevos de la partida y tabla de monedas de la tienda con el catálogo vigente.
## Idempotente: solo rellena lo que falta. Semilla, azar, plata, inventario y ofertas ya generadas no se tocan.
static func coins_v9(game: Dictionary) -> String:
	const Shop = preload("res://scripts/shop.gd")
	var defaults := {"hand_mult_bonus": 0, "hand_points_bonus": 0, "visit_discount": 0.0, "boss_shield_active": false, "once_coins_seen": [], "pending_coin_pack": {}}
	for key in defaults:
		if not game.has(key): game[key] = defaults[key]
	# Las tablas guardadas traen precios de rarezas viejas y no incluyen las monedas nuevas. Solo se
	# reconstruyen las de forma estándar (monedas de peso 1); las tablas de laboratorio se respetan.
	if game.get("shop_tables") is Dictionary and game.shop_tables.get("coins") is Array:
		var standard := true
		for entry in game.shop_tables.coins:
			if not entry is Dictionary or entry.get("kind") != "coin" or entry.get("weight") != 1.0: standard = false
		if standard:
			game.shop_tables["coins"] = Shop.default_tables().coins
			if not game.shop_tables.has("coin_packs"): game.shop_tables["coin_packs"] = Shop.coin_pack_table()
	# TX4: las tablas guardadas antes de los metales nuevos traen solo hierro y cobre. Se suman los que faltan con el
	# precio y el peso de su metal base. Idempotente; no toca las ofertas ya generadas.
	if game.get("shop_tables") is Dictionary and game.shop_tables.get("components") is Array:
		const Materials = preload("res://scripts/materials.gd")
		var by_id := {}
		for entry in game.shop_tables.components:
			if entry is Dictionary and entry.get("kind") == "material" and entry.get("effect") is Dictionary: by_id[entry.effect.get("id", "")] = entry
		for id in Materials.METALS:
			# El oro tomaba precio y peso del hierro cuando se agregó (TX4); desde el tema 7 tiene base propia.
			var base_entry = by_id.get({"gold": "steel"}.get(id, Materials.base_of(id)))
			if not by_id.has(id) and base_entry != null and (by_id.has("steel") or by_id.has("copper")):
				game.shop_tables.components.append({"kind": "material", "price": base_entry.price, "weight": base_entry.weight, "effect": {"id": id}})
	return ""

## v7 -> v8: los ids de prueba pasan al catálogo de jefes (por nivel y posición) y aparece `boss_state`.
## Se conservan semilla, estado del azar, cartera, inventario y progreso; la regla pasa a ser la del jefe del catálogo.
static func bosses_v8(game: Dictionary) -> String:
	const Catalog = preload("res://scripts/boss_catalog.gd")
	const BossRules = preload("res://scripts/boss_rules.gd")
	const Campaign = preload("res://scripts/campaign.gd")
	if game.has("boss_state"): return ""
	game["boss_state"] = {}
	if not game.get("campaign") is Array or game.campaign.is_empty(): return ""
	if not game.get("selected_bosses") is Dictionary or not game.get("completed_encounters") is Array or not game.get("level_index") is int or not game.get("level_encounters") is Array: return "campaña anterior inválida"
	var selected := {}
	for key in game.selected_bosses:
		var mapped: String = Catalog.map_legacy_id(str(game.selected_bosses[key]))
		if mapped == "": return "jefe de campaña anterior desconocido"
		selected[key] = mapped
	var completed: Array = []
	for id in game.completed_encounters:
		var mapped: String = Catalog.map_legacy_id(str(id))
		if mapped == "": return "encuentro anterior desconocido"
		completed.append(mapped)
	var levels: Array = Campaign.prototype()
	if game.level_index < 0 or game.level_index >= levels.size(): return "nivel anterior fuera de rango"
	var chosen := Campaign.candidate(levels[game.level_index], selected.get(str(game.level_index), ""))
	if chosen.is_empty(): return "jefe del nivel actual desconocido"
	game.campaign = levels
	game.selected_bosses = selected
	game.completed_encounters = completed
	game.level_encounters = Campaign.encounters(levels[game.level_index], chosen, game.level_index == levels.size() - 1)
	game.boss_rule = chosen.rule.duplicate(true)
	# El objetivo del jefe cambia con el catálogo: un cobro ya acreditado no se invalida.
	if game.get("phase") in ["reward", "repair", "won", "shop", "purchase_target", "sticker_choice", "coin_choice"] and game.get("points") is int and game.get("rival") is int and game.rival < game.level_encounters.size():
		game.points = maxi(game.points, game.level_encounters[game.rival].target)
	if game.get("rival") is int and game.rival >= 0 and game.rival < game.level_encounters.size() and game.level_encounters[game.rival].kind == "boss":
		var ids: Array = []
		if game.get("coin_inventory") is Dictionary and game.coin_inventory.get("equipped") is Array:
			for coin in game.coin_inventory.equipped:
				if coin is Dictionary: ids.append(str(coin.get("coin_id", "")))
		game.boss_state = BossRules.draw_state(game.boss_rule, int(game.get("run_seed", 0)), game.level_index, game.rival, ids)
	return ""

## v9 -> v10 (La Semilla): el último nivel suma el encuentro 22 después del guardián. Solo agrega ese encuentro al recorrido
## del nivel en curso si falta; semilla, azar, plata, inventario y ofertas no se tocan. Idempotente.
static func seed_v10(game: Dictionary) -> String:
	const Campaign = preload("res://scripts/campaign.gd")
	if not game.has("shop_gifts"): game["shop_gifts"] = []
	if not game.has("seeded"): game["seeded"] = false
	if not game.get("campaign") is Array or game.campaign.is_empty(): return ""
	if not game.get("level_index") is int or not game.get("level_encounters") is Array or not game.get("selected_bosses") is Dictionary: return "campaña anterior inválida"
	if game.level_index != game.campaign.size() - 1 or game.level_encounters.size() != 3: return ""
	var chosen := Campaign.candidate(game.campaign[game.level_index], str(game.selected_bosses.get(str(game.level_index), "")))
	if chosen.is_empty(): return "jefe del último nivel desconocido"
	game.level_encounters = Campaign.encounters(game.campaign[game.level_index], chosen, true)
	return ""

## v11 (25/11/2026, D20): la tienda suma la sección «single_use» (una moneda de un uso). Las partidas anteriores
## reciben su contador de renovación en el precio inicial y, si tenían stock, la sección vacía y sin configurar (no se re-sortea nada).
static func single_use_v11(game: Dictionary) -> String:
	if not game.get("reroll_prices") is Dictionary: return "contadores de renovación anteriores inválidos"
	if not game.reroll_prices.has("single_use"): game.reroll_prices["single_use"] = 2
	if game.get("shop_state") is Dictionary and not game.shop_state.is_empty() and not game.shop_state.has("single_use"):
		game.shop_state["single_use"] = {"slots": [{}], "configured": false}
	return ""

## v12 (25/11/2026): tres monedas sueltas sin paquete, gemas fuera de la tienda (recompensa de jefe) y recompensa
## pendiente. Se recorta el stock de monedas a tres (sin re-sortear), las tablas guardadas pierden el paquete y pasan
## sus gemas a `gems`, y la recompensa pendiente arranca vacía.
static func rewards_v12(game: Dictionary) -> String:
	if not game.has("pending_reward"): game["pending_reward"] = {}
	if game.get("shop_tables") is Dictionary:
		var tables: Dictionary = game.shop_tables
		tables["coin_packs"] = []
		var components: Array = tables.get("components", [])
		if not tables.has("gems"): tables["gems"] = []
		for entry in components.duplicate():
			if entry is Dictionary and entry.get("kind") == "shell":
				components.erase(entry)
				var gem: Dictionary = entry.duplicate(true)
				gem.price = 0
				tables.gems.append(gem)
	if game.get("shop_state") is Dictionary and game.shop_state.get("coins") is Dictionary:
		var slots: Array = game.shop_state.coins.get("slots", [])
		while slots.size() > 3: slots.pop_back()
	return ""

## v13 (30/11/2026, D21): cuenta de categorías de la partida (arranca con lo anotado en el encuentro guardado, que es lo
## único que quedaba) y El Chamuyero deja de recordar la mano 1.
static func one_group_v13(game: Dictionary) -> String:
	if not game.get("history") is Array or not game.get("boss_state") is Dictionary: return "partida anterior incompleta"
	if not game.has("category_counts"):
		var counts: Dictionary = {}
		for entry in game.history:
			if not entry is Dictionary or not entry.get("score") is Dictionary or not entry.score.get("rows") is Array: return "historial anterior inválido"
			for row in entry.score.rows:
				if row is Dictionary and row.get("category", "") in preload("res://scripts/boss_rules.gd").CATEGORIES: counts[row.category] = int(counts.get(row.category, 0)) + 1
		game["category_counts"] = counts
	if game.boss_state.has("scored"): game["boss_state"] = {"locked": ""}
	return ""

## v14 (30/11/2026, D22): saltear rivales (nada salteado todavía) y la segunda ranura de monedas de un uso.
## v14 -> v15 (segunda tanda de medallas, 30/11/2026): monedas de un uso de la mano y manos de más del encuentro.
## La tabla de monedas de la tienda, si es la estándar, se rehace para que entren las medallas nuevas.
static func medals_v15(game: Dictionary) -> String:
	if not game.has("hand_flags"): game["hand_flags"] = []
	if not game.has("bonus_hands"): game["bonus_hands"] = 0
	if game.get("shop_tables") is Dictionary and game.shop_tables.get("coins") is Array:
		var standard := true
		for entry in game.shop_tables.coins:
			if not entry is Dictionary or entry.get("kind") != "coin" or entry.get("weight") != 1.0: standard = false
		if standard:
			const Shop = preload("res://scripts/shop.gd")
			game.shop_tables["coins"] = Shop.default_tables().coins
			if game.shop_tables.get("coin_rarity_weights") is Dictionary and game.shop_tables.coin_rarity_weights.get("passive") is Dictionary:
				game.shop_tables.coin_rarity_weights.passive["iconic"] = Shop.default_tables().coin_rarity_weights.passive.iconic
	return ""

static func skip_v14(game: Dictionary) -> String:
	var inventory = game.get("coin_inventory")
	if not inventory is Dictionary or not inventory.get("equipped") is Array or not inventory.get("consumables") is Array: return "inventario anterior inválido"
	for item in inventory.equipped:
		if not item is Dictionary or not item.get("coin_id") is String: return "inventario anterior inválido"
	if not game.has("skipped_encounters"): game["skipped_encounters"] = []
	if not game.has("shop_closed"): game["shop_closed"] = false
	if not game.has("pending_perk"): game["pending_perk"] = {}
	preload("res://scripts/coins.gd").refresh_capacity(inventory)
	return ""

## v15 -> v16 (vasos, 01/12/2026): las jugadas anteriores se jugaban con el vaso de cuero.
static func cups_v16(game: Dictionary) -> String:
	if not game.has("cup_kind"): game["cup_kind"] = "classic"
	return ""

## v16 -> v17 (modo sin fin, 01/12/2026): las jugadas anteriores no seguían después de La Semilla.
static func endless_v17(game: Dictionary) -> String:
	if not game.has("endless"): game["endless"] = false
	if not game.has("endless_levels"): game["endless_levels"] = []
	if not game.has("endless_stats"): game["endless_stats"] = {}
	return ""
