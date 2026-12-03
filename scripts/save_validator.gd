extends RefCounted
const Materials = preload("res://scripts/materials.gd")
const Game = preload("res://scripts/game.gd")
const Rules = preload("res://scripts/rules.gd")
const Coins = preload("res://scripts/coins.gd")
const CoinEffects = preload("res://scripts/coin_effects.gd")
const SkipPerks = preload("res://scripts/skip_perks.gd")
const Shop = preload("res://scripts/shop.gd")
const Stickers = preload("res://scripts/stickers.gd")
const Numbers = preload("res://scripts/number_upgrades.gd")
const Purchases = preload("res://scripts/purchases.gd")
const PHASES = ["level_intro", "play", "hand_result", "reward", "repair", "bonus", "perk", "lobby", "shop", "purchase_target", "sticker_choice", "coin_choice", "won", "lost"]
const BossRules = preload("res://scripts/boss_rules.gd")
const Campaign = preload("res://scripts/campaign.gd")

static func plain(value: Variant, depth := 0) -> bool:
	if depth > 28: return false
	if value == null or value is bool or value is int: return true
	if value is float: return is_finite(value)
	if value is String or value is StringName: return str(value).length() <= 100000
	if value is Array:
		if value.size() > 10000: return false
		for item in value:
			if not plain(item, depth + 1): return false
		return true
	if value is Dictionary:
		if value.size() > 10000: return false
		for key in value:
			if not (key is String or key is StringName or key is int) or not plain(value[key], depth + 1): return false
		return true
	return false

## Recompensa pendiente: una sola oferta (jefe) o las opciones del rival con la elegida (o vacía).
static func reward(pending: Dictionary, stickers: Dictionary) -> bool:
	if pending.get("section") not in ["numbers", "components", "coins"] or not pending.get("target") is Dictionary or pending.get("source") not in ["rival", "boss", "skip"] or not pending.get("offer") is Dictionary: return false
	var skip: bool = pending.source == "skip"
	if skip and (not pending.get("picks_left") is int or pending.picks_left < 1 or pending.picks_left > SkipPerks.DICE_PICKS or not pending.has("choices")): return false
	if not pending.has("choices"): return Purchases.valid_offer(pending.section, pending.offer, stickers)
	if not pending.choices is Array or pending.choices.is_empty() or pending.choices.size() > (SkipPerks.DICE_OPTIONS if skip else 5): return false # 2, o más con Yunta (C100)
	if not pending.choices.all(func(choice): return choice is Dictionary and Purchases.valid_offer("coins" if choice.get("kind") == "coin" else ("components" if pending.source == "boss" else pending.section), choice, stickers)): return false
	return pending.offer.is_empty() or pending.offer in pending.choices

## Números de la jugada después de La Semilla: vacíos sin modo sin fin; si no, tres enteros ≥ 0 y los récords previos.
static func endless_stats(endless: bool, stats: Dictionary) -> bool:
	if not endless: return stats.is_empty() or stats.keys() == ["previous"]
	for key in ["best_hand", "total", "level"]:
		if not stats.get(key) is int or stats[key] < 0: return false
	return stats.get("previous") is Dictionary

## Candidatos de un paquete a elegir: tres stickers distintos, o más con Mazo marcado (C105).
static func pack_items(items: Variant, catalog: Dictionary) -> bool:
	if not items is Array or items.size() < 3 or items.size() > Stickers.NAMES.size(): return false
	return Stickers.offer("choose_one", items.slice(0, 3), 0, catalog).size() > 0 and items.all(func(id): return id is String and Stickers.defined(id, catalog) and items.count(id) == 1)

static func ids(value: Variant) -> bool:
	if not value is Array or value.size() > 5: return false
	var seen: Array = []
	for id in value:
		if not id is int or id < 0 or id > 4 or id in seen: return false
		seen.append(id)
	return true

static func score(value: Dictionary) -> bool:
	if not value.get("total") is int or not value.get("rows") is Array or not value.get("served") is bool or not value.get("valid") is bool: return false
	for row in value.rows:
		if not row is Dictionary or not row.get("category") is String or not ids(row.get("ids")) or not row.get("die_rows") is Array: return false
		for key in ["base", "dice", "added", "subtotal", "multiplier", "original_total", "total", "copy_count", "multiplier_base", "multiplier_sum"]:
			if not (row.get(key) is int or row.get(key) is float): return false
		for key in ["multiplier_additions", "multiplier_factors", "copies"]:
			if not entries(row.get(key)): return false
		for die in row.die_rows:
			if not die is Dictionary or not die.get("id") is int or die.id < 0 or die.id > 4 or not die.get("number") is int or die.number < 1 or die.number > 6: return false
			for key in ["base_points", "points"]:
				if not (die.get(key) is int or die.get(key) is float): return false
			if not entries(die.get("point_additions")) or not entries(die.get("point_factors")): return false
			for key in ["element_effect", "shell_effect"]:
				if die.has(key):
					var effect = die[key]
					if not effect is Dictionary or not effect.get("name") is String or not effect.get("active") is bool or not effect.get("reason") is String: return false
		if row.has("sticker_effect"):
			var sticker = row.sticker_effect
			if not sticker is Dictionary or not sticker.get("name") is String or not sticker.get("level") is int or not (sticker.get("points") is int or sticker.get("points") is float): return false
	return true

static func entries(value: Variant) -> bool:
	if not value is Array: return false
	for entry in value:
		if not entry is Dictionary or not entry.get("source") is String or not (entry.get("amount") is int or entry.get("amount") is float): return false
	return true

static func validate(data: Variant) -> String:
	if not data is Dictionary or not plain(data) or not data.get("game") is Dictionary or not data.get("ui") is Dictionary: return "estructura incompleta"
	var g: Dictionary = data.game
	var template: Dictionary = Game.new(0).snapshot()
	if g.size() != template.size(): return "campos de partida incompletos"
	for key in template:
		if not g.has(key) or typeof(g[key]) != typeof(template[key]): return "tipo inválido: " + key
	if not BossRules.valid_encounters(g.level_encounters) or not BossRules.valid_rule(g.boss_rule): return "definición de jefe o recorrido inválida"
	if g.phase not in PHASES or g.rival < 0 or g.rival >= g.level_encounters.size() or g.hand not in [1, 2, 3] or g.points < 0 or g.rolls_left < 0 or g.rolls_left > 100 or g.rolls_made < 0 or g.rolls_made > 100: return "fase o contadores fuera de rango"
	if not Campaign.valid_progress(g): return "progreso de campaña inconsistente"
	if not endless_stats(g.endless, g.endless_stats): return "números del modo sin fin inválidos"
	if g.hand_mult_bonus < 0 or g.hand_mult_bonus > 1000 or g.hand_points_bonus < 0 or g.hand_points_bonus > 1000000 or g.visit_discount < 0.0 or g.visit_discount > 0.9: return "bonos de moneda fuera de rango"
	if g.bonus_hands < 0 or g.bonus_hands > 10 or g.hand_flags.size() > Coins.HAND_FLAGS.size() or not g.hand_flags.all(func(flag): return flag in Coins.HAND_FLAGS): return "monedas de la mano inválidas"
	if g.phase != "play" and not g.hand_flags.is_empty(): return "monedas de la mano fuera de lugar"
	if g.once_coins_seen.size() > 100 or not g.once_coins_seen.all(func(id): return id is String and Coins.DATA.has(id)): return "monedas de una vez inválidas"
	var perk: String = str(g.pending_perk.get("kind", ""))
	if (g.phase == "perk") != (not g.pending_perk.is_empty()) or (g.phase == "perk" and not SkipPerks.WEIGHTS.has(perk)): return "ventaja pendiente inconsistente"
	var coin_perk: bool = g.phase == "perk" and SkipPerks.COIN_PACKS.has(perk)
	if (g.phase == "coin_choice" or coin_perk) != (not g.pending_coin_pack.is_empty()): return "paquete de monedas pendiente inconsistente"
	if perk == "dice" and g.pending_reward.get("source") != "skip": return "mejoras de ventaja faltantes"
	if perk == "stickers" and (g.pending_sticker_pack.get("source") != "skip" or not g.pending_sticker_pack.get("items") is Array or not pack_items(g.pending_sticker_pack.items, g.sticker_catalog) or not g.pending_perk.get("step") is int): return "paquete de ventaja inválido"
	if (g.phase == "bonus" and g.pending_reward.is_empty()) or (not g.pending_reward.is_empty() and g.phase not in ["reward", "repair", "bonus"] and not (perk == "dice" and g.pending_reward.get("source") == "skip")): return "recompensa pendiente inconsistente"
	if not g.pending_reward.is_empty() and not reward(g.pending_reward, g.sticker_catalog): return "recompensa inválida"
	if not BossRules.valid_state(g.boss_rule, g.boss_state, BossRules.has_power(g.level_encounters[g.rival].kind)): return "estado del jefe inválido"
	for key in ["event_sequence", "coin_instance_sequence", "shop_offer_sequence", "sticker_offer_sequence"]:
		if g[key] < 0: return "secuencia negativa"
	if g.reroll_prices.size() != Shop.RENEWABLE.size(): return "contadores de renovación incompletos"
	for section in Shop.RENEWABLE:
		if not g.reroll_prices.get(section) is int or g.reroll_prices[section] < 1: return "contador de renovación inválido"
	if g.dice.size() != 5 or not Numbers.valid_points(g.global_points): return "dados o mejoras inválidos"
	if not preload("res://scripts/cups.gd").exists(g.cup_kind): return "vaso de la jugada inválido"
	if g.cup.get("material") != "leather" or not g.cup.get("stickers") is Dictionary or not Stickers.valid_levels(g.cup.stickers, g.sticker_catalog): return "vaso inválido"
	for i in range(5):
		var die = g.dice[i]
		if not die is Dictionary: return "dado inválido"
		var base: Dictionary = preload("res://scripts/dice_state.gd").create_die(i)
		for key in base:
			if not die.has(key) or typeof(die[key]) != typeof(base[key]): return "campos de dado inválidos"
		if die.id != i or die.faces.size() != 6 or die.material not in ["basic"] + Materials.METALS or die.shell not in ["", "emerald", "sapphire", "ruby", "diamond"] or die.element not in ["", "fire", "water", "electricity", "earth", "wind"] or die.zone not in ["cup", "reserve"]: return "identidad o componente de dado inválido"
		for face in die.faces:
			if not face is int or face < 1 or face > 6: return "cara inválida"
		if die.has("local_points"): return "mecánica numérica anterior sin migrar"
		if g.rolls_made == 0:
			if die.face_index != -1 or die.value != 0: return "resultado antes de tirar"
		else:
			if die.face_index < 0 or die.face_index >= 6 or die.value < 1 or die.value > 6: return "resultado o índice de cara inválido"
			# In the shop, a purchased face can replace the last rolled position.
			# Keep its historic result/blue score; new faces apply to future rolls.
			if g.phase not in ["shop", "purchase_target", "sticker_choice", "coin_choice"] and die.value != die.faces[die.face_index]: return "resultado y cara no coinciden"
		for effects in [die.encounter_effects, die.hand_effects]:
			for key in effects:
				if not key is String or not (effects[key] is int or effects[key] is float) or effects[key] < 0: return "efecto inválido"
	if g.rolls_made == 0 and not g.groups.is_empty(): return "grupos antes de tirar"
	for group in g.groups:
		if not group is Dictionary or not ids(group.get("ids")) or not group.get("category") is String or not group.get("locked") is bool: return "grupo inválido"
	var hand_rules := CoinEffects.rules(g.passives)
	for flag in g.hand_flags: hand_rules[flag] = true
	if not g.groups.is_empty() and not Rules.validate_groups(g.dice, g.groups, hand_rules).is_empty(): return "agrupación inconsistente"
	# Cada categoría se anota una sola vez contra el mismo rival.
	var taken: Array = []
	for entry in g.history:
		if not entry is Dictionary or not entry.get("hand") is int or entry.hand >= g.hand or not entry.get("score") is Dictionary or not score(entry.score): continue
		for row in entry.score.rows:
			if row.category in BossRules.CATEGORIES: taken.append(row.category)
	if g.phase == "play" and g.groups.size() > 1: return "más de un grupo en la mano"
	for group in (g.groups if g.phase == "play" else []):
		if group.category in taken: return "categoría repetida contra el rival"
	for key in g.category_counts:
		if not key is String or key not in BossRules.CATEGORIES or not g.category_counts[key] is int or g.category_counts[key] < 1: return "conteo de categorías inválido"
	# Escudo de jefe (U14): solo vive durante la mano en juego contra un jefe, y apaga la regla de categorías prohibidas.
	if g.boss_shield_active and (g.phase != "play" or not BossRules.has_power(g.level_encounters[g.rival].kind)): return "escudo de jefe fuera de lugar"
	var counterpower: bool = Game.counterpower_of(g.passives, g.boss_rule, g.boss_state, g.hand)
	if BossRules.has_power(g.level_encounters[g.rival].kind) and not g.boss_shield_active and not counterpower:
		for group in g.groups:
			if Rules.forbids(BossRules.context(g.boss_rule, true, g.boss_state, g.hand), group.category, hand_rules): return "categoría prohibida por jefe"
	var inventory: Dictionary = g.coin_inventory
	if not inventory.get("equipped") is Array or not inventory.get("consumables") is Array or not inventory.get("shared_capacity") is int or not inventory.get("consumable_capacity") is int or inventory.equipped.size() > 12 or inventory.consumables.size() > 4: return "inventario inválido"
	var instances: Array = []
	var equipped: Array = []
	for list in [inventory.equipped, inventory.consumables]:
		for coin in list:
			if not coin is Dictionary or not coin.get("instance_id") is int or not coin.get("coin_id") is String or not coin.get("state") is Dictionary: return "instancia de moneda inválida"
			var def: Dictionary = Coins.definition(coin.coin_id)
			if def.is_empty() or coin.instance_id < 1 or coin.instance_id > g.coin_instance_sequence or coin.instance_id in instances: return "identidad de moneda inválida"
			instances.append(coin.instance_id)
			if list == inventory.equipped:
				# Una copia de la Medalla en blanco (C106, `copy`) puede repetir una medalla que ya está.
				if coin.has("copy") and coin.copy != true: return "copia de medalla inválida"
				if def.type != "passive" or (coin.coin_id in equipped and not Coins.stackable(coin.coin_id) and not coin.get("copy", false) and not inventory.equipped.any(func(other): return other.get("copy", false) and other.coin_id == coin.coin_id)): return "moneda equipada inválida"
				equipped.append(coin.coin_id)
			elif def.type != "consumable": return "moneda de un uso inválida"
	if equipped.filter(func(id): return Coins.iconic(id)).size() > 1: return "más de una medalla icónica"
	var limits := Coins.capacity(equipped)
	if inventory.shared_capacity != limits.shared or inventory.consumable_capacity != limits.consumable or inventory.equipped.size() > limits.shared or inventory.consumables.size() > limits.consumable: return "capacidad de inventario inconsistente"
	for list in [inventory.equipped, inventory.consumables]:
		for coin in list:
			if not Coins.valid_state(coin.coin_id, coin.state): return "estado de moneda inválido"
	var seen_impulses: Array = []
	for id in g.impulses:
		if not id is String or id in seen_impulses or Coins.effects(id).is_empty() or Coins.effects(id)[0].kind != "impulse": return "impulsos inválidos"
		seen_impulses.append(id)
	if g.free_reroll_tokens < 0 or g.free_reroll_tokens > 20 or g.free_renewals < 0 or g.free_renewals > 20: return "contadores de moneda inválidos"
	if g.passives != equipped or g.consumable != (inventory.consumables[0].coin_id if not inventory.consumables.is_empty() else ""): return "vistas de inventario inconsistentes"
	# Mano extra (C52): el límite sale de las monedas y del jefe; fuera de la partida en curso la mano es solo un recuerdo.
	var hand_limit: int = Game.hand_limit_of(g.passives, g.boss_rule, BossRules.has_power(g.level_encounters[g.rival].kind) and not g.boss_shield_active and not counterpower, g.boss_state, g.hand, g.bonus_hands)
	if g.phase in ["play", "hand_result", "lost"] and g.hand > hand_limit: return "mano fuera del límite"
	if not g.last_score.is_empty() and not score(g.last_score): return "resultado incompleto"
	var skipped: bool = g.level_encounters[g.rival].id in g.skipped_encounters
	if not g.skipped_encounters.all(func(id): return id is String and (g.campaign.is_empty() or id in g.completed_encounters)): return "salteados inconsistentes"
	if skipped and (g.level_encounters[g.rival].kind != "normal" or g.phase not in ["perk", "lobby", "shop", "purchase_target", "sticker_choice", "coin_choice"] or g.points != 0 or not g.payout.is_empty()): return "encuentro salteado inconsistente"
	if g.phase == "perk" and not skipped: return "ventaja sin encuentro salteado"
	if g.shop_closed and g.phase not in ["perk", "lobby"]: return "tienda cerrada fuera de lugar"
	if g.phase in ["hand_result", "reward", "repair", "lobby", "won", "lost"] and not skipped and g.last_score.is_empty(): return "falta resultado anotado"
	if g.phase in ["reward", "repair", "bonus", "lobby", "won", "shop", "purchase_target", "sticker_choice", "coin_choice"] and not skipped and g.points < g.level_encounters[g.rival].target: return "cobro sin objetivo cumplido"
	var has_next: bool = g.rival + 1 < g.level_encounters.size() or (not g.campaign.is_empty() and (g.endless or g.level_index + 1 < g.campaign.size()))
	if (g.phase == "won" and has_next) or (g.phase in ["reward", "bonus", "perk", "lobby"] and not has_next) or (g.phase == "lost" and (g.hand != hand_limit or g.points >= g.level_encounters[g.rival].target)): return "final inconsistente"
	if g.phase in ["reward", "repair", "bonus", "lobby", "won", "shop", "purchase_target", "sticker_choice", "coin_choice"] and not skipped:
		for key in ["base", "hands", "excess", "interest", "total"]:
			if not g.payout.get(key) is int: return "cobro incompleto"
	if not g.shop_state.is_empty():
		var offer_ids: Array = []
		for section in Shop.SIZES:
			var stock = g.shop_state.get(section)
			if not stock is Dictionary or not stock.get("slots") is Array or not stock.get("configured") is bool or stock.slots.size() != Shop.SIZES[section]: return "stock incompleto"
			for offer in stock.slots:
				if not offer is Dictionary: return "oferta inválida"
				if offer.is_empty(): continue
				if not offer.get("offer_id") is String or offer.offer_id in offer_ids or not Purchases.valid_offer(section, offer, g.sticker_catalog): return "oferta inconsistente"
				offer_ids.append(offer.offer_id)
	if g.phase in ["shop", "purchase_target", "sticker_choice", "coin_choice"] and g.shop_state.is_empty(): return "falta tienda"
	# Regalos de la mano con el maletín: solo en la visita que separa al guardián de La Semilla, y como mucho uno por sección.
	if g.shop_gifts.size() > Shop.SECTIONS.size() or not g.shop_gifts.all(func(id): return id is String): return "regalos de tienda inválidos"
	var seed_visit: bool = not g.campaign.is_empty() and g.rival + 1 < g.level_encounters.size() and g.level_encounters[g.rival + 1].kind == "seed"
	if not g.shop_gifts.is_empty() and (not seed_visit or g.phase not in ["lobby", "shop", "purchase_target", "sticker_choice", "coin_choice"]): return "regalos fuera de la mano con el maletín"
	if g.phase == "purchase_target":
		var p: Dictionary = g.pending_purchase
		if not p.get("section") is String or not p.get("offer_id") is String or not p.get("offer") is Dictionary or not p.get("target") is Dictionary or not g.shop_state.has(p.section): return "compra pendiente incompleta"
		var found := false
		for offer in g.shop_state[p.section].slots:
			if offer == p.offer: found = true
		if not found or p.offer.get("offer_id") != p.offer_id: return "compra pendiente sin oferta"
		if p.target.has("die_id") and (not p.target.die_id is int or p.target.die_id < 0 or p.target.die_id > 4): return "dado objetivo inválido"
		if p.target.has("face_index") and (not p.target.face_index is int or p.target.face_index < 0 or p.target.face_index > 5): return "cara objetivo inválida"
	if g.phase == "sticker_choice":
		var p: Dictionary = g.pending_sticker_pack
		if not p.get("items") is Array or p.items.size() < 3 or not p.get("paid") is int or p.get("kind") != "choose_one" or not p.get("offer_id") is String: return "paquete pendiente inválido"
		if not pack_items(p.items, g.sticker_catalog) or not p.get("paid") is int or p.paid < 0: return "candidatos de paquete inválidos"
		var receipts: Dictionary = g.purchase_receipts if p.get("source") == "shop" else g.sticker_offers
		if not receipts.get(p.offer_id) is Dictionary: return "paquete sin recibo"
	if g.phase == "coin_choice" or coin_perk:
		var c: Dictionary = g.pending_coin_pack
		if c.size() != 8 or c.get("size") not in Shop.COIN_PACK_SIZES or not c.get("offer_id") is String or not c.get("paid") is int or not c.get("items") is Array or not c.get("received") is Array or not c.get("received_instances") is Array or not c.get("picks") is int or not c.get("picks_left") is int: return "paquete de monedas pendiente inválido"
		if c.picks != Shop.COIN_PACK_SIZES[c.size].picks or c.picks_left < 1 or c.picks_left > c.picks or c.received.size() + c.picks_left != c.picks or c.received_instances.size() != c.received.size(): return "elecciones del paquete inconsistentes"
		if not Shop.valid_coin_pack_offer({"kind": "coin_pack", "price": c.paid, "effect": {"size": c.size, "picks": c.picks, "items": c.items}}): return "candidatos del paquete inválidos"
		for id in c.received:
			if id not in c.items: return "moneda recibida fuera del paquete"
		var bought = g.purchase_receipts.get(c.offer_id)
		if not coin_perk and (not bought is Dictionary or bought.get("offer", {}).get("kind") != "coin_pack"): return "paquete de monedas sin recibo"
	if g.phase == "repair":
		var r: Dictionary = g.repair_resolution
		if r.get("status") != "pending" or not ids(r.get("available_ids")) or r.available_ids.is_empty() or r.get("next_phase") not in ["reward", "won"]: return "reparación pendiente inválida"
		if r.next_phase != ("reward" if has_next else "won"): return "destino de reparación inconsistente"
		for id in r.available_ids:
			if not g.dice[id].shell_broken or g.dice[id].shell == "": return "carcasa de reparación inválida"
	var ui: Dictionary = data.ui
	if not ids(ui.get("selected")) or not ids(ui.get("repair_selection")) or ui.get("shop_section") not in Shop.RENEWABLE or not ui.get("pack_panel_open") is bool: return "selección de interfaz inválida"
	for id in ui.repair_selection:
		if g.phase != "repair" or id not in g.repair_resolution.available_ids: return "selección de reparación inconsistente"
	return ""
