extends RefCounted
## Authoritative game state; UI and tests use the same transitions.
const Rules = preload("res://scripts/rules.gd")
const DiceState = preload("res://scripts/dice_state.gd")
const Materials = preload("res://scripts/materials.gd")
const Elements = preload("res://scripts/elements.gd")
const Gems = preload("res://scripts/gems.gd")
const Stickers = preload("res://scripts/stickers.gd")
const Coins = preload("res://scripts/coins.gd")
const CoinEffects = preload("res://scripts/coin_effects.gd")
const Shop = preload("res://scripts/shop.gd")
const Purchases = preload("res://scripts/purchases.gd")
const BossRules = preload("res://scripts/boss_rules.gd")
const Campaign = preload("res://scripts/campaign.gd")
const BossCatalog = preload("res://scripts/boss_catalog.gd")
const Tutorial = preload("res://scripts/tutorial_script.gd")
const SkipPerks = preload("res://scripts/skip_perks.gd")
const Achievements = preload("res://scripts/achievements.gd")
const Cups = preload("res://scripts/cups.gd")
const Synergies = preload("res://scripts/synergies.gd")
const INITIAL_ROLL := "initial_roll"
const REROLL := "reroll"
const HAND_SCORED := "hand_scored"
const ENCOUNTER_CLOSED := "encounter_closed"
const COIN_BROKEN := "coin_broken"
const BASE_ROLLS := 3
const BASE_HANDS := 2
var rng := RandomNumberGenerator.new()
var run_seed: int
var phase := "play"
var rival := 0
var level_encounters: Array = BossRules.default_encounters()
var boss_rule: Dictionary = BossRules.NONE.duplicate(true)
## Estado propio del jefe (sorteos). Se reinicia al cambiar de encuentro y se guarda tal cual.
var boss_state: Dictionary = {}
## Los jefes sin poder implementado solo se sortean en builds de desarrollo.
var development_bosses: bool = OS.has_feature("debug")
## Solo desarrollo: ids de jefe a forzar al entrar a su nivel (no se guarda; ver Jugar-jefe.cmd).
var forced_boss_ids: Array = []
var campaign: Array = []
var level_index := 0
var selected_bosses: Dictionary = {}
var completed_encounters: Array = []
## Rivales salteados (ids; también cuentan en `completed_encounters` para el recorrido).
var skipped_encounters: Array = []
## La visita a la tienda es una sola: al salir (o al saltear sin visita ganada) queda cerrada hasta ganar otro encuentro.
var shop_closed := false
## Ventaja por saltear que se está resolviendo (fase «perk»): {"kind", "level", "index", "step"}; {} si no hay.
var pending_perk: Dictionary = {}
var cash := 0
var debug_mode := false
## Jugada de tutorial (docs/TUTORIAL.md): un nivel guiado con tiradas guionadas, tienda fija y el jefe vendedor.
## Es estado de la jugada en memoria; no entra en `snapshot()`.
var tutorial := false
## Monedas bloqueadas que la partida guardada ya desbloqueó; las pone la interfaz al empezar la jugada y la tienda las respeta.
var unlocked_coins: Array = []
var hand := 1
var points := 0
var rolls_left := 3
var rolls_made := 0
var dice: Array = []
var global_points: Dictionary = {}
var cup: Dictionary = {}
var groups: Array = []
## Veces que se anotó cada categoría en toda la partida (La Sonda y El Chamuyero prohíben las más repetidas).
var category_counts: Dictionary = {}
var coin_inventory: Dictionary = Coins.empty_inventory()
var coin_instance_sequence := 0
# Compatibility ID views; equipped/stored instances are authoritative.
var passives: Array:
	get: return Coins.ids(coin_inventory.equipped)
	set(value):
		coin_inventory.equipped = []
		for id in value:
			coin_instance_sequence += 1
			coin_inventory.equipped.append(Coins.instance(id, coin_instance_sequence))
		Coins.refresh_capacity(coin_inventory)
var consumable: String:
	get: return coin_inventory.consumables[0].coin_id if not coin_inventory.consumables.is_empty() else ""
	set(value):
		coin_inventory.consumables = []
		if value != "":
			coin_instance_sequence += 1
			coin_inventory.consumables.append(Coins.instance(value, coin_instance_sequence))
# Active impulse coin ids for this encounter; `boost` is the legacy view of the single U01.
var impulses: Array = []
var boost: bool:
	get: return "boost" in impulses
	set(value):
		if value and "boost" not in impulses: impulses.append("boost")
		elif not value: impulses.erase("boost")
var double_mult := false
var free_reroll_tokens := 0
var free_reroll_used := false
var free_renewals := 0
## Etapa de monedas (guardado v9). Bonos de la mano actual: se limpian al anotar y al empezar la mano.
var hand_mult_bonus := 0
var hand_points_bonus := 0
## Descuento de la visita a la tienda (0 = ninguno); se limpia al abrir una visita nueva.
var visit_discount := 0.0
## Escudo de jefe: suspende el poder del jefe durante la mano actual.
var boss_shield_active := false
## Monedas de un uso que valen como regla durante la mano actual (Coins.HAND_FLAGS). Se limpian al empezar la mano.
var hand_flags: Array = []
## Manos de más en este encuentro (Segunda oportunidad, U28). Se limpia al empezar el encuentro.
var bonus_hands := 0
## Monedas "una vez por partida" que ya aparecieron en una oferta.
var once_coins_seen: Array = []
## Paquete de monedas pagado y pendiente de elegir (vacío si no hay).
var pending_coin_pack: Dictionary = {}
var shop_tables: Dictionary = Shop.default_tables()
var shop_state: Dictionary = {}
var shop_offer_sequence := 0
## Ofertas regaladas de la visita en curso (la mano con el maletín antes de La Semilla): se compran a $0.
var shop_gifts: Array = []
## Jugada con semilla elegida (repetida al perder o ingresada a mano): al terminar no suma nada a la partida guardada.
var seeded := false
## Hechos de esta jugada para los logros (tema 4): nivel alcanzado, jefe vencido, La Semilla vencida, mano anotada.
## No se guardan con la jugada: main.gd los pasa enseguida a la partida guardada y vacía la lista.
var progress_facts: Array = []
## Vaso con el que se juega (tema 5, scripts/cups.gd): lo elige begin_campaign; cambia solo cómo arrancan los dados.
var cup_kind := "classic"
## Modo sin fin (tema 2, docs/MODO-SIN-FIN.md): después de ganarle a La Semilla se puede seguir. `endless_levels` son los
## niveles 8+ ya armados (Campaign.endless_level); `level_index` sigue contando (7 = nivel 8).
var endless := false
var endless_levels: Array = []
## Números de la jugada después de La Semilla: mejor mano, puntaje total sumado y nivel más lejano. `previous`: los
## récords de la partida guardada al empezar a seguir (para avisar «Nuevo récord»); lo pone la interfaz.
var endless_stats: Dictionary = {}
# Legacy coin ID view for fixtures; canonical stock is shop_state.
var offers: Array:
	get:
		var result: Array = []
		for item in shop_state.get("coins", {}).get("slots", []):
			result.append(item.get("effect", {}).get("coin_id", ""))
		return result
	set(value):
		shop_state = Shop.empty_state()
		shop_state.coins.configured = true
		for i in range(mini(value.size(), Shop.SIZES.coins)):
			if value[i] == "": continue
			shop_offer_sequence += 1
			shop_state.coins.slots[i] = {"offer_id": str(shop_offer_sequence), "kind": "coin", "price": Coins.definition(value[i]).get("price", 0), "effect": {"coin_id": value[i]}}
var reroll_prices: Dictionary = restock_start()
var last_score: Dictionary = {}
var payout: Dictionary = {}
var history: Array = []
var message := ""
var events: Array = []
var event_sequence := 0
var breakage_by_hand: Dictionary = {}
var repair_resolution: Dictionary = {}
var sticker_catalog: Dictionary = {}
var sticker_offers: Dictionary = {}
var sticker_offer_sequence := 0
var pending_sticker_pack: Dictionary = {}
var pending_purchase: Dictionary = {}
## Recompensa del encuentro ganado (25/11/2026, a prueba): un rival ofrece una mejora de número y un cambio de cara, los
## dos al azar, y el jugador elige uno (30/11/2026); un jefe da una gema. Es gratis y se toma (o se deja) en la fase
## «bonus», entre el cobro y lo que sigue. {} si no hay.
## {"section", "offer", "target", "source": "rival" | "boss"} y, la de un rival, "choices" (con "offer" vacía hasta elegir).
var pending_reward: Dictionary = {}
var purchase_receipts: Dictionary = {}
var last_purchase_result: Dictionary = {}

func _init(seed_value: int = -1) -> void:
	restart(seed_value)

func restart(seed_value: int = -1) -> void:
	debug_mode = false
	tutorial = false
	if seed_value < 0:
		rng.randomize()
		run_seed = int(rng.randi())
	else: run_seed = seed_value
	rng.seed = run_seed
	phase = "play"
	rival = 0
	level_encounters = BossRules.default_encounters()
	boss_rule = BossRules.choose([BossRules.NONE], rng)
	campaign = []
	level_index = 0
	selected_bosses = {}
	completed_encounters = []
	skipped_encounters = []
	cash = 0
	coin_inventory = Coins.empty_inventory()
	coin_instance_sequence = 0
	shop_tables = Shop.default_tables()
	shop_offer_sequence = 0
	shop_gifts = []
	seeded = false
	progress_facts = []
	dice = DiceState.create_dice()
	cup_kind = "classic"
	endless = false
	endless_levels = []
	endless_stats = {}
	global_points = {}
	category_counts = {}
	cup = {"material": "leather", "stickers": {}}
	sticker_catalog = Stickers.catalog()
	sticker_offers = {}
	sticker_offer_sequence = 0
	pending_sticker_pack = {}
	pending_coin_pack = {}
	once_coins_seen = []
	visit_discount = 0.0
	event_sequence = 0
	_start_encounter()

func _start_encounter() -> void:
	points = 0
	hand = 1
	impulses = []
	free_renewals = 0
	history = []
	payout = {}
	last_score = {}
	shop_state = {}
	shop_gifts = []
	reroll_prices = restock_start()
	events = []
	breakage_by_hand = {}
	repair_resolution = {}
	sticker_offers = {}
	pending_purchase = {}
	pending_reward = {}
	pending_perk = {}
	shop_closed = false
	purchase_receipts = {}
	last_purchase_result = {}
	bonus_hands = 0
	for die in dice:
		DiceState.reset_encounter(die)
	# Instante (C81): las tiradas guardadas no pasan de un encuentro a otro.
	for item in coin_inventory.equipped:
		if item.coin_id == "instant": item.state.saved = 0
	_refresh_boss_state()
	start_hand()

func _refresh_boss_state() -> void:
	boss_state = BossRules.draw_state(boss_rule, run_seed, level_index, rival, passives, category_counts) if is_boss() else {}

func start_hand() -> void:
	# Solo cuentan las monedas que el jefe no suspende (C20 también: una suspendida no da tiradas).
	var active := _active_passives()
	rolls_left = BASE_ROLLS + int(CoinEffects.sum_of(active, "extra_rolls"))
	if hand == 1: rolls_left += int(CoinEffects.sum_of(active, "extra_rolls_first"))
	# Instante (C81): suma las tiradas que sobraron en la mano anterior de este encuentro.
	for item in coin_inventory.equipped:
		if item.coin_id == "instant":
			if "instant" in active: rolls_left += int(item.state.saved)
			item.state.saved = 0
	rolls_made = 0
	double_mult = false
	hand_mult_bonus = 0
	hand_points_bonus = 0
	boss_shield_active = false
	free_reroll_tokens = 0
	free_reroll_used = false
	hand_flags = []
	groups = []
	# Pampero (C62) y Quebracho (C67): viento y madera conservan lo acumulado entre manos del mismo encuentro.
	var rules := CoinEffects.rules(active)
	var kept: Dictionary = {}
	if hand > 1:
		# Turbina (tema 7): el viento de un dado de cobre con viento dura todo el encuentro, como con Pampero.
		var table := table_synergies()
		for die in dice:
			var turbine: bool = "turbine" in table.get(die.id, [])
			if (rules.get("wind_keeps", false) or turbine) and die.get("element", "") == "wind" and die.hand_effects.has("wind_multiplier"): kept[die.id] = {"wind_multiplier": die.hand_effects.wind_multiplier}
			if rules.get("wood_keeps", false) and die.get("material", "") == "wood" and die.hand_effects.has("wood_points"):
				if not kept.has(die.id): kept[die.id] = {}
				for key in Materials.wood_keys(die): kept[die.id][key] = die.hand_effects[key]
	for die in dice:
		DiceState.reset_hand(die)
		if kept.has(die.id): die.hand_effects.merge(kept[die.id])
	if is_boss() and boss_state.has("die"): boss_state.die = BossRules.draw_hand_die(boss_rule, run_seed, level_index, rival, hand)
	message = "Primera tirada: los cinco dados están en el vaso."

func snapshot() -> Dictionary:
	# Detached plain state. SaveStore validates/encodes/restores it without replaying actions.
	# Keep RNG integers exact; never route them through JSON floating point.
	return {
		"run_seed": run_seed, "rng_state": rng.state,
		"phase": phase, "rival": rival, "cash": cash, "debug_mode": debug_mode,
		"level_encounters": level_encounters, "boss_rule": boss_rule, "boss_state": boss_state,
		"campaign": campaign, "level_index": level_index, "selected_bosses": selected_bosses, "completed_encounters": completed_encounters,
		"skipped_encounters": skipped_encounters, "shop_closed": shop_closed, "pending_perk": pending_perk,
		"hand": hand, "points": points,
		"rolls_left": rolls_left, "rolls_made": rolls_made,
		"dice": dice, "global_points": global_points, "cup": cup, "cup_kind": cup_kind,
		"groups": groups, "category_counts": category_counts, "passives": passives, "consumable": consumable,
		"impulses": impulses, "double_mult": double_mult, "free_reroll_tokens": free_reroll_tokens,
		"free_reroll_used": free_reroll_used, "free_renewals": free_renewals,
		"hand_mult_bonus": hand_mult_bonus, "hand_points_bonus": hand_points_bonus, "visit_discount": visit_discount,
		"boss_shield_active": boss_shield_active, "once_coins_seen": once_coins_seen, "pending_coin_pack": pending_coin_pack,
		"hand_flags": hand_flags, "bonus_hands": bonus_hands,
		"offers": offers, "reroll_prices": reroll_prices,
		"last_score": last_score, "payout": payout, "history": history,
		"message": message, "events": events, "event_sequence": event_sequence,
		"breakage_by_hand": breakage_by_hand, "repair_resolution": repair_resolution,
		"sticker_catalog": sticker_catalog, "sticker_offers": sticker_offers,
		"sticker_offer_sequence": sticker_offer_sequence, "pending_sticker_pack": pending_sticker_pack,
		"coin_inventory": coin_inventory, "coin_instance_sequence": coin_instance_sequence,
		"shop_tables": shop_tables, "shop_state": shop_state, "shop_offer_sequence": shop_offer_sequence,
		"shop_gifts": shop_gifts, "seeded": seeded,
		"pending_purchase": pending_purchase, "purchase_receipts": purchase_receipts, "last_purchase_result": last_purchase_result,
		"pending_reward": pending_reward,
		"endless": endless, "endless_levels": endless_levels, "endless_stats": endless_stats
	}.duplicate(true)

func _record_event(type: String, payload: Dictionary) -> Dictionary:
	event_sequence += 1
	var event := {"sequence": event_sequence, "type": type,
		"rival": rival, "hand": hand, "payload": payload.duplicate(true)}
	events.append(event)
	return event.duplicate(true)

func _after_roll(event: Dictionary) -> void:
	if event.type == REROLL:
		var suspended_materials: Array = []
		for id in ["steel", "copper"]:
			if BossRules.suspended(boss_context(), "material", id): suspended_materials.append(id)
		# Sinergias de tirada (tema 7): miran los dados en la mesa, no la combinación (todavía no hay una anotada).
		var table := table_synergies()
		var rules := active_rules()
		var steel_keeps: Array = []
		for id in table:
			if "weathervane" in table[id] or "temper" in table[id]: steel_keeps.append(id)
		Materials.after_reroll(dice, event.payload.rolled_ids, event.payload.kept_ids, suspended_materials, steel_keeps)
		# Terruño (C61) suma a la ganancia de la tierra y Terrón (U20) la duplica. Con una sinergia de tierra, Terruño
		# cuenta doble en ese dado (7.15); con Remolino, el viento de un dado con sinergia de viento gana el doble.
		var earth_bonus := CoinEffects.sum_of(_active_passives(), "earth_gain")
		var per_die := {"earth_bonus": {}, "wind_factor": {}}
		for id in table:
			var elements: Array = table[id].map(func(syn): return Synergies.element_of(syn))
			if "earth" in elements and earth_bonus > 0: per_die.earth_bonus[id] = earth_bonus * 2.0
			if "wind" in elements and rules.get("wind_double_syn", false): per_die.wind_factor[id] = 2.0
		Elements.after_reroll(dice, event.payload.rolled_ids, event.payload.kept_ids, earth_bonus, 2.0 if "earth_double" in hand_flags else 1.0, per_die)
		# Raíz: la madera conservada también recuerda su número.
		for id in event.payload.kept_ids:
			if "root" in table.get(id, []): Materials.remember_wood(dice[id], int(dice[id].value))
		# Polvo de oro: cada relanzamiento propio da plata, con tope por encuentro (Remolino lo cuenta dos veces).
		for id in event.payload.rolled_ids:
			if "gold_dust" not in table.get(id, []): continue
			var used := int(dice[id].encounter_effects.get("gold_dust", 0))
			if used >= int(Synergies.NUMBERS.gold_dust_cap): continue
			var times := 2 if rules.get("wind_double_syn", false) else 1
			times = mini(times, int(Synergies.NUMBERS.gold_dust_cap) - used)
			dice[id].encounter_effects["gold_dust"] = used + times
			cash += int(Synergies.NUMBERS.gold_dust_cash) * times

## Sinergias de cada dado en la mesa, sin mirar la combinación (mismo dado y parejas entre los cinco dados): {id: [sinergias]}.
## Respeta lo que apaga el jefe. La usan las partes de tirada, la ficha del dado y las animaciones.
func table_synergies() -> Dictionary:
	var context := boss_context()
	var live: Array = dice.map(func(die): return Rules.live_die(die, context))
	var rules := active_rules()
	var result: Dictionary = {}
	for die in dice: result[die.id] = Synergies.on_table(live, die.id, rules)
	return result

func _breakage_roll() -> float:
	return rng.randf()

## Equipped passives whose power is not suspended by the current boss rule.
func _active_passives() -> Array:
	var context := boss_context()
	return passives.filter(func(id): return not BossRules.suspended(context, "coin", id))

func active_rules() -> Dictionary:
	var result := CoinEffects.rules(_active_passives())
	for flag in hand_flags: result[flag] = true
	return result

## Manos del encuentro: 2 más las de Mano extra (C52) si el jefe no la suspende. No depende de la fase,
## así que vale también al perder y al validar un guardado.
## `bonus`: manos de más del encuentro (Segunda oportunidad, U28).
static func hand_limit_of(passive_ids: Array, rule: Dictionary, boss_active: bool, state: Dictionary, current_hand: int, bonus := 0) -> int:
	var context := BossRules.context(rule, boss_active, state, current_hand)
	var active: Array = passive_ids.filter(func(id): return not BossRules.suspended(context, "coin", id))
	return BASE_HANDS + int(CoinEffects.sum_of(active, "extra_hands")) + bonus

func hand_limit() -> int:
	return hand_limit_of(passives, boss_rule, boss_power_on(), boss_state, hand, bonus_hands)

## Contrapoder (C73): en la primera mano del encuentro el poder del jefe queda apagado, salvo que el jefe suspenda la medalla.
static func counterpower_of(passive_ids: Array, rule: Dictionary, state: Dictionary, current_hand: int) -> bool:
	if current_hand != 1 or "counterpower" not in passive_ids: return false
	return not BossRules.suspended(BossRules.context(rule, true, state, current_hand), "coin", "counterpower")

## Número de la suerte (C69): uno del 1 al 6 por encuentro, con un generador aparte (no toca el azar principal).
func lucky_number() -> int:
	var generator := RandomNumberGenerator.new()
	generator.seed = ("%d:%d:%d:suerte" % [run_seed, level_index, rival]).hash()
	return generator.randi_range(1, 6)

## One builder for preview and scoring, so both always agree. It only reads state.
func coin_context() -> Dictionary:
	var sticker_total := 0
	for level in cup.stickers.values(): sticker_total += int(level)
	return {"hand": hand, "level": level_index + 1, "rolls_made": rolls_made, "rolls_left": rolls_left, "cash": cash,
		"equipped_count": coin_inventory.equipped.size(), "sticker_total": sticker_total,
		"states": Coins.state_of(coin_inventory.equipped), "double_mult": double_mult,
		"hand_mult_bonus": hand_mult_bonus, "hand_points_bonus": hand_points_bonus,
		"scored_categories": scored_categories(), "boss": is_boss(), "lucky_number": lucky_number(),
		"run_categories": category_counts.keys(), "hand_flags": hand_flags.duplicate()}

## Categorías anotadas en las manos anteriores contra este rival: no se pueden volver a anotar (30/11/2026). Sale del
## historial del encuentro, así que se limpia sola con el rival siguiente.
func scored_categories() -> Array:
	var result: Array = []
	for entry in history:
		if entry.hand >= hand: continue
		for row in entry.score.rows:
			if row.get("category", "") in BossRules.CATEGORIES and row.category not in result: result.append(row.category)
	return result

func credit_limit() -> int:
	return int(CoinEffects.sum_of(passives, "credit"))

## `single_coin`: el precio es el de una moneda suelta (ahí también resta «El regalo del vendedor»).
func offer_price(price: int, single_coin := false) -> int:
	return CoinEffects.discounted(price, passives, visit_discount, single_coin)

func free_reroll_ready() -> bool:
	if rolls_made == 0: return false
	return free_reroll_tokens > 0 or (active_rules().get("free_reroll", false) and not free_reroll_used)

func _wear_coins(dice_rolled: int) -> void:
	# C18-style coins lose strength per rolled die; a suspended coin neither pays nor wears.
	var context := boss_context()
	for item in coin_inventory.equipped.duplicate():
		var def_effects := Coins.effects(item.coin_id)
		for effect in def_effects:
			if effect.kind != "wear" or BossRules.suspended(context, "coin", item.coin_id): continue
			if item.state.get("grace", false): item.state.grace = false
			else: item.state[effect.key] = maxi(int(item.state[effect.key]) - dice_rolled, 0)
			if int(item.state[effect.key]) <= 0:
				coin_inventory.equipped.erase(item)
				Coins.refresh_capacity(coin_inventory)
				_record_event(COIN_BROKEN, {"coin_id": item.coin_id, "instance_id": item.instance_id})
				message = "%s se gastó del todo y se rompió." % Coins.definition(item.coin_id).name

func _after_hand_scored(event: Dictionary) -> void:
	# Commit the guard even for hands with zero eligible shells. Never check copies.
	var key := str(event.hand)
	if breakage_by_hand.has(key): return
	var checks: Array = []
	breakage_by_hand[key] = checks
	var seen: Dictionary = {}
	var tempered := CoinEffects.gem_rule(_active_passives(), "save_first_break")
	for row in event.payload.score.rows:
		if row.get("category", "Sin combinación") == "Sin combinación": continue
		for id in row.get("ids", []):
			if seen.has(id): continue
			seen[id] = true
			var die: Dictionary = dice[id]
			if BossRules.suspended(boss_context(), "shell", die.shell): continue
			if die.shell_broken or not Gems.RISKS.has(die.shell): continue
			var draw := _breakage_roll()
			var risk: float = Gems.RISKS[die.shell]
			die.shell_broken = draw < risk
			var saved := false
			# The draw is always consumed; C46 only turns the first break of each gem into a miss.
			if die.shell_broken and tempered and not die.shell_saved:
				die.shell_broken = false
				die.shell_saved = true
				saved = true
			checks.append({"id": id, "shell": die.shell, "draw": draw, "risk": risk, "broken": die.shell_broken, "saved": saved})

func target() -> int:
	return level_encounters[rival].target

## Encuentro con poder de jefe: el jefe del nivel o La Semilla (que usa el poder de uno de los jefes de la jugada).
func is_boss(index: int = -1) -> bool:
	return BossRules.has_power(level_encounters[rival if index < 0 else index].kind)

## La Semilla: encuentro 22, después del guardián del último nivel. Con «Seguir jugando» deja de serlo: la jugada ya
## está en la tienda de después y el final (Matrix, semilla, créditos) no vuelve.
func is_seed(index: int = -1) -> bool:
	return level_encounters[rival if index < 0 else index].kind == "seed" and not endless

## La visita a la tienda que separa al guardián de La Semilla: la mano con el maletín (un ítem por sección, gratis).
func is_seed_shop_visit() -> bool:
	return not campaign.is_empty() and rival + 1 < level_encounters.size() and level_encounters[rival + 1].kind == "seed"

## Don Cebador te cambia el termo mientras se juega su encuentro (presentación y botón del termo). La Semilla, si sorteó
## ese poder, solo anula los stickers: el termo no se mueve de la mesa (25/11/2026).
func thermos_stolen() -> bool:
	return boss_power_on() and BossRules.is_power(boss_rule, "thermos_theft") and phase in ["play", "hand_result", "lost"] and not is_seed()

## El poder del jefe está en juego: hay jefe y el Escudo (U14) no lo apaga en esta mano.
## Toda consulta al poder (`boss_rule`) pasa por acá; la memoria del jefe entre manos no.
func boss_power_on() -> bool:
	return is_boss() and not boss_shield_active and not counterpower_of(passives, boss_rule, boss_state, hand)

func boss_context() -> Dictionary:
	return BossRules.context(boss_rule, boss_power_on() and phase in ["play", "hand_result"], boss_state, hand)

func has_next_encounter() -> bool:
	return rival + 1 < level_encounters.size() or has_next_level()

## Hay un nivel después del actual: en la campaña hasta el 7; en el modo sin fin, siempre.
func has_next_level() -> bool:
	return not campaign.is_empty() and (endless or level_index + 1 < campaign.size())

## El nivel en juego: uno de la campaña o, desde el 8, uno del modo sin fin.
func current_level() -> Dictionary:
	return level_at(level_index)

## Nivel `index` (0 = nivel 1); si es uno del modo sin fin que todavía no se armó, se arma sin guardarlo (vista previa).
func level_at(index: int) -> Dictionary:
	if index < campaign.size(): return campaign[index]
	if index - campaign.size() < endless_levels.size(): return endless_levels[index - campaign.size()]
	return Campaign.endless_level(campaign, selected_bosses, run_seed, index + 1)

## Nivel de la campaña (0–6) cuyo fondo, música y jefes se usan ahora (en el modo sin fin, el que toca por orden).
func base_level_index() -> int:
	if campaign.is_empty() or level_index < campaign.size(): return level_index
	return int(current_level().base_level) - 1

## Jefe elegido para el nivel actual (vacío si todavía no hay).
func level_boss() -> Dictionary:
	if campaign.is_empty() or not selected_bosses.has(str(level_index)): return {}
	return Campaign.candidate(current_level(), selected_bosses[str(level_index)])

## «Seguir jugando» después de ganarle a La Semilla: la jugada sigue en la tienda (como después de cualquier jefe) y
## al salir arranca el nivel 8. La victoria ya quedó registrada; lo que sigue solo suma jefes vencidos y récords.
func continue_endless() -> bool:
	if phase != "won" or campaign.is_empty() or endless or level_encounters[rival].kind != "seed": return false
	endless = true
	endless_stats = {"best_hand": 0, "total": 0, "level": 0, "previous": endless_stats.get("previous", {})}
	pending_reward = {}
	phase = "lobby"
	shop_closed = false
	open_shop()
	message = "Seguís jugando: pasá por la tienda; al salir arranca el nivel %d." % (level_index + 2)
	return true

## Hechos para la partida guardada. Después de La Semilla solo cuentan los jefes vencidos (para las legendarias) y los
## récords; nada más desbloquea.
## Las manos y la calavera siguen contando como uso (tema 8: grupos anotados y salvadas), sin dar logros de mano.
func _add_fact(fact: Dictionary) -> void:
	if endless and fact.get("kind") == "hand":
		progress_facts.append({"kind": "hand", "category": fact.get("category", "")})
		return
	if endless and fact.get("kind") not in ["boss", "endless", "skull"]: return
	progress_facts.append(fact)

func _endless_fact() -> void:
	if endless: _add_fact({"kind": "endless", "best_hand": int(endless_stats.best_hand), "total": int(endless_stats.total), "level": int(endless_stats.level)})

## `cup_id`: vaso de la jugada (Cups.ORDER). Que esté desbloqueado lo controla la interfaz con la partida guardada.
func begin_campaign(seed_value: int = -1, definitions: Array = [], cup_id := "classic") -> bool:
	var levels := Campaign.prototype() if definitions.is_empty() else definitions
	if not Campaign.valid(levels) or not Cups.exists(cup_id): return false
	restart(seed_value)
	cup_kind = cup_id
	Cups.apply_start(dice, cup_kind, run_seed)
	campaign = levels.duplicate(true)
	_enter_campaign_level()
	return true

func _enter_campaign_level() -> void:
	var key := str(level_index)
	if level_index >= campaign.size():
		var built := Campaign.endless_level(campaign, selected_bosses, run_seed, level_index + 1)
		endless_levels.append(built)
		selected_bosses[key] = built.boss
	else: _choose_level_boss(level_index)
	var level := current_level()
	var chosen := Campaign.candidate(level, selected_bosses[key])
	level_encounters = Campaign.encounters(level, chosen, level_index == campaign.size() - 1)
	boss_rule = chosen.rule.duplicate(true)
	rival = 0
	_start_encounter()
	phase = "level_intro"
	_add_fact({"kind": "level", "level": level_index + 1})
	if endless:
		endless_stats.level = maxi(int(endless_stats.level), level_index + 1)
		_endless_fact()
		message = "Nivel %d. %s" % [level_index + 1, BossRules.description(boss_rule)]
	else: message = "Campaña de prueba · nivel %d / 7. %s" % [level_index + 1, BossRules.description(boss_rule)]

## Sortea (una sola vez) el jefe del nivel `index`; en desarrollo, un jefe forzado de ese nivel lo reemplaza.
func _choose_level_boss(index: int) -> void:
	var level: Dictionary = campaign[index]
	var key := str(index)
	if not selected_bosses.has(key): selected_bosses[key] = _drawable_candidates(level)[rng.randi_range(0, _drawable_candidates(level).size() - 1)].id
	if development_bosses:
		for forced in forced_boss_ids:
			var forced_row := BossCatalog.entry(forced)
			if not forced_row.is_empty() and forced_row.level == index + 1 and Campaign.candidate(level, forced).size() > 0 and selected_bosses[key] != forced:
				selected_bosses[key] = forced

## Fases en las que se puede saltar a otro nivel: no en el menú ni con una compra, un paquete o una ventaja a medio resolver.
const LEVEL_JUMP_BLOCKED := ["menu", "purchase_target", "sticker_choice", "coin_choice", "perk"]

func can_jump_to_level(index: int) -> bool:
	return not campaign.is_empty() and index >= 0 and index < campaign.size() and phase not in LEVEL_JUMP_BLOCKED

## Salta al comienzo del nivel `index` (adelante o atrás) sin jugar los encuentros del medio. Se conservan plata, dados,
## monedas y stickers; se pierde el encuentro en curso. Los niveles anteriores quedan como superados (sorteando su jefe
## si nunca se entró) y los posteriores se olvidan, para que el recorrido y el guardado sigan siendo coherentes.
func jump_to_level(index: int) -> bool:
	if not can_jump_to_level(index): return false
	for later in selected_bosses.keys():
		if int(later) > index: selected_bosses.erase(later)
	endless = false
	endless_levels = []
	endless_stats = {}
	completed_encounters = []
	for skipped in range(index):
		_choose_level_boss(skipped)
		for encounter in Campaign.encounters(campaign[skipped], Campaign.candidate(campaign[skipped], selected_bosses[str(skipped)]), skipped == campaign.size() - 1):
			completed_encounters.append(encounter.id)
	skipped_encounters = skipped_encounters.filter(func(id): return id in completed_encounters)
	level_index = index
	_enter_campaign_level()
	message = "Saltaste al nivel %d / %d. %s" % [index + 1, campaign.size(), BossRules.description(boss_rule)]
	return true

## Solo debug («Ir a otro nivel» → «Después de La Semilla»): salta al nivel 8 como si se hubiera ganado La Semilla y
## elegido «Seguir jugando». Se conservan plata, dados, monedas y stickers.
func jump_to_endless() -> bool:
	if campaign.is_empty() or phase in LEVEL_JUMP_BLOCKED: return false
	for later in selected_bosses.keys():
		if int(later) >= campaign.size(): selected_bosses.erase(later)
	completed_encounters = []
	for skipped in range(campaign.size()):
		_choose_level_boss(skipped)
		for encounter in Campaign.encounters(campaign[skipped], Campaign.candidate(campaign[skipped], selected_bosses[str(skipped)]), skipped == campaign.size() - 1):
			completed_encounters.append(encounter.id)
	skipped_encounters = skipped_encounters.filter(func(id): return id in completed_encounters)
	endless = true
	endless_levels = []
	endless_stats = {"best_hand": 0, "total": 0, "level": 0, "previous": {}}
	level_index = campaign.size()
	_enter_campaign_level()
	return true

func _drawable_candidates(level: Dictionary) -> Array:
	## Sin jefes con poder en el nivel (hasta terminar la fase D) se usa el pool completo para no romper la campaña.
	var ready: Array = level.candidates.filter(func(entry): return BossCatalog.playable(entry.id, development_bosses))
	return level.candidates if ready.is_empty() else ready

func environment_id() -> String:
	return "dia" if campaign.is_empty() else current_level().environment

func boss_name() -> String:
	if tutorial: return BossCatalog.TUTORIAL_BOSS.name
	if campaign.is_empty(): return "Jefe"
	if is_seed(): return Campaign.SEED_NAME
	return level_boss().name

func campaign_route() -> Array:
	if campaign.is_empty(): return route()
	# Modo sin fin: solo el nivel actual.
	if level_index >= campaign.size():
		var chosen := level_boss()
		return route().map(func(stop): return {"level": level_index + 1, "position": stop.index + 1, "status": stop.status,
			"name": chosen.get("name", "Jefe") if stop.index == 2 else stop.name, "target": stop.target, "rule": stop.rule})
	var result: Array = []
	for level in range(campaign.size()):
		var key := str(level)
		var chosen: Dictionary = Campaign.candidate(campaign[level], selected_bosses[key]) if selected_bosses.has(key) else {}
		var last := level == campaign.size() - 1
		for stop in range(4 if last else 3):
			var id: String = campaign[level].id + "_r%d" % (stop + 1) if stop < 2 else chosen.get("id", campaign[level].id + "_boss")
			if stop == 3: id = Campaign.SEED_ID
			var status := "Pendiente"
			if id in skipped_encounters: status = "Salteado"
			elif id in completed_encounters: status = "Superado"
			elif level == level_index and stop == rival: status = "Derrota" if phase == "lost" else "Actual"
			if stop == 3:
				result.append({"level": level + 1, "position": 4, "status": status, "name": Campaign.SEED_NAME, "target": Campaign.seed_target(chosen.target) if not chosen.is_empty() else 0, "rule": "Uno de los poderes de los jefes de la partida"})
				continue
			result.append({"level": level + 1, "position": stop + 1, "status": status, "name": "Rival %d" % (stop + 1) if stop < 2 else (chosen.get("name", "Dios" if level == 6 else "Jefe sin sortear")), "target": campaign[level].targets[stop] if stop < 2 else chosen.get("target", 0), "rule": chosen.get("rule", {}).get("name", "Se anuncia al entrar al nivel") if stop == 2 else "Sin regla especial"})
	return result

func begin_run(seed_value: int = -1, encounters: Array = [], candidates: Array = []) -> bool:
	var plan := BossRules.default_encounters() if encounters.is_empty() else encounters
	var pool: Array = [BossRules.NONE] if candidates.is_empty() else candidates
	if not BossRules.valid_encounters(plan) or not BossRules.valid_pool(pool): return false
	restart(seed_value)
	level_encounters = plan.duplicate(true)
	boss_rule = BossRules.choose(pool, rng)
	_refresh_boss_state()
	phase = "level_intro"
	message = "Nivel de prueba: 40 → 70 → 110. " + BossRules.description(boss_rule)
	return true

## Jugada de tutorial: tres encuentros fijos (40, 70 y el jefe vendedor con 125). No usa la campaña ni sortea jefes.
func begin_tutorial(seed_value: int = -1) -> bool:
	restart(seed_value)
	tutorial = true
	level_encounters = Tutorial.ENCOUNTERS.duplicate(true)
	boss_rule = BossCatalog.rule_of(BossCatalog.TUTORIAL_BOSS)
	_refresh_boss_state()
	phase = "level_intro"
	message = "Tutorial: aprendé a jugar con el vendedor."
	return true

func begin_level() -> bool:
	if phase != "level_intro": return false
	phase = "play"
	message = "Primera tirada: los cinco dados están en el vaso."
	return true

func return_to_menu() -> void:
	restart()
	phase = "menu"
	message = ""

func route() -> Array:
	# A detached read-only projection; it cannot select or skip encounters.
	var result: Array = []
	for i in range(level_encounters.size()):
		var status := "Pendiente"
		if level_encounters[i].id in skipped_encounters: status = "Salteado"
		elif i < rival or phase == "won": status = "Superado"
		elif i == rival:
			status = "Derrota" if phase == "lost" else "Actual"
			if phase in ["reward", "repair", "bonus", "lobby", "shop", "purchase_target", "sticker_choice", "coin_choice"]: status = "Superado"
		result.append({"index": i, "name": "Jefe" if is_boss(i) else "Rival %d" % (i + 1), "target": level_encounters[i].target, "status": status, "rule": boss_rule.name if is_boss(i) else "Sin regla especial"})
	return result

func is_grouped(index: int) -> bool:
	for group in groups:
		if index in group.ids: return true
	return false

func lock_groups() -> void:
	for group in groups: group.locked = true

func move_die(index: int, zone: String) -> bool:
	if index < 0 or index >= dice.size(): return false
	if phase != "play" or rolls_made == 0 or is_grouped(index): return false
	if zone not in ["cup", "reserve"]: return false
	if _boss_blocks_move(index, zone): return false
	if zone == "cup":
		if rolls_left <= 0 and not free_reroll_ready():
			message = "No quedan tiradas; anotá la mano o usá una moneda de tirada extra."
			return false
		lock_groups()
	dice[index].zone = zone
	return true

## Poderes de dados que impiden mover un dado marcado.
func _boss_blocks_move(index: int, zone: String) -> bool:
	if not boss_power_on() or int(boss_state.get("die", -1)) != index: return false
	if BossRules.is_power(boss_rule, "abduction"):
		message = "Ese dado fue abducido y no se puede mover."
		return true
	if BossRules.is_power(boss_rule, "loaded_die") and zone == "cup":
		message = "El dado cargado queda fijo en 1: no se relanza."
		return true
	if BossRules.is_power(boss_rule, "scared_die") and zone == "reserve" and rolls_made == 1:
		message = "La paloma ladrona se llevó ese dado al vaso."
		return true
	return false

func _set_face(id: int, number: int, results: Array) -> bool:
	var die: Dictionary = dice[id]
	var index: int = die.faces.find(number)
	if index < 0: return false
	die.face_index = index
	die.value = number
	for entry in results:
		if entry.id == id:
			entry.face_index = index
			entry.number = number
	return true

## Efectos de dados de los jefes tras tirar. Los sorteos propios usan un generador aparte: el azar principal no cambia.
func _apply_boss_roll(rolled_ids: Array, results: Array) -> void:
	if not boss_power_on() or boss_rule.get("kind") != "boss_power": return
	var marked := int(boss_state.get("die", -1))
	match boss_rule.target:
		"loaded_die":
			if marked in rolled_ids: _set_face(marked, 1, results)
		"scared_die":
			if marked >= 0 and rolls_made == 1: dice[marked].zone = "cup"   # la paloma ladrona lo lleva al vaso (solo la primera tirada)
		"shadow":
			if rolls_made == 1:
				var top := 0
				for die in dice:
					if die.value > dice[top].value: top = die.id
				_set_face(top, 1, results)
		"mirror_face":
			var candidates := rolled_ids.duplicate()
			candidates.sort()
			var generator := RandomNumberGenerator.new()
			generator.seed = ("%d:%d:%d:%d:%d:mirror" % [run_seed, level_index, rival, hand, rolls_made]).hash()
			var chosen: int = candidates[generator.randi_range(0, candidates.size() - 1)]
			_set_face(chosen, 7 - int(dice[chosen].value), results)

## Marcas visibles para la interfaz: dado -> clase de poder.
func boss_marks() -> Dictionary:
	var marked := int(boss_state.get("die", -1))
	if not boss_power_on() or marked < 0: return {}
	var kinds := {"scared_die": "scared", "loaded_die": "loaded", "abduction": "abducted"}
	return {marked: kinds.get(boss_rule.get("target", ""), "")} if kinds.has(boss_rule.get("target", "")) else {}

func roll() -> bool:
	if phase != "play": return false
	var rolled_ids: Array = []
	var kept_ids: Array = []
	for die in dice:
		if die.zone == "cup": rolled_ids.append(die.id)
		else: kept_ids.append(die.id)
	# A single-die reroll is free when a free-reroll source is available (C27 first, then U08).
	var free := rolled_ids.size() == 1 and free_reroll_ready()
	if rolls_left <= 0 and not free: return false
	if rolled_ids.is_empty():
		message = "Elegí al menos un dado para el vaso. No se gastó ninguna tirada."
		return false
	if rolls_made > 0 and boss_power_on() and BossRules.is_power(boss_rule, "ring_charge") and rolled_ids.size() < 2:
		message = "La carga del anillo solo deja conservar tres dados: mandá al menos dos al vaso."
		return false
	lock_groups()
	_throw(rolled_ids, kept_ids, "free" if free else "paid")
	return true

## Dado que un jefe deja fijo (abducido o cargado) y que ni Relanzo total ni Voltear dado tocan. -1 si no hay.
func fixed_die() -> int:
	if not boss_power_on() or not (BossRules.is_power(boss_rule, "abduction") or BossRules.is_power(boss_rule, "loaded_die")): return -1
	return int(boss_state.get("die", -1))

## Tira los dados de `rolled_ids`. `mode`: "paid" gasta una tirada, "free" es un relanzo libre y "total" es Relanzo total (U09).
func _throw(rolled_ids: Array, kept_ids: Array, mode: String) -> void:
	var free := mode == "free"
	var initial := rolls_made == 0
	var results: Array = []
	# Tutorial, primer encuentro: salen los valores del guion y no se gasta azar de la jugada.
	var scripted: Array = Tutorial.rolls_for(hand, rolls_made, rolled_ids.size()) if tutorial and rival == 0 else []
	var scripted_at := 0
	for die in dice:
		if die.zone == "cup":
			Materials.remember_wood(die, die.value)
			var wanted: int = scripted[scripted_at] if scripted_at < scripted.size() else 0
			scripted_at += 1
			if wanted > 0 and die.faces.has(wanted): die.face_index = die.faces.find(wanted)
			else: die.face_index = rng.randi_range(0, die.faces.size() - 1)
			die.value = DiceState.number_on_face(die, die.face_index)
			die.zone = "reserve"
			results.append({"id": die.id, "face_index": die.face_index, "number": die.value})
	rolls_made += 1
	_apply_boss_roll(rolled_ids, results)
	if free:
		# The roll still counts as made (the hand stops being served) but costs no budget.
		if active_rules().get("free_reroll", false) and not free_reroll_used: free_reroll_used = true
		else: free_reroll_tokens -= 1
		message = "Relanzo libre: no gastó tirada."
	elif mode == "total":
		message = "Relanzo total: los grupos se deshicieron y no se gastó tirada."
	else:
		rolls_left -= 1
		message = "Seleccioná dados para armar un grupo, reservarlos o enviarlos al vaso."
	var event := _record_event(INITIAL_ROLL if initial else REROLL,
		{"rolled_ids": rolled_ids, "kept_ids": kept_ids, "results": results, "roll_number": rolls_made, "free": free or mode == "total"})
	_after_roll(event)
	_wear_coins(rolled_ids.size())

func form_group(ids: Array) -> bool:
	if phase != "play" or rolls_made == 0 or ids.is_empty(): return false
	if not groups.is_empty():
		message = "Solo se anota un grupo por mano."
		return false
	var unique: Dictionary = {}
	for index in ids:
		if not index is int or index < 0 or index >= dice.size() or unique.has(index) or is_grouped(index) or dice[index].zone != "reserve": return false
		unique[index] = true
	if BossRules.abducted(boss_context()) in ids:
		message = "Ese dado fue abducido y no cuenta esta mano."
		return false
	var rules := active_rules()
	var taken := scored_categories()
	var resolved := Rules.resolve_wildcards(dice, ids, rules, taken)
	var cat: String = resolved.category
	if cat.is_empty():
		message = "La selección exacta no forma una combinación. Podés dejarla como sobrantes."
		return false
	if Rules.forbids(boss_context(), cat, rules):
		message = BossRules.forbid_message(boss_context(), cat)
		return false
	if cat in taken:
		message = "%s no se puede anotar dos veces contra el mismo rival." % cat
		return false
	var candidate := {"ids": ids.duplicate(), "category": cat, "locked": false}
	if not resolved.assigned.is_empty(): candidate["assigned"] = resolved.assigned
	if not Rules.validate_groups(dice, groups + [candidate], rules).is_empty(): return false
	groups.append(candidate)
	message = cat + " armado. Se bloquea cuando envíes otros dados al vaso."
	return true

func ungroup(index: int) -> bool:
	if phase != "play" or index < 0 or index >= groups.size() or groups[index].locked: return false
	groups.remove_at(index)
	message = "Grupo desarmado."
	return true

func preview() -> Dictionary:
	if rolls_made == 0: return Rules.finish_score([], false)
	var calculation := Rules.score(dice, groups, passives, impulses, rolls_made == 1, global_points, cup.stickers, sticker_catalog, boss_context(), coin_context())
	if debug_mode and calculation.valid:
		var bonus: int = maxi(0, target() - points - calculation.total)
		if bonus > 0:
			var row := Rules.resolve_group(0, 0, bonus)
			row.merge({"category": "DEBUG · Daño infinito", "ids": [], "die_rows": []})
			calculation.rows.append(row)
			calculation = Rules.finish_score(calculation.rows, calculation.served)
	return calculation

func can_afford(cost: int) -> bool:
	# C19 lets the balance fall to -credit; with no credit this is the old cash >= cost >= 0.
	return debug_mode or (cash - cost >= -credit_limit() and cost >= 0)

# Legacy explicit sticker operations for domain fixtures. Shop purchases use source=shop.
func register_sticker_offer(kind: String, ids: Array, price: Variant) -> String:
	if phase != "shop" or not pending_sticker_pack.is_empty(): return ""
	var data := Stickers.offer(kind, ids, price, sticker_catalog)
	if data.is_empty(): return ""
	sticker_offer_sequence += 1
	var id := str(sticker_offer_sequence)
	sticker_offers[id] = data
	return id

func inspect_sticker_offer(id: String) -> Dictionary:
	return sticker_offers.get(id, {}).duplicate(true)

func buy_sticker_offer(id: String) -> bool:
	if phase != "shop" or not pending_sticker_pack.is_empty() or not sticker_offers.has(id): return false
	var data: Dictionary = sticker_offers[id]
	if data.purchased or not can_afford(data.price) or Stickers.offer(data.kind, data.items, data.price, sticker_catalog).is_empty(): return false
	var upgraded := Stickers.increased(cup.stickers, data.items, sticker_catalog)
	if not upgraded.valid: return false
	if not debug_mode: cash -= data.price
	data.purchased = true
	if data.kind == "choose_one":
		pending_sticker_pack = {"offer_id": id, "kind": data.kind, "items": data.items.duplicate(), "paid": data.price}
		phase = "sticker_choice"
	else:
		cup.stickers = upgraded.levels
	return true

func choose_sticker(id: String) -> bool:
	var gift := perk_is("stickers")
	if (phase != "sticker_choice" and not gift) or pending_sticker_pack.is_empty() or id not in pending_sticker_pack.items: return false
	var upgraded := Stickers.increased(cup.stickers, [id], sticker_catalog)
	if not upgraded.valid: return false
	cup.stickers = upgraded.levels
	if gift:
		_next_sticker_pack()
		return true
	if pending_sticker_pack.get("source", "") == "shop":
		purchase_receipts[pending_sticker_pack.offer_id]["selected"] = [id]
	else: sticker_offers[pending_sticker_pack.offer_id]["selected"] = [id]
	pending_sticker_pack = {}
	phase = "shop"
	return true

func score_hand() -> bool:
	if phase != "play" or rolls_made == 0: return false
	# Dice in the cup still have their last rolled results if the player ends early.
	var calculation := preview()
	if not calculation.valid:
		message = "La mano contiene un grupo inválido; revisá los dados seleccionados."
		return false
	last_score = calculation
	points += last_score.total
	# Oro (7.9, 7.17): +$3 por dado de oro de la combinación en la mano que gana; Yacimiento paga en cada mano.
	var gold := Synergies.gold_cash(dice, combination_row(last_score))
	if gold.now > 0: cash += gold.now
	history.append({"hand": hand, "score": last_score.duplicate(true), "accumulated": points, "gold_now": gold.now, "gold_on_win": gold.on_win})
	for row in last_score.rows:
		if row.get("category", "") in BossRules.CATEGORIES: category_counts[row.category] = int(category_counts.get(row.category, 0)) + 1
	phase = "hand_result"
	message = "Mano anotada en azul."
	var event := _record_event(HAND_SCORED, {"score": last_score, "accumulated": points})
	_add_fact(Achievements.hand_fact(last_score, dice, category_counts.keys()))
	if endless:
		endless_stats.best_hand = maxi(int(endless_stats.best_hand), int(last_score.total))
		endless_stats.total = int(endless_stats.total) + int(last_score.total)
		_endless_fact()
	_after_hand_scored(event)
	var combined := false
	for row in last_score.rows:
		if not row.get("ids", []).is_empty() and row.category != "Sin combinación": combined = true
	Coins.advance(coin_inventory.equipped, "hand_scored")
	Coins.advance(coin_inventory.equipped, "hand_combo" if combined else "hand_plain")
	_after_coin_hand(last_score)
	hand_flags = []
	double_mult = false
	hand_mult_bonus = 0
	hand_points_bonus = 0
	_collect_kiosk_tax()
	boss_shield_active = false # El Escudo (U14) vale una sola mano; la memoria del jefe ya se registró arriba.
	if points < target() and hand >= hand_limit():
		if _survive():
			message = "La calavera se rompió: te queda una mano más."
		else:
			phase = "lost"
			impulses = []
			message = "Se terminaron las manos. El azar se queda con esta."
	return true

## Calavera (C107): al perder el encuentro se rompe una (la primera que esté activa) y da una mano más. Con dos (una
## copiada con la Medalla en blanco) se gasta una por vez. Un jefe que la suspende no la deja salvar.
func _survive() -> bool:
	var active := _active_passives()
	for index in coin_inventory.equipped.size():
		var item: Dictionary = coin_inventory.equipped[index]
		if item.coin_id not in active or Coins.effects(item.coin_id).filter(func(effect): return effect.kind == "survive").is_empty(): continue
		coin_inventory.equipped.remove_at(index)
		Coins.refresh_capacity(coin_inventory)
		bonus_hands += 1
		_add_fact({"kind": "skull"})
		return true
	return false

## Medalla en blanco (C106): al tocarla copia al azar una de las otras medallas equipadas (no icónica, ni otra en
## blanco) y queda convertida en ella, con su estado inicial. El sorteo usa un generador propio (semilla de la jugada
## e instancia), así es siempre el mismo y no toca el azar de la jugada.
func blank_choices(instance_id: int) -> Array:
	var result: Array = []
	for item in coin_inventory.equipped:
		if item.instance_id == instance_id or Coins.iconic(item.coin_id): continue
		if Coins.effects(item.coin_id).any(func(effect): return effect.kind == "blank_copy"): continue
		result.append(item.coin_id)
	return result

func copy_blank(instance_id: int) -> bool:
	if phase in ["menu", "won", "lost", "purchase_target", "sticker_choice", "coin_choice"]: return false
	var found := -1
	for index in coin_inventory.equipped.size():
		var item: Dictionary = coin_inventory.equipped[index]
		if item.instance_id == instance_id and Coins.effects(item.coin_id).any(func(effect): return effect.kind == "blank_copy"): found = index
	if found < 0: return false
	var pool := blank_choices(instance_id)
	if pool.is_empty(): return false
	var generator := RandomNumberGenerator.new()
	generator.seed = hash([run_seed, instance_id, "en blanco"])
	var copied: String = pool[generator.randi_range(0, pool.size() - 1)]
	var item: Dictionary = coin_inventory.equipped[found]
	item.coin_id = copied
	item.state = Coins.initial_state(copied)
	item["copy"] = true
	Coins.refresh_capacity(coin_inventory)
	message = "La medalla en blanco copió %s." % Coins.definition(copied).name
	return true

## La fila de la combinación anotada ({} si la mano fue solo sobrantes).
static func combination_row(score: Dictionary) -> Dictionary:
	for row in score.get("rows", []):
		if not row.get("ids", []).is_empty() and row.get("category", "Sin combinación") in BossRules.CATEGORIES: return row
	return {}

## Dados de la mano ganadora marcados con las sinergias que tuvieron (Fiebre del oro cuenta doble en ellos, 7.15).
func _dice_with_synergy_tags() -> Array:
	var row := combination_row(last_score)
	var tags: Dictionary = {}
	for detail in row.get("die_rows", []): tags[detail.id] = Rules.synergy_tags(detail.get("synergies", []))
	return dice.map(func(die):
		var copy: Dictionary = die.duplicate()
		copy["syn_tags"] = tags.get(die.id, [])
		return copy)

## Medallas de la segunda tanda que actúan al anotar: Fiado cobra, Yerba hace crecer el sticker e Instante guarda las tiradas.
func _after_coin_hand(score: Dictionary) -> void:
	var active := _active_passives()
	var cost := int(CoinEffects.sum_of(active, "hand_cost"))
	if cost > 0: cash -= mini(cost, maxi(cash, 0))
	var combo := "Sin combinación"
	for row in score.rows:
		if not row.get("ids", []).is_empty() and row.category != "Sin combinación": combo = row.category
	for item in coin_inventory.equipped:
		if item.coin_id not in active: continue
		if item.coin_id == "instant": item.state.saved = rolls_left
		for effect in Coins.effects(item.coin_id):
			if effect.kind != "sticker_growth" or thermos_stolen(): continue
			var sticker := Rules.sticker_for(combo)
			if combo == "Sin combinación" or sticker == "" or not Stickers.defined(sticker, sticker_catalog): continue
			item.state[sticker] = int(item.state[sticker]) + 1
			if int(item.state[sticker]) < int(effect.every): continue
			item.state[sticker] = 0
			var grown := Stickers.increased(cup.stickers, [sticker], sticker_catalog)
			if grown.valid:
				cup.stickers = grown.levels
				message = "Yerba: el sticker de %s subió al nivel %d." % [Stickers.NAMES[sticker], int(cup.stickers[sticker])]

## Impuesto al kiosco: $2 por anotación, sin dejar saldo negativo por el cobro.
func _collect_kiosk_tax() -> void:
	if not boss_power_on() or not BossRules.is_power(boss_rule, "kiosk_tax"): return
	var charge := mini(2, maxi(cash, 0))
	cash -= charge
	boss_state.tax = int(boss_state.get("tax", 0)) + charge
	message = "Mano anotada en azul. Impuesto al kiosco: −$%d." % charge

## Solo si todavía falta para el objetivo: al alcanzarlo el encuentro se termina (D24).
func next_hand() -> bool:
	if phase != "hand_result" or hand >= hand_limit() or points >= target(): return false
	hand += 1
	phase = "play"
	start_hand()
	return true

func close_encounter() -> bool:
	if phase != "hand_result" or points < target(): return false
	var cash_before := cash
	var base_reward: int = Campaign.NORMAL_REWARD
	if not campaign.is_empty() and is_boss(): base_reward = level_boss().base_reward
	payout = Rules.reward(cash, points, target(), hand_limit() - hand, base_reward, _active_passives())
	# Cobrador (C54): suma aparte del cobro base, solo si el jefe no la suspende (el cierre ocurre en hand_result).
	var collected := int(CoinEffects.sum_of(_active_passives(), "encounter_cash")) + CoinEffects.cash_per_die(_active_passives(), _dice_with_synergy_tags())
	if collected > 0:
		payout["coins"] = collected
		payout.total += collected
	# Oro de la mano ganadora (lo de Yacimiento ya se cobró al anotar).
	var gold: int = int(history[-1].get("gold_on_win", 0)) if not history.is_empty() else 0
	if gold > 0:
		payout["gold"] = gold
		payout.total += gold
	cash += payout.total
	# El Vendedor (tutorial): al cerrar el encuentro se queda con toda la plata. No da recompensa.
	if boss_power_on() and BossRules.is_power(boss_rule, "cash_drain"):
		payout["drained"] = cash
		cash = 0
	impulses = []
	Coins.advance(coin_inventory.equipped, "encounter_won")
	if is_boss(): Coins.advance(coin_inventory.equipped, "boss_won")
	if not campaign.is_empty(): completed_encounters.append(level_encounters[rival].id)
	if not campaign.is_empty() and is_seed(): _add_fact({"kind": "seed", "cup": cup_kind})
	elif not campaign.is_empty() and is_boss(): _add_fact({"kind": "boss", "id": selected_bosses[str(level_index)]})
	phase = "reward" if has_next_encounter() else "won"
	var broken_ids: Array = []
	for die in dice:
		if die.shell_broken and Gems.REPAIR_COSTS.has(die.shell): broken_ids.append(die.id)
	repair_resolution = {"status": "pending" if not broken_ids.is_empty() else "not_needed",
		"available_ids": broken_ids, "selected_ids": [], "cost": 0,
		"cash_after_reward": cash, "next_phase": phase}
	if not broken_ids.is_empty(): phase = "repair"
	pending_reward = _draw_reward()
	message = ("La Semilla quedó atrás." if is_seed() else "Nivel completado.") if phase == "won" else "Encuentro ganado. Cobro acreditado una sola vez."
	_record_event(ENCOUNTER_CLOSED, {"points": points, "target": target(),
		"reward": payout, "cash_before": cash_before, "cash_after": cash})
	return true

## Lo que quedó de este cobro después de pagar la reparación de gemas (puede ser negativo). Es lo que muestra «+$total».
func net_payout() -> int:
	return int(payout.get("total", 0)) - int(repair_resolution.get("cost", 0))

func repair_quote(ids: Array) -> Dictionary:
	return Gems.repair_quote(dice, ids, {"half": CoinEffects.gem_rule(passives, "repair_half"), "free_one": repair_resolution.get("free_one", false)})

func resolve_repairs(ids: Array) -> bool:
	if phase != "repair" or repair_resolution.get("status", "") != "pending": return false
	for id in ids:
		if not id is int or id not in repair_resolution.available_ids: return false
	var quote := repair_quote(ids)
	if not quote.valid: return false
	for item in quote.items: dice[item.id].shell_broken = false
	if not debug_mode: cash -= quote.cost
	repair_resolution.status = "declined" if ids.is_empty() else "repaired"
	repair_resolution.selected_ids = ids.duplicate()
	repair_resolution.cost = quote.cost
	repair_resolution["cash_after"] = cash
	phase = repair_resolution.next_phase
	message = "Continuás sin reparar." if ids.is_empty() else "Carcasas reparadas por $%d." % quote.cost
	return true

func _generated_shop() -> Dictionary:
	var state := Shop.empty_state()
	var staged_rng: int = rng.state
	if tutorial:
		# Tienda del tutorial: siempre la misma, sin tocar el azar principal (ver `_generated_shop` y `open_shop`).
		var fixed := RandomNumberGenerator.new()
		fixed.seed = Tutorial.SHOP_SEED
		staged_rng = fixed.state
	var serial: int = shop_offer_sequence
	var seen: Array = once_coins_seen.duplicate()
	var elements_only := elements_only_shop()
	for section in Shop.SECTIONS:
		var tables: Dictionary = elements_only_tables() if section == "components" and elements_only else shop_tables
		var generated := Shop.generate(section, tables, sticker_catalog, passives, staged_rng, serial, seen, [] if tutorial else unlocked_coins)
		if not generated.valid: return {"valid": false}
		state[section] = generated.section
		staged_rng = generated.rng_state
		serial = generated.sequence
		seen = generated.once_seen
	# Tutorial: componentes siempre trae Hierro y Fuego, para armar y explicar la sinergia Forja con el Dado 1.
	if tutorial:
		state.components.slots = [
			{"kind": "material", "price": 3, "effect": {"id": "steel"}, "offer_id": "tutorial_steel"},
			{"kind": "element", "price": 3, "effect": {"id": "fire"}, "offer_id": "tutorial_fire"}]
	# Vasos con mejoras de arranque: componentes cerrada. Se sortea igual (las demás secciones salen como con el de
	# cuero) y se vacían sus lugares.
	# Tema 7 (7.10, 7.14): con esos vasos, la tienda después del jefe abre componentes, pero solo con elementos.
	if components_closed() and not elements_only: state.components.slots = state.components.slots.map(func(_offer): return {})
	return {"valid": true, "state": state, "rng_state": staged_rng, "sequence": serial, "once_seen": seen}

## La sección de componentes de la tienda está cerrada y los jefes no dan gema (Cups.components_shop).
func components_closed() -> bool:
	return not Cups.components_shop(cup_kind)

## Tienda después de un jefe con un vaso de mejoras de arranque (tema 7, decisiones 7.10 y 7.14): componentes abre y vende
## solo elementos, para poder armar sinergias. Con el vaso de cuero no cambia nada. Mientras dura esa visita, `rival`
## sigue siendo el jefe vencido.
func elements_only_shop() -> bool:
	return components_closed() and not campaign.is_empty() and is_boss(rival)

## Tablas de la tienda con solo los elementos en componentes.
func elements_only_tables() -> Dictionary:
	var tables := shop_tables.duplicate(true)
	tables.components = tables.get("components", []).filter(func(offer): return offer.get("kind", "") == "element")
	return tables

## Tienda de la mano con el maletín (antes de La Semilla): se queda solo el primer ítem de cada sección. En la visita
## gratis cuestan 0; las tandas nuevas que trae el restock tienen su precio normal.
static func seed_shop_cut(state: Dictionary) -> Dictionary:
	var result := state.duplicate(true)
	for section in Shop.SECTIONS:
		var slots: Array = result[section].slots
		for index in range(1, slots.size()): slots[index] = {}
	return result

## Ids de las ofertas en pie de la tienda (para marcar el regalo de la mano).
static func offer_ids(state: Dictionary) -> Array:
	var result: Array = []
	for section in Shop.SECTIONS:
		for offer in state.get(section, {}).get("slots", []):
			if not offer.is_empty(): result.append(offer.offer_id)
	return result

## Precio que se cobra por una oferta en esta visita: $0 si es un regalo de la mano; si no, con descuentos de monedas.
func charged_price(offer: Dictionary) -> int:
	if offer.get("offer_id", "") in shop_gifts: return 0
	return offer_price(offer.get("price", 0), offer.get("kind") == "coin")

## Pantalla de selección de encuentro (D20). «level_intro»: al empezar un nivel, con el primer encuentro preparado y la
## tienda cerrada. «lobby»: entre dos encuentros del mismo nivel, después del cobro; `rival` sigue siendo el encuentro
## ganado y la tienda se puede visitar una vez.
## Después de vencer al jefe la próxima parada es sí o sí la tienda (pedido del autor, 25/11/2026): el cobro del jefe
## entra directo a la tienda; al salir queda la selección con el primer encuentro del nivel siguiente.
const SHOP_AFTER_BOSS := true

func in_lobby() -> bool:
	return phase in ["level_intro", "lobby"]

## Índice (en el nivel actual) del encuentro que se juega desde la selección; -1 si es el primero del nivel siguiente.
func lobby_next_index() -> int:
	if phase == "level_intro": return rival
	return rival + 1 if rival + 1 < level_encounters.size() else -1

## La tienda solo se abre desde la selección entre encuentros, nunca antes del primer encuentro de un nivel, ni después
## de haber salido de ella o de saltear sin una visita ganada.
func shop_available() -> bool:
	return phase == "lobby" and not shop_closed

## Saltear (D22): solo los rivales comunes, desde la selección. Devuelve el índice que se saltearía, o -1.
func _skip_index() -> int:
	if tutorial or not in_lobby(): return -1
	if phase == "level_intro": return rival if level_encounters[rival].kind == "normal" else -1
	var index := lobby_next_index()
	if index < 0: return 0 if has_next_level() else -1
	return index if level_encounters[index].kind == "normal" else -1

## Ventaja que se cobra al saltear el próximo encuentro (id de SkipPerks), o "" si no se puede saltear.
func skip_perk_preview() -> String:
	var index := _skip_index()
	if index < 0: return ""
	var level := level_index + (1 if phase == "lobby" and lobby_next_index() < 0 else 0)
	return SkipPerks.draw_kind(shop_tables, sticker_catalog, SkipPerks.generator(run_seed, level, index, "tipo"))

func can_skip() -> bool:
	return skip_perk_preview() != ""

## Saltea el próximo rival: sin cobro, sin recompensa y sin tienda nueva (una visita ganada y todavía sin usar se
## conserva). Queda en la fase «perk» hasta resolver la ventaja.
func skip_encounter() -> bool:
	var kind := skip_perk_preview()
	if kind == "": return false
	var visit_open := shop_available()
	if phase == "lobby" and not _advance_encounter(): return false
	shop_closed = not visit_open
	var id: String = level_encounters[rival].id
	skipped_encounters.append(id)
	if not campaign.is_empty(): completed_encounters.append(id)
	phase = "perk"
	pending_perk = {"kind": kind, "level": level_index, "index": rival, "step": 0}
	message = "Salteaste al rival. Premio: %s." % SkipPerks.NAMES[kind]
	_open_perk()
	return true

func perk_is(kind: String) -> bool:
	return phase == "perk" and pending_perk.get("kind", "") == kind

## Sortea lo que trae la ventaja (la plata espera a «Continuar»).
func _open_perk() -> void:
	var kind: String = pending_perk.kind
	var rng_perk := SkipPerks.generator(run_seed, level_index, rival, "premio" + _perk_round_tag())
	match kind:
		"stickers": _open_sticker_pack()
		"medal", "uses":
			var drawn := SkipPerks.draw_coins(kind, shop_tables, passives, once_coins_seen, unlocked_coins, rng_perk)
			once_coins_seen = drawn.once_seen
			if drawn.items.is_empty():
				_finish_perk()
				return
			var size: String = SkipPerks.COIN_PACKS[kind]
			var picks: int = Shop.COIN_PACK_SIZES[size].picks
			pending_coin_pack = {"offer_id": "saltear_%d_%d" % [level_index, rival], "size": size, "paid": 0, "items": drawn.items,
				"picks": picks, "picks_left": picks, "received": [], "received_instances": []}
			_settle_coin_pack()
		"dice":
			var choices: Array = []
			var kinds: Array = ["global", "face"]
			while kinds.size() < SkipPerks.DICE_OPTIONS: kinds.append(["global", "face"][rng_perk.randi_range(0, 1)])
			var state := rng_perk.state
			var seen: Array = []
			for offer_kind in kinds:
				# Sin dos opciones iguales (con tablas chicas se corta tras unos intentos).
				for attempt in range(30):
					var drawn := _draw_number_offer(offer_kind, state)
					if drawn.is_empty(): break
					state = drawn.state
					var key := [offer_kind, drawn.offer.effect]
					if key in seen: continue
					seen.append(key)
					drawn.offer["offer_id"] = "saltear_%d_%d_%d" % [level_index, rival, choices.size()]
					choices.append(drawn.offer)
					break
			if choices.is_empty():
				_finish_perk()
				return
			pending_reward = {"section": "numbers", "offer": {}, "choices": choices, "target": {}, "source": "skip", "picks_left": mini(SkipPerks.DICE_PICKS, choices.size())}

func _open_sticker_pack() -> void:
	var rng_pack := SkipPerks.generator(run_seed, level_index, rival, "paquete %d" % pending_perk.step + _perk_round_tag())
	var items := SkipPerks.draw_stickers(sticker_catalog, rng_pack)
	pending_sticker_pack = {"offer_id": "saltear_%d_%d_%d%s" % [level_index, rival, pending_perk.step, _perk_round_tag()], "kind": "choose_one",
		"items": _with_pack_extras(items, rng_pack), "paid": 0, "source": "skip"}

## Mazo marcado (C105): una opción más por copia en cada paquete de stickers a elegir, sin repetir las que ya trae.
## Usa el generador que se le pasa (propio del paquete), nunca el azar principal.
func _with_pack_extras(items: Array, generator: RandomNumberGenerator) -> Array:
	var result: Array = items.duplicate()
	var pool: Array = SkipPerks.defined_stickers(sticker_catalog).filter(func(id): return id not in result)
	for extra in int(CoinEffects.sum_of(passives, "pack_options")):
		if pool.is_empty(): break
		result.append(pool.pop_at(generator.randi_range(0, pool.size() - 1)))
	return result

func _next_sticker_pack() -> void:
	pending_perk.step += 1
	if pending_perk.step >= SkipPerks.STICKER_PACKS: _finish_perk()
	else: _open_sticker_pack()

## «Continuar» de la ventaja en plata.
func claim_cash_perk() -> bool:
	if not perk_is("cash"): return false
	cash += SkipPerks.CASH
	_finish_perk()
	return true

## Deja lo que se está ofreciendo: un paquete de stickers (sigue el otro) o todo lo que falte elegir.
func skip_perk() -> bool:
	if phase != "perk" or pending_perk.kind == "cash": return false
	if pending_perk.kind == "stickers": _next_sticker_pack()
	else: _finish_perk()
	return true

## Tercero en discordia (C102): la ventaja se cobra una vez más por copia. La primera vuelta usa los sorteos de
## siempre; las siguientes, sorteos propios (" vuelta N").
func perk_rounds() -> int:
	return 1 + int(CoinEffects.sum_of(passives, "skip_rounds"))

func _perk_round_tag() -> String:
	var round := int(pending_perk.get("round", 0))
	return "" if round == 0 else " vuelta %d" % round

func _finish_perk() -> void:
	if not pending_perk.is_empty() and int(pending_perk.get("round", 0)) + 1 < perk_rounds():
		pending_perk["round"] = int(pending_perk.get("round", 0)) + 1
		pending_perk["step"] = 0
		pending_reward = {}
		pending_coin_pack = {}
		pending_sticker_pack = {}
		message = "Tercero en discordia: la ventaja se cobra otra vez."
		_open_perk()
		return
	pending_perk = {}
	pending_reward = {}
	pending_coin_pack = {}
	pending_sticker_pack = {}
	phase = "lobby"
	message = "Elegí: seguir jugando o pasar por la tienda."

## Hay una recompensa o unas mejoras de ventaja para elegir.
func _reward_open() -> bool:
	return not pending_reward.is_empty() and (phase == "bonus" or perk_is("dice"))

## Del cobro (+$total) a la selección de encuentro. La reparación, si hacía falta, ya pasó antes del cobro.
func continue_after_reward() -> bool:
	if phase != "reward" or not has_next_encounter(): return false
	var after_boss: bool = is_boss(rival)
	# Primero la recompensa del encuentro (si hay): se toma o se deja y después sigue el camino de siempre.
	if not pending_reward.is_empty():
		phase = "bonus"
		message = "Recompensa: elegí una gratis o dejala." if pending_reward.has("choices") else "Recompensa: tomala gratis o dejala."
		return true
	return _leave_reward(after_boss)

## Después del cobro (y de la recompensa): selección de encuentro, o la tienda sí o sí tras un jefe.
func _leave_reward(after_boss: bool) -> bool:
	if rival + 1 >= level_encounters.size() and not SHOP_AFTER_BOSS: return _advance_encounter()
	phase = "lobby"
	message = "Elegí: jugar contra el siguiente rival o pasar por la tienda."
	# Tras el jefe no se elige: se entra a la tienda (si no se pudiera abrir, queda la selección con la tienda a mano).
	if after_boss: open_shop()
	return true

## Sortea la recompensa del encuentro recién ganado con un azar propio (semilla de la partida, nivel y encuentro): no
## toca el azar de los dados ni de la tienda, y es la misma al recargar. Sin tablas (partida sin balance) no hay.
func _draw_reward() -> Dictionary:
	if tutorial or not has_next_encounter(): return {}
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([run_seed, level_index, rival, "recompensa"])
	var boss: bool = is_boss()
	if not boss:
		var choices := _draw_number_choices(draw.state)
		if choices.is_empty(): return {}
		return {"section": "numbers", "offer": {}, "choices": choices, "target": {}, "source": "rival"}
	var gems: Array = shop_tables.get("gems", [])
	if gems.is_empty() or components_closed(): return {}
	var offer: Dictionary = _bagged_gem(gems)
	offer.erase("weight")
	offer["offer_id"] = "recompensa_%d_%d" % [level_index, rival]
	# Con los cinco dados engemados el premio se elige: la gema o una medalla rara (04/12/2026).
	if dice.all(func(die): return die.get("shell", "") != ""):
		var medal := _draw_reward_medal(draw)
		if not medal.is_empty(): return {"section": "components", "offer": {}, "choices": [offer, medal], "target": {}, "source": "boss"}
	return {"section": "components", "offer": offer, "target": {}, "source": "boss"}

## Gemas sin repetir (04/12/2026): salen en tandas de las cuatro, mezcladas por la semilla; ningún tipo vuelve hasta
## que salieron todos. El número de premio cuenta un jefe por nivel, más La Semilla.
func _bagged_gem(gems: Array) -> Dictionary:
	var number: int = level_index + (1 if is_seed() or level_index > 6 else 0)
	var order := RandomNumberGenerator.new()
	order.seed = hash([run_seed, number / gems.size(), "bolsa de gemas"])
	var bag: Array = gems.duplicate(true)
	for i in range(bag.size() - 1, 0, -1):
		var j := order.randi_range(0, i)
		var swap = bag[i]
		bag[i] = bag[j]
		bag[j] = swap
	return bag[number % bag.size()]

## Una medalla rara para el premio de jefe: las que no tenés, o una repetida si es de las que se pueden repetir.
func _draw_reward_medal(draw: RandomNumberGenerator) -> Dictionary:
	var pool: Array = []
	for item in shop_tables.get("coins", []):
		var id: String = item.effect.coin_id
		var data := Coins.definition(id)
		if data.type != "passive" or data.rarity != "rare" or Coins.once_per_run(id): continue
		if Coins.locked(id) and id not in unlocked_coins: continue
		if id in passives and id not in Coins.REPEATABLE_REWARD: continue
		pool.append(id)
	if pool.is_empty(): return {}
	var chosen: String = pool[draw.randi_range(0, pool.size() - 1)]
	return {"kind": "coin", "price": 0, "effect": {"coin_id": chosen, "repeat": true}, "offer_id": "recompensa_%d_%d_medalla" % [level_index, rival]}

## Una mejora de número y un cambio de cara, en ese orden, cada uno sorteado entre los de su tipo con los pesos de rareza.
func _draw_number_choices(state: int) -> Array:
	var result: Array = []
	var next_state := state
	# Yunta (C100): una mejora de número más por copia, distinta de las anteriores.
	var kinds: Array = ["global", "face"]
	for extra in int(CoinEffects.sum_of(passives, "reward_options")): kinds.append("global")
	var seen: Array = []
	for index in kinds.size():
		var kind: String = kinds[index]
		for attempt in range(30 if index >= 2 else 1):
			var drawn := _draw_number_offer(kind, next_state)
			if drawn.is_empty(): break
			next_state = drawn.state
			if [kind, drawn.offer.get("effect")] in seen: continue
			seen.append([kind, drawn.offer.get("effect")])
			drawn.offer["offer_id"] = "recompensa_%d_%d_%s" % [level_index, rival, kind] if index < 2 else "recompensa_%d_%d_%d" % [level_index, rival, index]
			result.append(drawn.offer)
			break
	return result

## {"offer", "state"} de una mejora del tipo pedido; {} si no hay tablas.
func _draw_number_offer(kind: String, state: int) -> Dictionary:
	var pool: Array = shop_tables.get("numbers", []).filter(func(item): return item is Dictionary and item.get("kind") == kind)
	if pool.is_empty(): return {}
	var weights: Dictionary = shop_tables.get("numeric_rarity_weights", {}).duplicate()
	for rarity in weights.keys():
		if not pool.any(func(item): return item.get("rarity") == rarity): weights.erase(rarity)
	var tables: Dictionary = shop_tables.duplicate()
	tables["numbers"] = pool
	tables["numeric_rarity_weights"] = weights
	var generated := Shop.generate("numbers", tables, sticker_catalog, passives, state, 0)
	if not generated.get("valid", false) or generated.section.slots[0].is_empty(): return {}
	return {"offer": generated.section.slots[0], "state": generated.rng_state}

## Elige cuál de las dos recompensas del rival tomar; se puede cambiar de idea mientras no se tome.
func choose_reward(index: int) -> bool:
	if not _reward_open() or index < 0 or index >= pending_reward.get("choices", []).size(): return false
	var chosen: Dictionary = pending_reward.choices[index]
	if pending_reward.offer == chosen: return true
	pending_reward.offer = chosen.duplicate(true)
	if pending_reward.source == "boss": pending_reward.section = reward_section(chosen)
	pending_reward.target = {}
	return true

func set_reward_target(target: Dictionary) -> bool:
	if not _reward_open() or pending_reward.offer.is_empty(): return false
	# El número lo elige quien juega (mejora global: a qué número; cambio de cara: qué número queda); sin elegir vale el sorteado.
	if target.has("number") and (not target.number is int or target.number < 1 or target.number > 6): return false
	if pending_reward.offer.get("kind") == "global":
		if not target.has("number"): return false
		pending_reward.target = {"number": target.number}
		return true
	if pending_reward.offer.get("kind") == "coin":
		if not coin_inventory.equipped.any(func(item): return item.instance_id == target.get("replace", -1)): return false
		pending_reward.target = {"replace": target.replace}
		return true
	var id = target.get("die_id")
	if not id is int or id < 0 or id >= dice.size(): return false
	if target.has("face_index") and (not target.face_index is int or target.face_index < 0 or target.face_index >= 6): return false
	pending_reward.target = target.duplicate(true)
	return true

## Sección con la que se valida y aplica una opción de premio: la medalla va con las medallas.
static func reward_section(offer: Dictionary) -> String:
	return "coins" if offer.get("kind") == "coin" else "components"

## La oferta elegida con el número que eligió quien juega (la mejora global y el cambio de cara); la sorteada, si no eligió.
func reward_offer() -> Dictionary:
	var offer: Dictionary = pending_reward.offer
	var number = pending_reward.target.get("number")
	if number is int and offer.get("kind") in ["global", "face"] and offer.effect.number != number:
		offer = offer.duplicate(true)
		offer.effect.number = number
	return offer

## Lo que haría tomar la recompensa con el dado (y la cara) elegidos; gratis.
func reward_preview() -> Dictionary:
	if not _reward_open(): return Purchases.error("invalid_context", "No hay una recompensa pendiente.")
	if pending_reward.offer.is_empty(): return Purchases.error("invalid_target", "Elegí una de las dos recompensas.")
	return Purchases.prepare(pending_reward.section, reward_offer(), pending_reward.target, dice, global_points, cup.stickers, sticker_catalog, coin_inventory, coin_instance_sequence, cash, debug_mode, credit_limit(), 0)

func take_reward() -> Dictionary:
	var plan := reward_preview()
	if not plan.ok: return plan
	_apply_changes(plan.changes)
	if pending_reward.source == "skip":
		pending_reward.choices.erase(pending_reward.offer)
		pending_reward.offer = {}
		pending_reward.target = {}
		pending_reward.picks_left -= 1
		if pending_reward.picks_left <= 0 or pending_reward.choices.is_empty(): _finish_perk()
		return plan.duplicate(true)
	var after_boss: bool = pending_reward.source == "boss"
	pending_reward = {}
	_leave_reward(after_boss)
	message = "Recompensa tomada."
	return plan.duplicate(true)

func skip_reward() -> bool:
	if not _reward_open(): return false
	if pending_reward.source == "skip":
		_finish_perk()
		return true
	var after_boss: bool = pending_reward.source == "boss"
	pending_reward = {}
	_leave_reward(after_boss)
	message = "Dejaste la recompensa."
	return true

## Jugar el encuentro que muestra la selección. Si el siguiente es de otro nivel, se entra al nivel y se juega enseguida.
func play_next() -> bool:
	if phase == "level_intro": return begin_level()
	if phase != "lobby": return false
	var new_level := rival + 1 >= level_encounters.size()
	if not _advance_encounter(): return false
	if new_level and phase == "level_intro": begin_level()
	return true

## Salir de la tienda a la selección de encuentro, sin avanzar. No se puede volver a entrar hasta ganar otro encuentro.
func exit_shop() -> bool:
	if phase != "shop" or not has_next_encounter(): return false
	phase = "lobby"
	shop_closed = true
	message = "La tienda cerró. Vuelve después de tu próxima victoria."
	return true

## Se abre desde la selección (`lobby`) o, como antes, desde el cobro (`reward`, lo usan las pruebas), y genera el
## stock de esa visita.
func open_shop() -> bool:
	if phase not in ["reward", "lobby"] or (phase == "lobby" and shop_closed): return false
	# Abrir desde el cobro (camino viejo, lo usan las pruebas) deja la recompensa sin tomar.
	if phase == "reward": pending_reward = {}
	var from_lobby := phase == "lobby"
	var generated := _generated_shop()
	if not generated.valid: return false
	shop_state = generated.state if not is_seed_shop_visit() else seed_shop_cut(generated.state)
	shop_gifts = offer_ids(shop_state) if is_seed_shop_visit() else []
	if not tutorial: rng.state = generated.rng_state
	else: cash = Tutorial.SHOP_CASH
	shop_offer_sequence = generated.sequence
	once_coins_seen = generated.once_seen
	phase = "shop"
	impulses = []
	visit_discount = 0.0
	reroll_prices = restock_start()
	free_renewals = int(CoinEffects.sum_of(passives, "free_renewals"))
	if from_lobby: message = "Comprá mejoras. Al salir, la tienda se cierra."
	return true

func generate_offers() -> bool:
	# Initial generation only. Renewals must use the paid per-section operation.
	if phase != "shop" or not shop_state.is_empty(): return false
	var generated := _generated_shop()
	if not generated.valid: return false
	shop_state = generated.state
	rng.state = generated.rng_state
	shop_offer_sequence = generated.sequence
	once_coins_seen = generated.once_seen
	return true

func inspect_shop_offer(section: String, id: String) -> Dictionary:
	for offer in shop_state.get(section, {}).get("slots", []):
		if offer.get("offer_id", "") == id: return offer.duplicate(true)
	return {}

## Renovación (04/12/2026): un solo precio para toda la tienda, que arranca en $2 y se duplica con cada renovación paga
## de la visita, hasta $256. Todas las secciones guardan el mismo número.
const RESTOCK_START := 2
const RESTOCK_MAX := 256

static func restock_start() -> Dictionary:
	var result: Dictionary = {}
	for section in Shop.RENEWABLE: result[section] = RESTOCK_START
	return result

func renewal_price(section: String) -> int:
	# A free renewal (C21/U06) costs nothing; otherwise the section counter, with C45 discount.
	if free_renewals > 0: return 0
	return offer_price(reroll_prices.get(section, 1))

func refresh_shop(section: String = "coins") -> bool:
	var price := renewal_price(section)
	if is_seed_shop_visit(): return false # la mano con el maletín solo tiene restock completo (restock_seed_shop)
	if phase != "shop" or not can_afford(price) or not shop_state.has(section) or not reroll_prices.has(section): return false
	if section == "components" and components_closed() and not elements_only_shop(): return false
	var tables: Dictionary = elements_only_tables() if section == "components" and elements_only_shop() else shop_tables
	var generated := Shop.generate(section, tables, sticker_catalog, passives, rng.state, shop_offer_sequence, once_coins_seen)
	if not generated.valid or not generated.section.configured: return false
	if free_renewals > 0: free_renewals -= 1
	else:
		if not debug_mode: cash -= price
		for other in reroll_prices: reroll_prices[other] = mini(int(reroll_prices[other]) * 2, RESTOCK_MAX)
	shop_state[section] = generated.section
	rng.state = generated.rng_state
	shop_offer_sequence = generated.sequence
	once_coins_seen = generated.once_seen
	message = "Sección renovada."
	return true

## Restock de la mano con el maletín: otra tanda de un ítem por sección, ya sin regalo. Cuesta siempre lo mismo
## (Campaign.SEED_SHOP_RESTOCK_PRICE), sin descuentos ni renovaciones gratis de monedas.
func restock_seed_shop() -> bool:
	if phase != "shop" or not is_seed_shop_visit() or not can_afford(Campaign.SEED_SHOP_RESTOCK_PRICE): return false
	var generated := _generated_shop()
	if not generated.valid: return false
	shop_state = seed_shop_cut(generated.state)
	shop_gifts = []
	rng.state = generated.rng_state
	shop_offer_sequence = generated.sequence
	once_coins_seen = generated.once_seen
	if not debug_mode: cash -= Campaign.SEED_SHOP_RESTOCK_PRICE
	message = "La mano trajo otra tanda: esta ya se paga."
	return true

func commit_shop_offer(section: String, id: String) -> bool:
	# Stock boundary used by an already validated purchase commit.
	if phase != "shop" or id == "": return false
	var slots: Array = shop_state.get(section, {}).get("slots", [])
	for i in range(slots.size()):
		if slots[i].get("offer_id", "") == id:
			slots[i] = {}
			return true
	return false

func _purchase_plan(section: String, offer: Dictionary, target: Dictionary) -> Dictionary:
	var price: int = charged_price(offer) if offer.get("price") is int else -1
	return Purchases.prepare(section, offer, target, dice, global_points, cup.stickers, sticker_catalog, coin_inventory, coin_instance_sequence, cash, debug_mode, credit_limit(), price)

func begin_purchase(section: String, id: String) -> Dictionary:
	if phase != "shop" or not pending_sticker_pack.is_empty(): return Purchases.error("invalid_context", "Terminá la acción pendiente antes de comprar.")
	var offer := inspect_shop_offer(section, id)
	if not Purchases.valid_offer(section, offer, sticker_catalog): return Purchases.error("invalid_offer", "La oferta ya no está disponible.")
	if offer.kind not in Purchases.TARGETED: return purchase_offer(section, id)
	if not can_afford(charged_price(offer)): return Purchases.error("insufficient_funds", "No alcanza la plata para esta compra.")
	pending_purchase = {"section": section, "offer_id": id, "offer": offer, "target": {}}
	phase = "purchase_target"
	return {"ok": true, "code": "target_required", "message": "Elegí el dado" + (" y la cara." if offer.kind == "face" else "."), "cost": charged_price(offer)}

func set_purchase_target(target: Dictionary) -> bool:
	if phase != "purchase_target": return false
	var id = target.get("die_id")
	if not id is int or id < 0 or id >= dice.size(): return false
	if target.has("face_index") and (not target.face_index is int or target.face_index < 0 or target.face_index >= 6): return false
	pending_purchase.target = target.duplicate(true)
	return true

func purchase_preview() -> Dictionary:
	if phase != "purchase_target" or pending_purchase.is_empty(): return Purchases.error("invalid_context", "No hay una compra pendiente.")
	var offer := inspect_shop_offer(pending_purchase.section, pending_purchase.offer_id)
	if offer != pending_purchase.offer: return Purchases.error("stale_offer", "La oferta cambió; cancelá y elegila de nuevo.")
	return _purchase_plan(pending_purchase.section, offer, pending_purchase.target)

func cancel_purchase() -> bool:
	if phase != "purchase_target": return false
	pending_purchase = {}
	phase = "shop"
	return true

func confirm_purchase() -> Dictionary:
	var plan := purchase_preview()
	if not plan.ok: return plan
	return _commit_purchase(pending_purchase.section, pending_purchase.offer, plan)

func purchase_offer(section: String, id: String) -> Dictionary:
	if phase != "shop" or not pending_sticker_pack.is_empty(): return Purchases.error("invalid_context", "Terminá la acción pendiente antes de comprar.")
	var offer := inspect_shop_offer(section, id)
	var plan := _purchase_plan(section, offer, {})
	if not plan.ok: return plan
	return _commit_purchase(section, offer, plan)

## Aplica los cambios de un plan de compra o de recompensa (dado, mejoras, monedas, stickers). No cobra ni toca stock.
func _apply_changes(updates: Dictionary) -> void:
	if updates.has("die_fields"): dice[updates.die_id].merge(updates.die_fields.duplicate(true), true)
	if updates.has("global_points"): global_points = updates.global_points
	if updates.has("coin_inventory"):
		coin_inventory = updates.coin_inventory
		coin_instance_sequence = updates.coin_sequence
	if updates.has("stickers"): cup.stickers = updates.stickers
	if updates.has("resale"): cash += int(updates.resale)

func _commit_purchase(section: String, offer: Dictionary, plan: Dictionary) -> Dictionary:
	# No awaits: validation, effect, payment and stock consumption form one commit.
	var updates: Dictionary = plan.changes
	_apply_changes(updates)
	if not debug_mode: cash -= plan.cost
	phase = "shop"
	commit_shop_offer(section, offer.offer_id)
	if section == "coins": shop_state = Shop.clean_passive_offers(shop_state, passives)
	purchase_receipts[offer.offer_id] = {"section": section, "offer": offer.duplicate(true), "target": pending_purchase.get("target", {}).duplicate(true), "paid": plan.cost}
	pending_purchase = {}
	if updates.has("pending_pack"):
		pending_sticker_pack = updates.pending_pack.duplicate(true)
		var extra_rng := RandomNumberGenerator.new()
		extra_rng.seed = hash([run_seed, str(pending_sticker_pack.get("offer_id", "")), "mazo marcado"])
		pending_sticker_pack["items"] = _with_pack_extras(pending_sticker_pack.items, extra_rng)
		phase = "sticker_choice"
	if updates.has("pending_coin_pack"):
		pending_coin_pack = updates.pending_coin_pack.duplicate(true)
		phase = "coin_choice"
		_settle_coin_pack()
	message = plan.message
	last_purchase_result = plan.duplicate(true)
	return plan.duplicate(true)

## Paquete de monedas (D15). Para cada moneda que falta elegir: si entra directo, o qué monedas propias del mismo tipo
## se pueden reemplazar (`replace`, ids de instancia) y cuáles se ven pero no se pueden sacar (`blocked`).
func coin_choice_options() -> Array:
	var result: Array = []
	if pending_coin_pack.is_empty(): return result
	for id in pending_coin_pack.items:
		if id in pending_coin_pack.received: continue
		var data := Coins.definition(id)
		var same_type: Array = coin_inventory.equipped if data.type == "passive" else coin_inventory.consumables
		var direct := Coins.can_store(coin_inventory, id)
		var replace: Array = []
		var blocked: Array = []
		for item in same_type:
			if item.instance_id in pending_coin_pack.received_instances: continue
			if Coins.can_replace(coin_inventory, item.instance_id, id): replace.append(item.instance_id)
			else: blocked.append(item.instance_id)
		result.append({"id": id, "direct": direct, "replace": replace, "blocked": blocked})
	return result

## Elige una moneda del paquete. Si no hay lugar hay que decir cuál se reemplaza (por instancia): una sola operación
## que aplica la elección y el reemplazo juntos, y la que sale paga su reventa.
func choose_coin(id: String, replace_instance_id: int = 0) -> bool:
	if (phase != "coin_choice" and phase != "perk") or pending_coin_pack.is_empty() or id not in pending_coin_pack.items or id in pending_coin_pack.received: return false
	var data := Coins.definition(id)
	var direct := Coins.can_store(coin_inventory, id)
	if not direct:
		if replace_instance_id == 0 or replace_instance_id in pending_coin_pack.received_instances or not Coins.can_replace(coin_inventory, replace_instance_id, id):
			message = "No hay lugar para esa %s: elegí cuál de las tuyas reemplazar." % Coins.noun(id)
			return false
		var list: Array = coin_inventory.equipped if data.type == "passive" else coin_inventory.consumables
		for i in range(list.size()):
			if list[i].instance_id == replace_instance_id:
				cash += Coins.definition(list[i].coin_id).resale
				list.remove_at(i)
				break
	coin_instance_sequence += 1
	var item := Coins.instance(id, coin_instance_sequence)
	if data.type == "passive": coin_inventory.equipped.append(item)
	else: coin_inventory.consumables.append(item)
	Coins.refresh_capacity(coin_inventory)
	pending_coin_pack.received.append(id)
	pending_coin_pack.received_instances.append(item.instance_id)
	pending_coin_pack.picks_left -= 1
	message = "Recibiste %s." % data.name
	_settle_coin_pack()
	return true

## Cierra el paquete cuando se eligió todo o cuando ya no queda ninguna elección legal (nunca deja la partida trabada).
func _settle_coin_pack() -> void:
	if pending_coin_pack.is_empty(): return
	var legal := coin_choice_options().filter(func(option): return option.direct or not option.replace.is_empty())
	if pending_coin_pack.picks_left > 0 and not legal.is_empty(): return
	if purchase_receipts.has(pending_coin_pack.offer_id): purchase_receipts[pending_coin_pack.offer_id]["selected"] = pending_coin_pack.received.duplicate()
	if pending_coin_pack.picks_left > 0: message = "No quedan elecciones posibles: el paquete se cierra."
	pending_coin_pack = {}
	if phase == "perk": _finish_perk()
	else: phase = "shop"

func buy(slot: int, expected_offer_id: String = "") -> bool:
	if phase != "shop" or slot < 0 or slot >= offers.size(): return false
	var offer: Dictionary = shop_state.coins.slots[slot]
	if offer.is_empty() or offer.get("kind") != "coin": return false
	if expected_offer_id != "" and offer.offer_id != expected_offer_id: return false
	return purchase_offer("coins", offer.offer_id).ok

func sell(coin: String) -> bool:
	if phase != "shop": return false
	var data := Coins.definition(coin)
	if data.is_empty(): return false
	if coin in passives:
		if not Coins.can_remove(coin_inventory, coin):
			message = "No podés vender esta %s: quedarían más %s que ranuras." % [Coins.noun(coin), Coins.overflow_noun(coin)]
			return false
		coin_inventory.equipped.remove_at(passives.find(coin))
		Coins.refresh_capacity(coin_inventory)
	elif coin in Coins.ids(coin_inventory.consumables):
		coin_inventory.consumables.remove_at(Coins.ids(coin_inventory.consumables).find(coin))
	else: return false
	cash += data.resale
	message = "%s vendida." % Coins.noun(coin).capitalize()
	return true

## Salir de la tienda y pasar directo al siguiente encuentro (el camino de antes de D20; lo usan las pruebas).
func leave_shop() -> bool:
	if not exit_shop(): return false
	return _advance_encounter()

func skip_shop() -> bool:
	if phase != "reward" or not has_next_encounter(): return false
	return _advance_encounter()

func _advance_encounter() -> bool:
	pending_reward = {}
	if rival == level_encounters.size() - 1:
		level_index += 1
		_enter_campaign_level()
		return true
	rival += 1
	phase = "play"
	if is_seed(): boss_rule = Campaign.seed_rule(campaign, selected_bosses, run_seed)
	_start_encounter()
	if is_seed(): message = "La Semilla: %s" % BossRules.description(boss_rule)
	return true

## `target` es el dado elegido para las monedas que lo piden (Voltear dado); las demás lo ignoran.
func use_consumable(index: int = 0, target: int = -1) -> bool:
	if index < 0 or index >= coin_inventory.consumables.size(): return false
	var id: String = coin_inventory.consumables[index].coin_id
	if not Coins.can_use(id, phase): return false
	if BossRules.suspended(boss_context(), "coin", id): return false
	var data := Coins.definition(id)
	var effect: Dictionary = data.effects[0]
	match effect.kind:
		"use_reroll_all":
			if phase != "play" or rolls_made == 0: return false
			var fixed := fixed_die()
			var rolled_ids: Array = []
			var kept_ids: Array = []
			for die in dice:
				if die.id == fixed: kept_ids.append(die.id)
				else: rolled_ids.append(die.id)
			groups = []
			for die_id in rolled_ids: dice[die_id].zone = "cup"
			_throw(rolled_ids, kept_ids, "total")
		"use_flip_die":
			if target < 0 or target >= dice.size() or rolls_made == 0 or is_grouped(target) or target == fixed_die():
				message = "Ese dado no se puede voltear: tiene que estar suelto, ya tirado y no fijado por un jefe."
				return false
			var flipped: Dictionary = dice[target]
			flipped.face_index = flipped.faces.size() - 1 - int(flipped.face_index)
			flipped.value = DiceState.number_on_face(flipped, flipped.face_index)
			message = "Dado %d: pasó a la cara opuesta (%d)." % [target + 1, flipped.value]
		"use_boss_shield":
			if not is_boss() or boss_shield_active: return false
			boss_shield_active = true
			message = "Escudo de jefe: el poder de %s queda apagado esta mano." % boss_rule.get("name", "el jefe")
		"impulse":
			if id not in impulses: impulses.append(id)
			var shown: Array = effect.numbers.map(func(n): return str(n))
			var listed: String = shown[0] if shown.size() == 1 else ", ".join(shown.slice(0, shown.size() - 1)) + " y " + shown[shown.size() - 1]
			message = "Impulso activo: cada %s suma +%d hasta terminar este encuentro." % [listed, effect.amount]
		"use_extra_roll":
			rolls_left += int(effect.amount)
			message = "Una tirada adicional disponible en esta mano." if int(effect.amount) == 1 else "%d tiradas adicionales disponibles en esta mano." % int(effect.amount)
		"use_hand_mult":
			hand_mult_bonus += int(effect.amount)
			message = "Mult +%d activo: se suma al multiplicador de cada combinación de esta mano." % int(effect.amount)
		"use_hand_points":
			hand_points_bonus += int(effect.amount)
			message = "Bolsa de puntos: +%d puntos planos en esta mano." % int(effect.amount)
		"use_cash":
			cash += int(effect.amount)
			message = "Plata rápida: +$%d." % int(effect.amount)
		"use_visit_discount":
			if visit_discount > 0.0: return false
			visit_discount = float(effect.amount)
			message = "Descuento de visita activo: -%d %% hasta salir de la tienda." % int(round(float(effect.amount) * 100.0))
		"use_repair_all":
			if phase != "repair" or repair_resolution.get("status", "") != "pending": return false
			var fixed: Array = repair_resolution.available_ids.duplicate()
			for die_id in fixed: dice[die_id].shell_broken = false
			repair_resolution.status = "repaired"
			repair_resolution.selected_ids = fixed
			repair_resolution.cost = 0
			repair_resolution["cash_after"] = cash
			phase = repair_resolution.next_phase
			message = "Reparar todas: carcasas reparadas gratis."
		"use_double_mult":
			if double_mult: return false
			double_mult = true
			message = "Doble mult activo: el multiplicador de cada combinación de esta mano se duplica."
		"use_free_renewal":
			free_renewals += 1
			message = "Tenés una renovación gratis disponible en esta visita."
		"use_repair_free":
			if repair_resolution.get("free_one", false): return false
			repair_resolution["free_one"] = true
			message = "La gema más cara que repares sale gratis."
		"use_free_reroll":
			free_reroll_tokens += 1
			message = "Relanzo libre: tu próximo relanzo de un solo dado no gasta tirada."
		"use_hand_flag":
			if phase != "play" or effect.flag in hand_flags: return false
			hand_flags.append(effect.flag)
			message = "%s activa en esta mano." % data.name
		"use_face_up", "use_set_face":
			if target < 0 or target >= dice.size() or rolls_made == 0 or is_grouped(target) or target == fixed_die():
				message = "Elegí un dado suelto, ya tirado y no fijado por un jefe."
				return false
			var chosen: Dictionary = dice[target]
			var wanted: int = mini(int(chosen.value) + 1, 6) if effect.kind == "use_face_up" else int(effect.amount)
			if wanted == int(chosen.value) or not chosen.faces.has(wanted):
				message = "Ese dado no tiene una cara con %d." % wanted if wanted != int(chosen.value) else "Ese dado ya muestra %d." % wanted
				return false
			chosen.face_index = chosen.faces.find(wanted)
			chosen.value = wanted
			message = "Dado %d: pasó a %d." % [target + 1, wanted]
		"use_add_element":
			if target < 0 or target >= dice.size() or dice[target].get("element", "") != "":
				message = "Elegí un dado que todavía no tenga elemento."
				return false
			var names: Array = Elements.CATALOG.keys()
			names.sort()
			dice[target].element = names[rng.randi_range(0, names.size() - 1)]
			message = "Dado %d: ganó %s." % [target + 1, Elements.CATALOG[dice[target].element].name]
		"use_cash_per_medal":
			cash += int(effect.amount) * coin_inventory.equipped.size()
			message = "Propina: +$%d." % (int(effect.amount) * coin_inventory.equipped.size())
		"use_extra_hand":
			if phase != "play": return false
			bonus_hands += int(effect.amount)
			message = "Segunda oportunidad: tenés una mano más en este encuentro."
		_: return false
	coin_inventory.consumables.remove_at(index)
	return true
