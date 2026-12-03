extends RefCounted
## Jugador automático para simular campañas completas sin interfaz (docs/BALANCE-SIMULACION.md).
## Maneja `Game` por los mismos caminos que la mesa: tirar, mover, agrupar, anotar, cobrar, recompensa, tienda.
## No escribe nada en disco. El azar del bot es propio (semilla + perfil): no toca el de la partida.
const Rules = preload("res://scripts/rules.gd")
const BossRules = preload("res://scripts/boss_rules.gd")
const Coins = preload("res://scripts/coins.gd")
const Stickers = preload("res://scripts/stickers.gd")
const Purchases = preload("res://scripts/purchases.gd")

## Perfiles de jugador. `hand`: "random" | "modal" | "search"; `shop`/`reward`: "random" | "cheap" | "bench".
const PROFILES := {
	"azar": {"name": "azar", "hand": "random", "samples": 0, "shop": "random", "reward": "random", "repair": false, "refresh": false, "scenarios": 0, "noise": 0.0, "spec": false},
	"novato": {"name": "novato", "hand": "modal", "samples": 0, "shop": "cheap", "reward": "random", "repair": false, "refresh": false, "scenarios": 0, "noise": 0.0, "spec": false},
	"competente": {"name": "competente", "hand": "search", "samples": 3, "shop": "bench", "reward": "bench", "repair": true, "refresh": true, "scenarios": 12, "noise": 0.25, "spec": false},
	"especialista": {"name": "especialista", "hand": "search", "samples": 3, "shop": "bench", "reward": "bench", "repair": true, "refresh": true, "scenarios": 12, "noise": 0.1, "spec": true},
	"optimizador": {"name": "optimizador", "hand": "search", "samples": 8, "shop": "bench", "reward": "bench", "repair": true, "refresh": true, "scenarios": 32, "noise": 0.0, "spec": false},
}

var game
var P: Dictionary
var rng := RandomNumberGenerator.new()
var scenarios: Array = []
var encounters: Array = []
var purchases: Array = []
var shop_actions := 0
var blacklisted: Array = []
var spec_category := ""
var last_recorded := ""
var steps := 0
## Economía y comportamiento de compra (v2): una fila por visita a la tienda, cada venta/cambio y cada uso de una moneda de un uso.
var shops: Array = []
var swaps: Array = []
var uses: Array = []
var cur_shop: Dictionary = {}
var sold_visit: Array = []

func setup(target_game, profile: Dictionary, seed_value: int) -> void:
	game = target_game
	P = profile
	rng.seed = hash([seed_value, profile.name, "bot"])
	scenarios = []
	if P.scenarios > 0: _make_scenarios(P.scenarios)

# ------------------------------------------------------------------ puntaje hipotético

func _score_groups(groups: Array, rolls_made: int, use_boss: bool) -> float:
	var ctx: Dictionary = game.coin_context()
	ctx["rolls_made"] = rolls_made
	var bctx: Dictionary = {}
	if use_boss: bctx = game.boss_context()
	else:
		ctx["scored_categories"] = []
		ctx["boss"] = false
	var result: Dictionary = Rules.score(game.dice, groups, game.passives, game.impulses, rolls_made == 1, game.global_points, game.cup.stickers, game.sticker_catalog, bctx, ctx)
	if not result.get("valid", false): return -1.0
	return float(result.total)

## Grupos posibles con los valores actuales de los dados: el mejor subconjunto de cada categoría.
func candidate_groups(use_boss: bool, taken: Array) -> Array:
	var rules: Dictionary = game.active_rules()
	var bctx: Dictionary = game.boss_context() if use_boss else {}
	var abducted: int = BossRules.abducted(bctx) if use_boss else -1
	var n: int = game.dice.size()
	var by_cat: Dictionary = {}
	var wildcard: bool = rules.get("wildcard", false)
	for mask in range(3, 1 << n):
		var ids: Array = []
		var vals: Array = []
		var total := 0
		for i in range(n):
			if mask & (1 << i):
				ids.append(i)
				vals.append(game.dice[i].value)
				total += game.dice[i].value
		if ids.size() < 2 or (abducted >= 0 and abducted in ids): continue
		var cat := ""
		var assigned: Dictionary = {}
		if wildcard:
			var resolved: Dictionary = Rules.resolve_wildcards(game.dice, ids, rules, taken)
			cat = resolved.category
			assigned = resolved.assigned
		else: cat = Rules.category(vals, rules)
		if cat == "" or cat in taken: continue
		if use_boss and Rules.forbids(bctx, cat, rules): continue
		if not by_cat.has(cat) or total > by_cat[cat].sum:
			var group := {"ids": ids, "category": cat, "locked": false}
			if not assigned.is_empty(): group["assigned"] = assigned
			by_cat[cat] = {"group": group, "sum": total}
	var result: Array = []
	for cat in by_cat: result.append(by_cat[cat].group)
	return result

func _weight(category: String) -> float:
	if P.spec and spec_category != "" and category == spec_category: return 1.35
	return 1.0

## Mejor jugada con los dados actuales: {"group": {} (vacío = sin combinación), "total", "weighted"}.
func best_hand(rolls_made: int, use_boss := true, taken_override = null) -> Dictionary:
	var taken: Array = game.scored_categories() if taken_override == null else taken_override
	var best := {"group": {}, "total": _score_groups([], rolls_made, use_boss)}
	best["weighted"] = best.total
	for group in candidate_groups(use_boss, taken):
		var total := _score_groups([group], rolls_made, use_boss)
		var weighted := total * _weight(group.category)
		if weighted > best.weighted:
			best = {"group": group, "total": total, "weighted": weighted}
	return best

## Valor de un puntaje: llegar al objetivo en la última mano pesa muchísimo; antes, un poco (cierra el encuentro y ahorra manos).
func _utility(score: float) -> float:
	var need: float = float(game.target() - game.points)
	var last: bool = game.hand >= game.hand_limit()
	if score >= need: return score + (1000.0 if last else need * 0.5)
	return score

# ------------------------------------------------------------------ la mano

func play_hand() -> void:
	if game.rolls_made == 0 and not game.roll(): return
	var guard := 0
	while game.phase == "play" and guard < 14:
		guard += 1
		var can_roll: bool = game.rolls_left > 0 or game.free_reroll_ready()
		var best := best_hand(game.rolls_made)
		var need: float = float(game.target() - game.points)
		if not can_roll:
			# Sin tiradas y sin llegar: quien tiene una tirada de un uso la gasta.
			if P.shop == "bench" and P.hand == "search" and best.total < need and _use_kind("use_extra_roll"): continue
			break
		if P.hand != "random" and best.total >= need: break
		var keep := _choose_keep(best)
		if keep < 0: break
		if not _reroll_except(keep): break
	_use_consumables()
	_score_now()

# ------------------------------------------------------------------ monedas de un uso en la mesa

func _consumable_kind(index: int) -> String:
	return Coins.definition(game.coin_inventory.consumables[index].coin_id).effects[0].kind

func _record_use(index: int, id: String, kind: String) -> void:
	uses.append({"level": game.level_index + 1, "rival": game.rival, "coin": id, "kind": kind, "phase": game.phase})

## Usa la primera moneda de un uso de ese tipo que se pueda usar ahora. `target` solo para las que piden dado.
func _use_kind(kind: String, target := -1) -> bool:
	for index in range(game.coin_inventory.consumables.size() - 1, -1, -1):
		if _consumable_kind(index) != kind: continue
		var id: String = game.coin_inventory.consumables[index].coin_id
		if game.use_consumable(index, target):
			_record_use(index, id, kind)
			return true
	return false

## Un jugador de verdad usa lo que compró: la plata y lo permanente apenas puede; las que suben la mano, cuando falta
## (última mano sin llegar). La Segunda oportunidad, si ni así alcanza.
func _use_consumables() -> void:
	if P.shop != "bench" or P.hand != "search" or game.phase != "play": return
	if game.coin_inventory.consumables.is_empty(): return
	_use_kind("use_cash")
	_use_kind("use_cash_per_medal")
	_use_infusion()
	var last: bool = game.hand >= game.hand_limit()
	if not last: return
	var guard := 0
	while guard < 10 and game.phase == "play":
		guard += 1
		var need: float = float(game.target() - game.points)
		if best_hand(game.rolls_made).total >= need: return
		if not _use_one_boost(): break
	if game.phase == "play" and best_hand(game.rolls_made).total < float(game.target() - game.points): _use_kind("use_extra_hand")

func _use_one_boost() -> bool:
	for kind in ["use_hand_mult", "use_hand_points", "use_double_mult", "impulse", "use_hand_flag", "use_boss_shield"]:
		if kind == "use_boss_shield" and not game.is_boss(): continue
		if _use_kind(kind): return true
	for kind in ["use_face_up", "use_set_face", "use_flip_die"]:
		for index in range(game.coin_inventory.consumables.size() - 1, -1, -1):
			if _consumable_kind(index) != kind: continue
			var target := _best_face_target(kind)
			if target < 0: continue
			var id: String = game.coin_inventory.consumables[index].coin_id
			if game.use_consumable(index, target):
				_record_use(index, id, kind)
				return true
	return false

func _best_face_target(kind: String) -> int:
	var best_index := -1
	var best_total: float = best_hand(game.rolls_made).total
	for i in range(game.dice.size()):
		if game.is_grouped(i) or i == game.fixed_die(): continue
		var die: Dictionary = game.dice[i]
		var wanted: int = int(die.value)
		match kind:
			"use_face_up": wanted = mini(int(die.value) + 1, 6)
			"use_set_face": wanted = 6
			"use_flip_die": wanted = int(die.faces[die.faces.size() - 1 - int(die.face_index)])
		if wanted == int(die.value) or not die.faces.has(wanted): continue
		var saved_index: int = die.face_index
		var saved_value: int = die.value
		die.face_index = die.faces.find(wanted)
		die.value = wanted
		var total: float = best_hand(game.rolls_made).total
		die.face_index = saved_index
		die.value = saved_value
		if total > best_total:
			best_total = total
			best_index = i
	return best_index

func _use_infusion() -> void:
	for index in range(game.coin_inventory.consumables.size() - 1, -1, -1):
		if _consumable_kind(index) != "use_add_element": continue
		for i in range(game.dice.size()):
			if game.dice[i].get("element", "") != "": continue
			var id: String = game.coin_inventory.consumables[index].coin_id
			if game.use_consumable(index, i):
				_record_use(index, id, "use_add_element")
				return

func _all_mask() -> int:
	return (1 << game.dice.size()) - 1

## Máscara de dados a conservar, o -1 para anotar ya.
func _choose_keep(best: Dictionary) -> int:
	var n: int = game.dice.size()
	var all_mask := _all_mask()
	if P.hand == "random":
		if rng.randf() < 0.3: return -1
		return rng.randi_range(0, all_mask - 1)
	if P.hand == "modal":
		var cat: String = best.group.get("category", "")
		if cat in ["Full", "Póker", "Generala", "Escalera"]: return -1
		return _modal_mask()
	var masks: Array = _keep_candidates(best)
	var best_mask := -1
	var best_value: float = _utility(best.total)
	for mask in masks:
		if mask == all_mask: continue
		var value := _ev_keep(mask, P.samples)
		if value > best_value + 0.0001:
			best_value = value
			best_mask = mask
	return best_mask

func _modal_mask() -> int:
	var counts: Dictionary = {}
	for die in game.dice: counts[die.value] = int(counts.get(die.value, 0)) + 1
	var modal := 0
	var modal_count := 0
	for value in counts:
		if counts[value] > modal_count or (counts[value] == modal_count and value > modal):
			modal = value
			modal_count = counts[value]
	var mask := 0
	for i in range(game.dice.size()):
		if game.dice[i].value == modal: mask |= 1 << i
	return mask

func _mask_of_value(number: int) -> int:
	var mask := 0
	for i in range(game.dice.size()):
		if game.dice[i].value == number: mask |= 1 << i
	return mask

func _keep_candidates(best: Dictionary) -> Array:
	var found: Dictionary = {}
	found[0] = true
	var counts: Dictionary = {}
	for die in game.dice: counts[die.value] = int(counts.get(die.value, 0)) + 1
	for number in range(1, 7):
		if counts.has(number): found[_mask_of_value(number)] = true
	var order: Array = counts.keys()
	order.sort_custom(func(a, b): return counts[a] > counts[b] or (counts[a] == counts[b] and a > b))
	if order.size() >= 2: found[_mask_of_value(order[0]) | _mask_of_value(order[1])] = true
	if order.size() >= 3: found[_mask_of_value(order[0]) | _mask_of_value(order[1]) | _mask_of_value(order[2])] = true
	for window in [[1, 2, 3, 4, 5], [2, 3, 4, 5, 6], [1, 3, 4, 5, 6]]:
		var mask := 0
		var seen: Array = []
		for i in range(game.dice.size()):
			var value: int = game.dice[i].value
			if value in window and value not in seen:
				seen.append(value)
				mask |= 1 << i
		if seen.size() >= 3: found[mask] = true
	if not best.group.is_empty():
		var mask := 0
		for i in best.group.ids: mask |= 1 << i
		found[mask] = true
	# El mejor grupo más los dados de su número más alto: sube el puntaje sin cambiar la categoría.
	found[_all_mask()] = true
	return found.keys()

func _ev_keep(mask: int, samples: int) -> float:
	var n: int = game.dice.size()
	var saved: Array = game.dice.map(func(die): return [die.face_index, die.value])
	var fixed: int = game.fixed_die()
	var total := 0.0
	for s in range(samples):
		for i in range(n):
			if mask & (1 << i) or i == fixed: continue
			var die: Dictionary = game.dice[i]
			var idx: int = rng.randi_range(0, die.faces.size() - 1)
			die.face_index = idx
			die.value = die.faces[idx]
		total += _utility(best_hand(game.rolls_made + 1).total)
	for i in range(n):
		game.dice[i].face_index = saved[i][0]
		game.dice[i].value = saved[i][1]
	return total / float(samples)

func _reroll_except(keep: int) -> bool:
	var moved: Array = []
	for i in range(game.dice.size()):
		if keep & (1 << i): continue
		if game.dice[i].zone == "cup": continue
		if game.move_die(i, "cup"): moved.append(i)
	if moved.is_empty(): return false
	if game.roll(): return true
	for i in moved: game.move_die(i, "reserve")
	return false

func _score_now() -> void:
	if game.phase != "play" or game.rolls_made == 0: return
	var taken: Array = game.scored_categories()
	if P.hand == "random":
		var options: Array = candidate_groups(true, taken)
		options.shuffle()
		for group in options:
			if game.form_group(group.ids): break
	elif P.hand == "modal":
		var options: Array = candidate_groups(true, taken)
		options.sort_custom(func(a, b): return _proxy(a) > _proxy(b))
		for group in options:
			if game.form_group(group.ids): break
	else:
		var best := best_hand(game.rolls_made)
		if not best.group.is_empty():
			if not game.form_group(best.group.ids):
				var options: Array = candidate_groups(true, taken)
				for group in options:
					if game.form_group(group.ids): break
	if not game.score_hand():
		game.groups = []
		game.score_hand()

func _proxy(group: Dictionary) -> float:
	var total := 0
	for i in group.ids: total += game.dice[i].value
	return Rules.BASES[group.category] * 10.0 + total

# ------------------------------------------------------------------ valor de una compra (puntaje medio en manos típicas)

func _make_scenarios(count: int) -> void:
	scenarios = []
	for s in range(count):
		var values: Array = []
		for i in range(5): values.append(rng.randi_range(1, 6))
		var straight: bool = rng.randf() < 0.2
		for round in range(2):
			var keep: Array = []
			if straight:
				var seen: Array = []
				for i in range(5):
					if values[i] not in seen:
						seen.append(values[i])
						keep.append(i)
			else:
				var counts: Dictionary = {}
				for v in values: counts[v] = int(counts.get(v, 0)) + 1
				var modal := 0
				var modal_count := 0
				for v in counts:
					if counts[v] > modal_count or (counts[v] == modal_count and v > modal):
						modal = v
						modal_count = counts[v]
				for i in range(5):
					if values[i] == modal: keep.append(i)
			for i in range(5):
				if i not in keep: values[i] = rng.randi_range(1, 6)
		scenarios.append(values)

func bench() -> float:
	if scenarios.is_empty(): return 0.0
	var saved: Array = game.dice.map(func(die): return [die.face_index, die.value, die.zone])
	var total := 0.0
	for values in scenarios:
		for i in range(5):
			var die: Dictionary = game.dice[i]
			var idx: int = die.faces.find(values[i])
			if idx < 0: idx = (values[i] * 7 + i) % die.faces.size()
			die.face_index = idx
			die.value = die.faces[idx]
		total += best_hand(3, false, []).total
	for i in range(5):
		game.dice[i].face_index = saved[i][0]
		game.dice[i].value = saved[i][1]
	return total / float(scenarios.size())

func _capture() -> Dictionary:
	return {"dice": game.dice.duplicate(true), "global_points": game.global_points.duplicate(true), "stickers": game.cup.stickers.duplicate(true),
		"inventory": game.coin_inventory.duplicate(true), "sequence": game.coin_instance_sequence}

func _restore(saved: Dictionary) -> void:
	game.dice = saved.dice
	game.global_points = saved.global_points
	game.cup.stickers = saved.stickers
	game.coin_inventory = saved.inventory
	game.coin_instance_sequence = saved.sequence

## Mejora del puntaje medio si se aplican estos cambios (los de un plan de compra o recompensa).
func _gain_of_changes(changes: Dictionary, base: float) -> float:
	var saved := _capture()
	game._apply_changes(changes)
	var after := bench()
	_restore(saved)
	return after - base

## Valor extra de una moneda por efectos que el puntaje medio no ve (tiradas, manos, plata).
func _meta_value(coin_id: String, base: float) -> float:
	var data: Dictionary = Coins.definition(coin_id)
	var value := 0.0
	for effect in data.get("effects", []):
		var amount: float = float(effect.get("amount", 1))
		match effect.get("kind", ""):
			"extra_rolls": value += base * 0.30 * amount
			"extra_rolls_first": value += base * 0.12 * amount
			"extra_hands": value += base * 0.7 * amount
			"carry_rolls": value += base * 0.1
			"survive": value += base * 0.4
			"encounter_cash", "encounter_cash_per_die", "unused_hand_cash": value += base * 0.04 * amount
			"slots": value += base * 0.1
			"free_renewals", "credit", "discount", "coin_discount_flat", "coin_discount_rate": value += base * 0.03
	return value

func _noisy(value: float) -> float:
	if P.noise <= 0.0: return value
	return value * (1.0 + P.noise * rng.randfn(0.0, 1.0))

# ------------------------------------------------------------------ tienda

func _offers() -> Array:
	var result: Array = []
	for section in ["coins", "single_use", "components", "stickers"]:
		for offer in game.shop_state.get(section, {}).get("slots", []):
			if offer.is_empty() or offer.offer_id in blacklisted: continue
			result.append({"section": section, "offer": offer})
	return result

func _variants(entry: Dictionary) -> Array:
	var offer: Dictionary = entry.offer
	var variants: Array = []
	if offer.kind in Purchases.TARGETED:
		for die_id in range(5): variants.append({"section": entry.section, "offer": offer, "target": {"die_id": die_id}})
	else: variants.append({"section": entry.section, "offer": offer, "target": {}})
	return variants

func _plan_of(variant: Dictionary) -> Dictionary:
	return game._purchase_plan(variant.section, variant.offer, variant.target)

func _value_of_plan(variant: Dictionary, plan: Dictionary, base: float) -> float:
	var offer: Dictionary = variant.offer
	var value := 0.0
	if plan.changes.has("pending_pack"):
		var best := 0.0
		for id in plan.changes.pending_pack.items:
			var upgraded: Dictionary = Stickers.increased(game.cup.stickers, [id], game.sticker_catalog)
			if not upgraded.valid: continue
			best = maxf(best, _gain_of_changes({"stickers": upgraded.levels}, base))
		value = best
	elif plan.changes.has("pending_coin_pack"):
		value = base * 0.06
	else:
		value = _gain_of_changes(plan.changes, base)
	if offer.kind == "coin": value += _coin_extra(offer.effect.coin_id, base)
	return value

## Lo que el puntaje medio no ve de una moneda: una medalla, por sus efectos de ritmo y plata; una de un uso, por una vez.
func _coin_extra(coin_id: String, base: float) -> float:
	if Coins.definition(coin_id).type == "consumable": return _use_value(coin_id, base)
	return _meta_value(coin_id, base)

func _use_value(coin_id: String, base: float) -> float:
	var effect: Dictionary = Coins.definition(coin_id).effects[0]
	var amount: float = float(effect.get("amount", 1))
	match effect.kind:
		"use_hand_mult": return base * 0.07 * amount
		"use_hand_points": return amount * 4.0
		"use_double_mult": return base * 0.6
		"impulse": return base * 0.12
		"use_extra_roll": return base * 0.12 * amount
		"use_cash": return base * 0.03 * amount
		"use_cash_per_medal": return base * 0.03 * game.coin_inventory.equipped.size()
		"use_extra_hand": return base * 0.7
		"use_boss_shield": return base * 0.15
		"use_reroll_all", "use_flip_die", "use_face_up": return base * 0.08
		"use_set_face": return base * 0.2
		"use_add_element": return base * 0.25
		"use_hand_flag": return base * 0.1
		"use_free_renewal", "use_visit_discount", "use_free_reroll": return base * 0.04
		"use_repair_free", "use_repair_all": return base * 0.03
	return base * 0.02

func _begin_shop_visit() -> void:
	cur_shop = {"level": game.level_index + 1, "rival": game.rival, "cash_in": game.cash, "bought": 0, "swaps": 0, "refreshes": 0, "seed": game.is_seed_shop_visit()}
	sold_visit = []
	if P.shop == "bench" and game.cash >= 8: _use_kind("use_visit_discount")

func _leave_shop() -> void:
	if not cur_shop.is_empty():
		cur_shop["cash_out"] = game.cash
		var affordable := 0
		for entry in _offers():
			if entry.offer.get("price") is int and game.charged_price(entry.offer) <= game.cash: affordable += 1
		cur_shop["affordable_left"] = affordable
		cur_shop["medals"] = game.coin_inventory.equipped.size()
		cur_shop["consumables"] = game.coin_inventory.consumables.size()
		shops.append(cur_shop)
		cur_shop = {}
	game.exit_shop()

func do_shop() -> void:
	if game.phase != "shop": return
	shop_actions += 1
	if shop_actions > 60:
		_leave_shop()
		return
	var choice := _pick_purchase()
	if choice.is_empty():
		if P.refresh and _try_refresh():
			if not cur_shop.is_empty(): cur_shop["refreshes"] = int(cur_shop.refreshes) + 1
			return
		_leave_shop()
		return
	var variant: Dictionary = choice.variant
	if choice.has("swap"):
		var out_id: String = choice.swap
		var out_cash: int = game.cash
		if not game.sell(out_id):
			blacklisted.append(variant.offer.offer_id)
			return
		sold_visit.append(out_id)
		swaps.append({"level": game.level_index + 1, "rival": game.rival, "out": out_id, "in": _label(variant.offer), "resale": game.cash - out_cash, "gain": snapped(choice.value, 0.01)})
		if not cur_shop.is_empty(): cur_shop["swaps"] = int(cur_shop.swaps) + 1
	if not _buy(variant, choice.value) and not choice.has("swap"): return
	if choice.has("then") and game.phase == "shop":
		var follow: Dictionary = choice.then
		if _plan_of(follow).get("ok", false): _buy(follow, 0.0)

func _buy(variant: Dictionary, value: float) -> bool:
	var before_cash: int = game.cash
	var result: Dictionary
	if variant.target.is_empty(): result = game.purchase_offer(variant.section, variant.offer.offer_id)
	else:
		var started: Dictionary = game.begin_purchase(variant.section, variant.offer.offer_id)
		if not started.get("ok", false): result = started
		else:
			game.set_purchase_target(variant.target)
			result = game.confirm_purchase()
			if not result.get("ok", false): game.cancel_purchase()
	if result.get("ok", false):
		purchases.append({"level": game.level_index + 1, "rival": game.rival, "what": _label(variant.offer), "price": before_cash - game.cash, "gain": snapped(value, 0.01)})
		if not cur_shop.is_empty(): cur_shop["bought"] = int(cur_shop.bought) + 1
		return true
	blacklisted.append(variant.offer.offer_id)
	return false

func _label(offer: Dictionary) -> String:
	match offer.kind:
		"global": return "num+%d:%d" % [int(offer.effect.get("amount", 0)), int(offer.effect.get("number", 0))]
		"face": return "cara:%d" % int(offer.effect.get("number", 0))
		"coin": return "coin:" + offer.effect.coin_id
		"material", "element", "shell": return offer.kind + ":" + str(offer.effect.id)
		"sticker": return "sticker:" + str(offer.effect.id)
		"pack": return "pack:" + str(offer.effect.get("pack_kind", ""))
	return offer.kind

func _pick_purchase() -> Dictionary:
	var entries: Array = _offers()
	if entries.is_empty(): return {}
	if P.shop == "random":
		entries.shuffle()
		for entry in entries:
			if rng.randf() < 0.5: continue
			for variant in _variants(entry):
				var plan: Dictionary = _plan_of(variant)
				if plan.get("ok", false): return {"variant": variant, "value": 0.0}
		return {}
	if P.shop == "cheap":
		var found: Array = []
		for entry in entries:
			if entry.offer.kind not in ["coin", "sticker"]: continue
			var variant: Dictionary = _variants(entry)[0]
			var plan: Dictionary = _plan_of(variant)
			if plan.get("ok", false): found.append({"variant": variant, "value": 0.0, "price": plan.cost})
		if found.is_empty(): return {}
		found.sort_custom(func(a, b): return a.price < b.price)
		return found[0]
	var base := bench()
	var top := {}
	var top_score := 0.0
	var floor_value := maxf(base * 0.003, 0.05)
	for entry in entries:
		for variant in _variants(entry):
			var plan: Dictionary = _plan_of(variant)
			if plan.get("ok", false):
				var value := _noisy(_value_of_plan(variant, plan, base))
				if value <= floor_value: continue
				var score: float = value / maxf(float(plan.cost), 1.0)
				if plan.cost == 0: score = value * 100.0
				if score > top_score:
					top_score = score
					top = {"variant": variant, "value": value}
			elif plan.get("code", "") == "inventory_full" and entry.offer.kind == "coin":
				# Sin lugar: se vende una propia para comprar una mejor (cambio medalla por medalla, o moneda por moneda).
				for swap in _swap_options(entry, base):
					var swap_value := _noisy(swap.value)
					if swap_value <= maxf(base * 0.01, 0.1): continue
					var swap_score: float = swap_value / maxf(float(swap.net_price), 1.0)
					if swap_score > top_score:
						top_score = swap_score
						top = {"variant": variant, "value": swap_value, "swap": swap.coin_id}
	for pair in _pair_options(entries, base):
		var pair_value := _noisy(pair.value)
		if pair_value <= floor_value: continue
		var pair_score: float = pair_value / maxf(float(pair.price), 1.0)
		if pair_score > top_score:
			top_score = pair_score
			top = {"variant": pair.first, "then": pair.second, "value": pair_value}
	return top

## Cambios posibles para una moneda que no entra: sale una propia del mismo tipo y entra la oferta.
func _swap_options(entry: Dictionary, base: float) -> Array:
	var offer: Dictionary = entry.offer
	var id: String = offer.effect.coin_id
	var data: Dictionary = Coins.definition(id)
	var price: int = game.charged_price(offer)
	var passive: bool = data.type in ["passive", "active"]
	var owned: Array = (game.coin_inventory.equipped if passive else game.coin_inventory.consumables).duplicate()
	var result: Array = []
	var seen: Array = []
	for item in owned:
		var old_id: String = item.coin_id
		if old_id in seen or old_id in sold_visit or old_id == id: continue
		seen.append(old_id)
		if not Coins.can_replace(game.coin_inventory, item.instance_id, id) or not Coins.can_remove(game.coin_inventory, old_id): continue
		var resale: int = int(Coins.definition(old_id).resale)
		if game.cash + resale < price: continue
		var after := _bench_swapped(item.instance_id, id, passive)
		var value: float = after - base + _coin_extra(id, base) - _coin_extra(old_id, base)
		result.append({"coin_id": old_id, "value": value, "net_price": price - resale})
	return result

func _bench_swapped(instance_id: int, incoming_id: String, passive: bool) -> float:
	var saved := _capture()
	var inventory: Dictionary = game.coin_inventory
	var list: Array = inventory.equipped if passive else inventory.consumables
	for i in range(list.size()):
		if list[i].instance_id == instance_id:
			list.remove_at(i)
			break
	if passive:
		game.coin_instance_sequence += 1
		inventory.equipped.append(Coins.instance(incoming_id, game.coin_instance_sequence))
		Coins.refresh_capacity(inventory)
	var after := bench()
	_restore(saved)
	return after

## Pares material + elemento sobre el mismo dado: solos casi no se ven, juntos arman la sinergia.
func _pair_options(entries: Array, base: float) -> Array:
	var materials: Array = entries.filter(func(e): return e.offer.kind == "material")
	var elements: Array = entries.filter(func(e): return e.offer.kind == "element")
	var result: Array = []
	if materials.is_empty() or elements.is_empty(): return result
	for m in materials:
		for e in elements:
			var price: int = game.charged_price(m.offer) + game.charged_price(e.offer)
			if price > game.cash: continue
			var best := {}
			for die_id in range(5):
				var first := {"section": m.section, "offer": m.offer, "target": {"die_id": die_id}}
				var second := {"section": e.section, "offer": e.offer, "target": {"die_id": die_id}}
				var saved := _capture()
				var plan_first: Dictionary = _plan_of(first)
				var value := -1e9
				if plan_first.get("ok", false):
					game._apply_changes(plan_first.changes)
					var plan_second: Dictionary = _plan_of(second)
					if plan_second.get("ok", false):
						game._apply_changes(plan_second.changes)
						value = bench() - base
				_restore(saved)
				if value > -1e8 and (best.is_empty() or value > best.value):
					best = {"first": first, "second": second, "value": value, "price": price}
			if not best.is_empty(): result.append(best)
	return result

func _try_refresh() -> bool:
	if game.is_seed_shop_visit(): return false
	if game.free_renewals == 0 and P.shop == "bench": _use_kind("use_free_renewal")
	for section in ["stickers", "components", "coins"]:
		var price: int = game.renewal_price(section)
		if game.cash - price < 6 + 2 * game.reroll_prices.get(section, 1): continue
		if game.refresh_shop(section): return true
	return false

# ------------------------------------------------------------------ recompensas, reparación, paquetes

func do_repair() -> void:
	var ids: Array = []
	if P.shop == "bench" and not game.repair_resolution.available_ids.is_empty():
		if _use_kind("use_repair_all"): return
		_use_kind("use_repair_free")
	if P.repair:
		var available: Array = game.repair_resolution.available_ids.duplicate()
		var spent := 0
		for id in available:
			var quote: Dictionary = game.repair_quote(ids + [id])
			if quote.valid and game.cash - quote.cost >= 3:
				ids.append(id)
				spent = quote.cost
	if not game.resolve_repairs(ids): game.resolve_repairs([])

func do_reward() -> void:
	if game.phase != "bonus" and not game.perk_is("dice"): return
	var pending: Dictionary = game.pending_reward
	if pending.is_empty(): return
	if P.reward != "bench":
		_reward_simple()
		return
	var base := bench()
	var best := {}
	var best_value := 0.0
	var options: Array = pending.get("choices", [])
	var indexes: Array = range(options.size()) if not options.is_empty() else [-1]
	for index in indexes:
		if index >= 0: game.choose_reward(index)
		for target in _reward_targets():
			if not game.set_reward_target(target) and not target.is_empty(): continue
			var plan: Dictionary = game.reward_preview()
			if not plan.get("ok", false): continue
			var value := _noisy(_gain_of_changes(plan.changes, base))
			if value > best_value:
				best_value = value
				best = {"index": index, "target": target}
	if best.is_empty():
		if pending.get("source", "") == "skip" or not options.is_empty():
			# Sin ganancia medible: igual se toma la primera opción válida (es gratis).
			_reward_simple()
		else: game.skip_reward()
		return
	if best.index >= 0: game.choose_reward(best.index)
	game.set_reward_target(best.target)
	var label := _label(game.reward_offer())
	if game.take_reward().get("ok", false): _record_reward(label)

func _reward_targets() -> Array:
	var offer: Dictionary = game.pending_reward.get("offer", {})
	var kind: String = offer.get("kind", "")
	var targets: Array = []
	if offer.is_empty(): return targets
	if kind == "global":
		for number in range(1, 7): targets.append({"number": number})
	elif kind == "face":
		var counts: Dictionary = {}
		for die in game.dice:
			for number in die.faces: counts[number] = int(counts.get(number, 0)) + 1
		var wanted := 1
		var wanted_count := -1
		for number in counts:
			if counts[number] > wanted_count or (counts[number] == wanted_count and number > wanted):
				wanted = number
				wanted_count = counts[number]
		for die in game.dice:
			if die.faces.has(wanted): continue
			var worst := 0
			var worst_count := 99
			for index in range(die.faces.size()):
				var c: int = int(counts.get(die.faces[index], 0))
				if c < worst_count:
					worst_count = c
					worst = index
			targets.append({"die_id": die.id, "face_index": worst, "number": wanted})
		if targets.is_empty():
			targets.append({"die_id": 0, "face_index": 0})
	else:
		for die_id in range(5): targets.append({"die_id": die_id})
	return targets

func _reward_simple() -> void:
	var pending: Dictionary = game.pending_reward
	var options: Array = pending.get("choices", [])
	if not options.is_empty() and pending.get("offer", {}).is_empty():
		game.choose_reward(rng.randi_range(0, options.size() - 1) if P.reward == "random" else 0)
	for target in _reward_targets():
		game.set_reward_target(target)
		if game.reward_preview().get("ok", false):
			var label := _label(game.reward_offer())
			if game.take_reward().get("ok", false): _record_reward(label)
			return
	game.skip_reward()

func _record_reward(label: String) -> void:
	purchases.append({"level": game.level_index + 1, "rival": game.rival, "what": "reward:" + label, "price": 0, "gain": 0})

func do_sticker_choice() -> void:
	var pack: Dictionary = game.pending_sticker_pack
	if pack.is_empty():
		game.phase = "shop"
		return
	var base := bench() if P.shop == "bench" else 0.0
	var pick: String = pack.items[0]
	if P.shop == "random": pick = pack.items[rng.randi_range(0, pack.items.size() - 1)]
	elif P.shop == "bench":
		var best_value := -1.0
		for id in pack.items:
			var upgraded: Dictionary = Stickers.increased(game.cup.stickers, [id], game.sticker_catalog)
			if not upgraded.valid: continue
			var value := _noisy(_gain_of_changes({"stickers": upgraded.levels}, base))
			if value > best_value:
				best_value = value
				pick = id
	game.choose_sticker(pick)

func do_coin_choice() -> void:
	var options: Array = game.coin_choice_options()
	if options.is_empty():
		game._settle_coin_pack()
		return
	var base := bench() if P.shop == "bench" else 0.0
	var best := {}
	var best_value := -1e9
	for option in options:
		var replaces: Array = [0] if option.direct else option.replace
		for replace_id in replaces:
			var value := rng.randf() if P.shop != "bench" else _coin_option_value(option.id, replace_id, base)
			if value > best_value:
				best_value = value
				best = {"id": option.id, "replace": replace_id}
	if best.is_empty() or not game.choose_coin(best.id, best.replace):
		# Nada legal: cerrar el paquete para no trabar la partida.
		game.pending_coin_pack = {}
		if game.phase == "perk": game._finish_perk()
		else: game.phase = "shop"

func _coin_option_value(id: String, replace_id: int, base: float) -> float:
	var saved := _capture()
	var inventory: Dictionary = game.coin_inventory
	if replace_id != 0:
		for i in range(inventory.equipped.size()):
			if inventory.equipped[i].instance_id == replace_id:
				inventory.equipped.remove_at(i)
				break
		for i in range(inventory.consumables.size()):
			if inventory.consumables[i].instance_id == replace_id:
				inventory.consumables.remove_at(i)
				break
	if Coins.definition(id).type == "passive":
		game.coin_instance_sequence += 1
		inventory.equipped.append(Coins.instance(id, game.coin_instance_sequence))
		Coins.refresh_capacity(inventory)
	var after := bench()
	_restore(saved)
	var old_extra := 0.0
	if replace_id != 0:
		for item in saved.inventory.equipped + saved.inventory.consumables:
			if item.instance_id == replace_id: old_extra = _coin_extra(item.coin_id, base)
	return after - base + _coin_extra(id, base) - old_extra

func do_perk() -> void:
	if not game.pending_sticker_pack.is_empty(): do_sticker_choice()
	elif not game.pending_coin_pack.is_empty(): do_coin_choice()
	elif not game.pending_reward.is_empty(): do_reward()
	elif game.perk_is("cash"): game.claim_cash_perk()
	else: game.skip_perk()

# ------------------------------------------------------------------ campaña

func _record_encounter(won: bool) -> void:
	var key := "%d:%d" % [game.level_index, game.rival]
	if key == last_recorded: return
	last_recorded = key
	var kind := "seed" if game.is_seed() else ("boss" if game.is_boss() else "normal")
	var target: int = game.target()
	var hands: Array = game.history.map(func(entry): return [entry.score.rows[0].get("category", "") if not entry.score.rows.is_empty() else "", int(entry.score.total)])
	encounters.append({"level": game.level_index + 1, "rival": game.rival, "kind": kind, "boss": game.boss_rule.get("id", ""), "target": target, "points": game.points,
		"hands": game.hand, "won": won, "margin": snapped(float(game.points) / float(maxi(target, 1)), 0.001), "cash": game.cash, "plays": hands})

func _stuck_guard() -> bool:
	steps += 1
	return steps < 20000

## Un paso de la campaña. false cuando terminó o no hay salida.
func step() -> bool:
	if not _stuck_guard(): return false
	match game.phase:
		"level_intro": game.play_next()
		"play": play_hand()
		"hand_result":
			if game.points >= game.target():
				_record_encounter(true)
				if not game.close_encounter(): return false
			elif not game.next_hand(): return false
		"reward":
			if not game.continue_after_reward(): return false
		"repair": do_repair()
		"bonus": do_reward()
		"lobby":
			shop_actions = 0
			blacklisted = []
			if P.spec: pick_spec_category()
			if game.shop_available():
				if game.open_shop(): _begin_shop_visit()
			else: game.play_next()
		"shop": do_shop()
		"purchase_target": game.cancel_purchase()
		"sticker_choice": do_sticker_choice()
		"coin_choice": do_coin_choice()
		"perk": do_perk()
		"lost":
			_record_encounter(false)
			return false
		"won": return false
		_: return false
	return true

func pick_spec_category() -> void:
	spec_category = ""
	var best := 0
	for id in game.cup.stickers:
		if int(game.cup.stickers[id]) > best:
			best = int(game.cup.stickers[id])
			spec_category = _category_of_sticker(id)

func _category_of_sticker(id: String) -> String:
	for category in Rules.BASES:
		if Rules.sticker_for(category) == id: return category
	return ""

func build_summary() -> Dictionary:
	var dice_rows: Array = []
	for die in game.dice:
		dice_rows.append({"material": die.material, "element": die.element, "shell": die.shell, "faces": die.faces.duplicate()})
	return {"coins": game.passives.duplicate(), "consumables": game.coin_inventory.consumables.map(func(item): return item.coin_id), "dice": dice_rows,
		"global_points": game.global_points.duplicate(), "stickers": game.cup.stickers.duplicate(), "cash": game.cash}
