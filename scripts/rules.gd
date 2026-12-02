extends RefCounted
## Pure scoring functions: dice identity never changes when points are improved.
const NumberUpgrades = preload("res://scripts/number_upgrades.gd")
const Materials = preload("res://scripts/materials.gd")
const Elements = preload("res://scripts/elements.gd")
const Gems = preload("res://scripts/gems.gd")
const Stickers = preload("res://scripts/stickers.gd")
const Synergies = preload("res://scripts/synergies.gd")

const BASES = {"Par": 5, "Doble par": 15, "Trío": 10, "Escalera": 20, "Full": 30, "Póker": 40, "Generala": 50, "Sin combinación": 0}
# Doble par has no extra served bonus until its value is defined by design.
const SERVED = {"Escalera": 25, "Full": 35, "Póker": 45, "Generala": 100}
const Coins = preload("res://scripts/coins.gd")
const CoinEffects = preload("res://scripts/coin_effects.gd")
const BossRules = preload("res://scripts/boss_rules.gd")
const COINS = Coins.DATA
const PASSIVES = Coins.PASSIVES
const CONSUMABLES = Coins.CONSUMABLES

const STRAIGHT4_SETS = [[1, 2, 3, 4], [2, 3, 4, 5], [3, 4, 5, 6], [1, 4, 5, 6]]

static func category(values: Array, rules: Dictionary = {}) -> String:
	var counts: Dictionary = {}
	for value in values:
		counts[value] = counts.get(value, 0) + 1
	var sizes: Array = counts.values()
	sizes.sort()
	if values.size() == 2 and sizes == [2]: return "Par"
	if values.size() == 3 and sizes == [3]: return "Trío"
	if values.size() == 4 and sizes == [2, 2]: return "Doble par"
	if values.size() == 4 and sizes == [4]: return "Póker"
	if values.size() == 5:
		if sizes == [5]: return "Generala"
		if sizes == [2, 3]: return "Full"
		var sorted := values.duplicate()
		sorted.sort()
		if sorted in [[1, 2, 3, 4, 5], [2, 3, 4, 5, 6], [1, 3, 4, 5, 6]]: return "Escalera"
	if values.size() == 4 and rules.get("straight4", false):
		var sorted4 := values.duplicate()
		sorted4.sort()
		if sorted4 in STRAIGHT4_SETS: return "Escalera"
	return ""

## Orden para mostrar una escalera: de menor a mayor y, si va al as (3-4-5-6-1 o 4-5-6-1), el 1 al final.
## Devuelve las posiciones de `values` en ese orden; solo es presentación, no toca el grupo.
static func straight_display_order(values: Array) -> Array:
	var order: Array = range(values.size())
	order.sort_custom(func(a, b): return values[a] < values[b] or (values[a] == values[b] and a < b))
	if values.has(1) and values.has(6): order.push_back(order.pop_front())
	return order

## Number a die counts as inside a group: only the wildcard rule changes a result of 1.
static func effective_value(die: Dictionary, group: Dictionary, rules: Dictionary) -> int:
	if rules.get("wildcard", false) and die.get("value", 0) == 1:
		return group.get("assigned", {}).get(die.get("id", -1), 1)
	return die.get("value", 0)

## Deterministic wildcard assignment for a chosen set: best category base, then highest face sum,
## ties to the lowest numbers. The result is stored in the group so preview == score == save.
## `taken`: categorías que ya no se pueden anotar contra este rival; el comodín busca otra antes que devolver una de esas.
static func resolve_wildcards(dice: Array, ids: Array, rules: Dictionary, taken: Array = []) -> Dictionary:
	var wild: Array = []
	var fixed: Array = []
	for id in ids:
		if rules.get("wildcard", false) and dice[id].value == 1: wild.append(id)
		else: fixed.append(dice[id].value)
	if wild.is_empty(): return {"category": category(fixed, rules), "assigned": {}}
	var best := {"category": "", "assigned": {}, "key": -1, "taken": taken}
	var picks: Array = []
	_assign(wild, 0, 1, fixed, picks, rules, best)
	# Si solo salen categorías ya usadas se devuelve igual la mejor, para poder decir cuál está repetida.
	if best.category.is_empty() and not taken.is_empty(): return resolve_wildcards(dice, ids, rules)
	return {"category": best.category, "assigned": best.assigned}

static func _assign(wild: Array, at: int, minimum: int, fixed: Array, picks: Array, rules: Dictionary, best: Dictionary) -> void:
	if at == wild.size():
		var values: Array = fixed + picks
		var cat := category(values, rules)
		if cat.is_empty() or cat in best.taken: return
		var total := 0
		for value in values: total += value
		var key: int = BASES[cat] * 100 + total
		if key > best.key:
			best.key = key
			best.category = cat
			best.assigned = {}
			for i in range(wild.size()): best.assigned[wild[i]] = picks[i]
		return
	for number in range(minimum, 7):
		picks.append(number)
		_assign(wild, at + 1, number, fixed, picks, rules, best)
		picks.pop_back()

static func validate_groups(dice: Array, groups: Array, rules: Dictionary = {}) -> Array:
	var used: Dictionary = {}
	for index in range(dice.size()):
		if not dice[index] is Dictionary:
			return ["Dado inválido."]
		var number = dice[index].get("value", 0)
		if not number is int or number < 1 or number > 6:
			return ["El dado no tiene un resultado válido."]
		if dice[index].get("id", index) != index:
			return ["La identidad del dado no coincide con su posición."]
	for group in groups:
		if not group is Dictionary or not group.get("ids", null) is Array or group.ids.is_empty():
			return ["Grupo vacío o inválido."]
		var values: Array = []
		for id in group.ids:
			if not id is int or id < 0 or id >= dice.size() or used.has(id):
				return ["Un dado está repetido o no existe."]
			used[id] = true
			values.append(effective_value(dice[id], group, rules))
		var assigned = group.get("assigned", {})
		if not assigned is Dictionary or (not assigned.is_empty() and not rules.get("wildcard", false)):
			return ["Asignación de comodín inválida."]
		for key in assigned:
			if not key is int or key not in group.ids or dice[key].value != 1 or not assigned[key] is int or assigned[key] < 1 or assigned[key] > 6:
				return ["Asignación de comodín inválida."]
		var detected := category(values, rules)
		if detected.is_empty() or detected != group.get("category", ""):
			return ["La categoría no coincide con la selección exacta."]
	return []

static func _sum(entries: Array) -> float:
	var result := 0.0
	for entry in entries:
		result += float(entry.amount)
	return result

static func _product(entries: Array) -> float:
	var result := 1.0
	for entry in entries:
		result *= float(entry.amount)
	return result

static func resolve_die(die: Dictionary, additions: Array = [], factors: Array = []) -> Dictionary:
	# Explicit, already-earned contributions. Reading a die never activates powers.
	var before_factors: float = float(die.value) + _sum(additions)
	return {
		"id": die.id, "number": die.value, "face_index": die.get("face_index", -1),
		"base_points": float(die.value),
		"point_additions": additions.duplicate(true),
		"point_factors": factors.duplicate(true),
		"before_factors": before_factors,
		"points": before_factors * _product(factors)
	}

static func resolve_group(base: float, dice_points: float, added_points: float,
		multiplier_base: float = 1.0, additions: Array = [], factors: Array = [], copies: Array = []) -> Dictionary:
	# Shared arithmetic for scoring and controlled fixtures. No catalog/dispatch system.
	var subtotal := base + dice_points + added_points
	var multiplier_sum := multiplier_base + _sum(additions)
	var multiplier := multiplier_sum * _product(factors)
	var original_total := subtotal * multiplier
	var copy_count := _sum(copies)
	return {
		"base": base, "dice": dice_points, "added": added_points, "subtotal": subtotal,
		"multiplier_base": multiplier_base, "multiplier_additions": additions.duplicate(true),
		"multiplier_sum": multiplier_sum, "multiplier_factors": factors.duplicate(true),
		"multiplier": multiplier, "original_total": original_total,
		"copies": copies.duplicate(true), "copy_count": copy_count,
		"total": original_total * (1.0 + copy_count)
	}

static func finish_score(rows: Array, served: bool, errors: Array = []) -> Dictionary:
	var raw_total := 0.0
	if errors.is_empty():
		for row in rows:
			raw_total += float(row.total)
	return {
		"total": int(floor(raw_total + 0.5)), "raw_total": raw_total,
		"rows": rows.duplicate(true) if errors.is_empty() else [],
		"served": served, "valid": errors.is_empty(), "errors": errors.duplicate()
	}

## Prohibición del jefe, salvo la generala con «Ojo que todo lo ve» (C82).
static func forbids(boss_context: Dictionary, category: String, rules: Dictionary) -> bool:
	if category == "Generala" and rules.get("generala_free", false): return false
	return BossRules.forbidden(boss_context, category)

## Sticker del termo que cubre una categoría ("" si ninguno).
static func sticker_for(category: String) -> String:
	for id in Stickers.CATEGORIES:
		if category in Stickers.CATEGORIES[id]: return id
	return ""

## Niveles de sticker con los que se calcula esta mano: «Cebador eterno» (C77) los duplica y «Sticker prestado» (U24) suma
## uno al de la categoría anotada (si no había, cuenta como nivel 1). Solo stickers con datos de balance.
static func hand_sticker_levels(levels: Dictionary, catalog: Dictionary, combo: String, rules: Dictionary) -> Dictionary:
	var result: Dictionary = levels.duplicate()
	if rules.get("sticker_double", false):
		for id in result: result[id] = int(result[id]) * 2
	var own := sticker_for(combo)
	if rules.get("sticker_plus", false) and combo != "Sin combinación" and own != "" and Stickers.defined(own, catalog):
		result[own] = int(result.get(own, 0)) + 1
	return result

## Copia del dado marcada con lo que el jefe le apaga, para las medallas de elemento y material puntual.
static func live_die(die: Dictionary, boss_context: Dictionary) -> Dictionary:
	var live := die.duplicate()
	if BossRules.suspended(boss_context, "element", die.get("element", "")): live["off_element"] = true
	if BossRules.suspended(boss_context, "material", Materials.base_of(die.get("material", "basic"))): live["off_material"] = true
	if BossRules.suspended(boss_context, "shell", die.get("shell", "")): live["off_shell"] = true
	return live

## Materiales y elementos de las sinergias activas de un dado: las medallas de ese material o elemento cuentan el doble en
## ese dado (decisión 7.15: la sinergia potencia el efecto de la medalla).
static func synergy_tags(syn_ids: Array) -> Array:
	var tags: Array = []
	for id in syn_ids:
		for tag in [Synergies.material_of(id), Synergies.element_of(id)]:
			if tag not in tags: tags.append(tag)
	return tags

## Reglas con las que se evalúa el elemento de un dado con sinergias: Soldadura y Fogón dejan activar el fuego con
## cualquier número; Batea y Aljibe, el agua.
static func synergy_element_rules(rules: Dictionary, syn_ids: Array) -> Dictionary:
	if syn_ids.is_empty(): return rules
	var result := rules.duplicate()
	var fire_syn := syn_ids.any(func(id): return Synergies.element_of(id) == "fire")
	var water_syn := syn_ids.any(func(id): return Synergies.element_of(id) == "water")
	if "solder" in syn_ids or (fire_syn and rules.get("fire_any_syn", false)): result["fire_any"] = true
	if "panning" in syn_ids or (water_syn and rules.get("water_any_syn", false)): result["water_any"] = true
	return result

## Dados de la pareja de una sinergia «pair» a la que pertenece `index` (o solo él).
static func _synergy_members(list: Array, id: String, index: int) -> Array:
	for entry in list:
		if entry.id == id and index in entry.dice: return entry.dice
	return [index]

## Puntos propios que agregan las sinergias a un dado de la combinación (fuente `synergy:<id>:<dado>`). Los aportes al
## multiplicador van a `mult_out` para sumarse después con los del grupo.
static func synergy_points(dice: Array, index: int, number: int, group_ids: Array, syn_ids: Array, list: Array,
		element_effect: Dictionary, steel_bonus: float, wood_bonus: float, element_factor: float, material_factor: float,
		rules: Dictionary, mult_out: Array) -> Array:
	var result: Array = []
	var die: Dictionary = dice[index]
	var tag := ":" + str(die.id)
	var element_on: bool = element_effect.get("active", false)
	var element_id: String = element_effect.get("id", "")
	if "forge" in syn_ids and element_id == "fire" and element_on and steel_bonus > 0:
		result.append({"source": "synergy:forge" + tag, "amount": steel_bonus * (Synergies.number("forge_factor") - 1.0)})
	if "temper" in syn_ids and steel_bonus > 0:
		result.append({"source": "synergy:temper" + tag, "amount": steel_bonus * (Synergies.number("temper_factor") - 1.0)})
	if "vein" in syn_ids:
		var earth: float = (float(element_effect.get("points", 0.0)) * element_factor) if element_id == "earth" else 0.0
		var extra := (steel_bonus + earth) * (Synergies.number("vein_factor") - 1.0)
		if extra > 0: result.append({"source": "synergy:vein" + tag, "amount": extra})
	if "firewood" in syn_ids and element_id == "fire" and element_on and wood_bonus > 0:
		result.append({"source": "synergy:firewood" + tag, "amount": wood_bonus * (Synergies.number("firewood_factor") - 1.0)})
	if "irrigation" in syn_ids:
		var shared := 0.0
		for other in _synergy_members(list, "irrigation", index):
			if other != index: shared += Materials.wood_points(dice[other]) * material_factor
		if shared > 0: result.append({"source": "synergy:irrigation" + tag, "amount": shared})
	if "grounding" in syn_ids:
		var copper := Materials.copper_multiplier(die) * material_factor
		if copper > 0: result.append({"source": "synergy:grounding" + tag, "amount": copper * Synergies.number("grounding_points")})
	# Electricidad: coincidencias de más (Electroimán, Pararrayos, Rayo), la ganancia de Contacto y el doble de Rayo.
	if element_id == "electricity":
		var gain: float = Elements.CATALOG.electricity.gain
		var extra_magnet := 0
		if "electromagnet" in syn_ids:
			for other in group_ids:
				if other != index and int(dice[other].value) != number and Materials.is_metal(str(dice[other].get("material", ""))) and not dice[other].get("off_material", false): extra_magnet += 1
		var extra_rod := 1 if rules.get("elec_extra_syn", false) else 0
		var extra_light := 0
		if "lightning" in syn_ids:
			for other in _synergy_members(list, "lightning", index): extra_light += Materials.wood_memory_of(dice[other], number)
		var matches: int = int(element_effect.get("matches", 0)) + extra_magnet + extra_rod + extra_light
		if extra_magnet > 0: result.append({"source": "synergy:electromagnet" + tag, "amount": gain * extra_magnet * element_factor})
		if extra_rod > 0: result.append({"source": "coin:syn_rod", "amount": gain * extra_rod * element_factor})
		if extra_light > 0: result.append({"source": "synergy:lightning" + tag, "amount": gain * extra_light * element_factor})
		var contact := 0.0
		if "contact" in syn_ids and matches > 0:
			contact = (Synergies.number("contact_gain") - gain) * matches * element_factor
			result.append({"source": "synergy:contact" + tag, "amount": contact})
		if "lightning" in syn_ids and matches > 0:
			var total := gain * matches * element_factor + contact
			result.append({"source": "synergy:lightning" + tag, "amount": total * (Synergies.number("lightning_factor") - 1.0)})
		if "conductor" in syn_ids and matches > 0:
			mult_out.append({"source": "synergy:conductor" + tag, "amount": Synergies.number("conductor_mult") * matches})
	if "solder" in syn_ids: mult_out.append({"source": "synergy:solder" + tag, "amount": Synergies.number("solder_mult")})
	if "patina" in syn_ids and element_id == "water" and element_on: mult_out.append({"source": "synergy:patina" + tag, "amount": Synergies.number("patina_mult")})
	if "kite" in syn_ids and Materials.wood_count(die) > 0: mult_out.append({"source": "synergy:kite" + tag, "amount": Synergies.number("kite_mult") * Materials.wood_count(die)})
	return result

static func impulse_ids(boost: Variant) -> Array:
	# Compatibility: the old bool meant the single Impulso (U01).
	if boost is Array: return boost.duplicate()
	return ["boost"] if boost == true else []

static func score(dice: Array, groups: Array, passives: Array, boost: Variant, served: bool, global_points: Dictionary = {}, sticker_levels: Dictionary = {}, sticker_catalog: Dictionary = {}, boss_context: Dictionary = {}, coin_context: Dictionary = {}) -> Dictionary:
	var effective_passives: Array = passives.filter(func(id): return not BossRules.suspended(boss_context, "coin", id))
	var effective_impulses: Array = impulse_ids(boost).filter(func(id): return not BossRules.suspended(boss_context, "coin", id))
	var rules := CoinEffects.rules(effective_passives)
	# Monedas de un uso que valen como regla durante la mano (Comodín de un uso, Chaparrón, Doble o nada…).
	for flag in coin_context.get("hand_flags", []): rules[flag] = true
	var errors := validate_groups(dice, groups, rules)
	if not boss_context.is_empty() and not BossRules.valid_rule(boss_context): errors.append("Regla de jefe inválida.")
	for group in groups:
		if group is Dictionary and forbids(boss_context, group.get("category", ""), rules): errors.append("El jefe prohíbe " + group.category + ".")
		if group is Dictionary and group.get("ids") is Array and BossRules.abducted(boss_context) in group.ids: errors.append("El dado abducido no puede agruparse.")
	# Un solo grupo por mano, y contra un mismo rival cada categoría se anota una sola vez. La partida pasa las ya
	# anotadas en `scored_categories`; sin esa clave (cálculos sueltos) no se controla.
	if coin_context.has("scored_categories"):
		if groups.size() > 1: errors.append("Solo se anota un grupo por mano.")
		for group in groups:
			if group is Dictionary and group.get("category", "") in coin_context.scored_categories:
				errors.append(group.category + " no se puede anotar dos veces contra el mismo rival.")
	if not Stickers.valid_levels(sticker_levels, sticker_catalog):
		errors.append("Sticker sin datos de nivel o balance válidos.")
	# Categoría de la mano (un solo grupo): la usan los stickers prestados y las medallas que multiplican la mano entera.
	var combo: String = groups[0].get("category", "Sin combinación") if not groups.is_empty() and groups[0] is Dictionary else "Sin combinación"
	if not NumberUpgrades.valid_points(global_points):
		errors.append("Mejoras globales inválidas.")
	for coin in passives:
		if coin not in PASSIVES:
			errors.append("Moneda pasiva desconocida.")
	for id in impulse_ids(boost):
		if id not in CONSUMABLES: errors.append("Moneda de un uso desconocida.")
	if not errors.is_empty():
		return finish_score([], served, errors)
	# Same context builder for preview and scoring: state is read, never written, here.
	var rolls_made: int = coin_context.get("rolls_made", 1 if served else 2)
	var sticker_total := 0
	for level in sticker_levels.values(): sticker_total += int(level)
	var context := {"hand": 1, "level": 1, "rolls_made": rolls_made, "rolls_left": maxi(3 - rolls_made, 0), "cash": 0,
		"equipped_count": passives.size(), "sticker_total": sticker_total, "states": {}, "double_mult": false}
	context.merge(coin_context, true)
	var double_mult: bool = context.double_mult and not BossRules.suspended(boss_context, "coin", "double_mult")
	var levels := hand_sticker_levels(sticker_levels, sticker_catalog, combo, rules)
	# Asado y Copa del mundo: el efecto de cada elemento / material cuenta tres veces (01/12/2026).
	var element_factor := CoinEffects.component_factor(effective_passives, "element")
	var material_factor := CoinEffects.component_factor(effective_passives, "material")
	# Factores de la mano entera: La casa (C79), Todo o nada (C75) y Doble o nada (U26).
	var whole_hand := CoinEffects.hand_factors(effective_passives, combo)
	if rules.get("double_or_nothing", false):
		whole_hand.append({"source": "consumable:double_or_nothing", "amount": 2.0 if combo in Coins.DOUBLE_OR_NOTHING_WINS else 0.5})
	var rows: Array = []
	var used: Dictionary = {}
	var counts: Dictionary = {}
	var actual := groups.duplicate(true)
	for group in groups:
		for index in group.ids:
			used[index] = true
	if BossRules.abducted(boss_context) >= 0: used[BossRules.abducted(boss_context)] = true
	var leftovers: Array = []
	for index in range(dice.size()):
		if not used.has(index): leftovers.append(index)
	if not leftovers.is_empty():
		actual.append({"ids": leftovers, "category": "Sin combinación"})
	# Sinergias (tema 7): solo las de la combinación anotada. Los dados llegan marcados con lo que apaga el jefe.
	var live_all: Array = dice.map(func(die): return live_die(die, boss_context))
	var combo_ids: Array = []
	for group in groups: combo_ids.append_array(group.ids)
	var synergy := Synergies.active(live_all, combo_ids, leftovers, rules) if combo != "Sin combinación" else {"list": [], "by_die": {}}
	context["synergy_count"] = synergy.list.size()
	for group in actual:
		var cat: String = group.category
		var category_base: int = BASES[cat]
		var base: int = SERVED.get(cat, category_base) if served else category_base
		var face_points := 0.0
		var own_points := 0.0
		var die_rows: Array = []
		var numbers: Dictionary = {}
		var live_dice: Array = []
		for index in group.ids:
			var die: Dictionary = dice[index]
			var live := live_die(die, boss_context)
			var syn_ids: Array = synergy.by_die.get(index, []) if cat != "Sin combinación" else []
			live["syn_tags"] = synergy_tags(syn_ids)
			live_dice.append(live)
			var number: int = effective_value(die, group, rules)
			numbers[index] = number
			var shown: Dictionary = die
			if number != die.value:
				shown = die.duplicate()
				shown.value = number
			var additions: Array = []
			var global_bonus: int = global_points.get(str(number), 0)
			# Espejo (C101): en los dados de la combinación, la mejora de número cuenta una vez más por copia.
			if global_bonus > 0 and cat != "Sin combinación": global_bonus *= 1 + int(CoinEffects.sum_of(effective_passives, "number_factor"))
			if global_bonus > 0:
				additions.append({"source": "number:global:" + str(number), "amount": global_bonus})
			var face_loss: float = number - number * BossRules.face_scale(boss_context, number)
			if face_loss > 0: additions.append({"source": "boss:face:" + str(number), "amount": -face_loss})
			var steel_bonus := 0.0 if BossRules.suspended(boss_context, "material", Materials.base_of(die.material)) else Materials.steel_points(die) * material_factor
			if steel_bonus > 0:
				additions.append({"source": "material:steel:" + str(die.id), "amount": steel_bonus})
			var wood_bonus := Materials.wood_points(die) * material_factor
			if wood_bonus > 0 and cat != "Sin combinación": additions.append({"source": "material:wood:" + str(die.id), "amount": wood_bonus})
			var element_effect := {} if BossRules.suspended(boss_context, "element", die.get("element", "")) else Elements.evaluate(die, dice, group.ids, cat, synergy_element_rules(rules, syn_ids))
			if not element_effect.is_empty() and element_effect.points > 0:
				additions.append({"source": element_effect.source, "amount": element_effect.points * element_factor})
			var syn_mult: Array = []
			if not syn_ids.is_empty():
				additions.append_array(synergy_points(live_all, index, number, group.ids, syn_ids, synergy.list, element_effect, steel_bonus, wood_bonus, element_factor, material_factor, rules, syn_mult))
			additions.append_array(CoinEffects.die_points(effective_passives, effective_impulses, live, number, context))
			var shell_effect := Gems.evaluate(die, cat, BossRules.suspended(boss_context, "shell", die.shell))
			var own_factors: Array = []
			if not shell_effect.is_empty() and shell_effect.point_factor != 1.0:
				own_factors.append({"source": shell_effect.source, "amount": shell_effect.point_factor})
			var detail := resolve_die(shown, additions, own_factors)
			if not syn_ids.is_empty():
				detail["synergies"] = syn_ids.duplicate()
				detail["synergy_mult"] = syn_mult
			if live.get("off_material", false): detail["off_material"] = true
			if not shell_effect.is_empty(): detail.shell_effect = shell_effect
			if not element_effect.is_empty():
				detail.element_effect = element_effect
			if number != die.value: detail.wildcard = true
			die_rows.append(detail)
			face_points += number
			own_points += detail.points
		var multiplier_additions: Array = []
		var multiplier_factors: Array = []
		var copies: Array = []
		var sticker_effect := {} if BossRules.stickers_suspended(boss_context) else Stickers.evaluate(cat, levels, sticker_catalog)
		var sticker_points := 0.0
		if not sticker_effect.is_empty():
			sticker_points = sticker_effect.points
			if sticker_effect.multiplier_addition > 0:
				multiplier_additions.append({"source": sticker_effect.source, "amount": sticker_effect.multiplier_addition})
		for detail in die_rows:
			if not detail.has("shell_effect"): continue
			var effect: Dictionary = detail.shell_effect
			if effect.multiplier_addition > 0:
				multiplier_additions.append({"source": effect.source, "amount": effect.multiplier_addition})
			if effect.multiplier_factor != 1.0:
				multiplier_factors.append({"source": effect.source, "amount": effect.multiplier_factor})
			if effect.copies > 0:
				copies.append({"source": effect.source, "amount": effect.copies})
		var coin_points: Array = []
		if cat != "Sin combinación":
			for index in group.ids:
				var copper_bonus := 0.0 if BossRules.suspended(boss_context, "material", Materials.base_of(dice[index].material)) else Materials.copper_multiplier(dice[index]) * material_factor
				var wind_bonus := 0.0 if BossRules.suspended(boss_context, "element", dice[index].get("element", "")) else Elements.wind_multiplier(dice[index]) * element_factor
				if wind_bonus > 0:
					multiplier_additions.append({"source": "element:wind:" + str(dice[index].id), "amount": wind_bonus})
				if copper_bonus > 0:
					multiplier_additions.append({"source": "material:copper:" + str(dice[index].id), "amount": copper_bonus})
				var live_mult := live_die(dice[index], boss_context)
				live_mult["syn_tags"] = synergy_tags(synergy.by_die.get(index, []))
				multiplier_additions.append_array(CoinEffects.die_mult(effective_passives, live_mult, numbers[index], context))
			for detail in die_rows: multiplier_additions.append_array(detail.get("synergy_mult", []))
			multiplier_additions.append_array(CoinEffects.group_mult(effective_passives, cat, rules, context))
			multiplier_additions.append_array(CoinEffects.combo_mult(effective_passives, cat, live_dice, context))
			multiplier_factors.append_array(CoinEffects.category_factors(effective_passives, cat))
			multiplier_factors.append_array(CoinEffects.combo_factors(effective_passives, live_dice))
			coin_points = CoinEffects.group_points(effective_passives, cat, rules)
			coin_points.append_array(CoinEffects.synergy_points(effective_passives, context))
			multiplier_additions.append_array(CoinEffects.synergy_mult(effective_passives, context))
			multiplier_factors.append_array(CoinEffects.synergy_factors(effective_passives, context))
			if not sticker_effect.is_empty(): coin_points.append_array(CoinEffects.sticker_points(effective_passives, int(sticker_effect.level)))
			# Mult +2 (U10) se suma antes de Doble mult; solo combinaciones, nunca los sobrantes.
			var mult_bonus: int = 0 if BossRules.suspended(boss_context, "coin", "mult_plus2") else int(context.get("hand_mult_bonus", 0))
			if mult_bonus > 0: multiplier_additions.append({"source": "consumable:mult_plus2", "amount": float(mult_bonus)})
			if double_mult: multiplier_factors.append({"source": "consumable:double_mult", "amount": 2.0})
		var hand_factor := BossRules.hand_factor(boss_context)
		if hand_factor != 1.0: multiplier_factors.append({"source": "boss:roulette", "amount": hand_factor})
		multiplier_factors.append_array(whole_hand)
		var row := resolve_group(base, face_points, own_points - face_points + sticker_points + _sum(coin_points), 1.0, multiplier_additions, multiplier_factors, copies)
		# Obelisco (01/12/2026): el mult de la combinación al cuadrado, como un factor más igual al mult ya calculado.
		if cat != "Sin combinación":
			for source in CoinEffects.squares_mult(effective_passives):
				multiplier_factors.append({"source": source, "amount": row.multiplier})
				row = resolve_group(base, face_points, own_points - face_points + sticker_points + _sum(coin_points), 1.0, multiplier_additions, multiplier_factors, copies)
		if not sticker_effect.is_empty(): row.sticker_effect = sticker_effect
		row.merge({
			"category": cat, "ids": group.ids.duplicate(), "die_rows": die_rows,
			"category_base": category_base, "served_bonus": base - category_base, "coin_points": coin_points
		})
		if not group.get("assigned", {}).is_empty(): row["assigned"] = group.assigned.duplicate()
		if cat != "Sin combinación" and not synergy.list.is_empty(): row["synergies"] = synergy.list.duplicate(true)
		rows.append(row)
		if cat not in ["Par", "Doble par", "Sin combinación"]:
			counts[cat] = counts.get(cat, 0) + 1
	# Dados fuera de toda combinación (el abducido no cuenta); lo usa Sobrantes (C57).
	context["leftover_dice"] = leftovers.size()
	for item in CoinEffects.hand_rows(effective_passives, context):
		var flat := resolve_group(0, 0.0, item.points)
		flat.merge({"category": "Medalla · " + COINS[item.source.trim_prefix("coin:")].name, "category_base": 0,
			"served_bonus": 0, "ids": [], "die_rows": [], "source": item.source})
		rows.append(flat)
	# Bolsa de puntos (U11): fila plana fuera de todo multiplicador.
	var bag_points := 0 if BossRules.suspended(boss_context, "coin", "points_bag") else int(context.get("hand_points_bonus", 0))
	if bag_points > 0:
		var bag := resolve_group(0, 0.0, float(bag_points))
		bag.merge({"category": "Moneda · " + COINS["points_bag"].name, "category_base": 0,
			"served_bonus": 0, "ids": [], "die_rows": [], "source": "consumable:points_bag"})
		rows.append(bag)
	# Historical pure-scoring fixtures only: a five-die game cannot repeat trios.
	for cat in counts:
		if counts[cat] > 1:
			var bonus: int = (counts[cat] - 1) * BASES[cat]
			var row := resolve_group(bonus, 0.0, 0.0)
			row.merge({"category": "Repetición · " + cat, "category_base": bonus,
				"served_bonus": 0, "ids": [], "die_rows": []})
			rows.append(row)
	return finish_score(rows, served)

## `passives`: medallas activas que tocan el cobro (tema 8): Escalafón (exceso ×2 por copia, sin tope) y Casa llena
## (+$3 por mano sin usar, por copia).
static func reward(cash: int, points: int, target: int, hands_unused: int, base_reward := 8, passives: Array = []) -> Dictionary:
	# Repair debt never earns negative interest or creates an extra charge.
	var savings := maxi(cash, 0)
	var interest_raw: float = mini(savings, 10) * 0.2 + mini(maxi(savings - 10, 0), 20) * 0.1 + maxi(savings - 30, 0) * 0.05
	var excess_steps := maxi(0, int((points - target) / 10.0))
	var excess_factor := int(CoinEffects.sum_of(passives, "excess_factor"))
	var excess: int = mini(3, excess_steps) if excess_factor == 0 else mini(excess_steps * (1 + excess_factor), 1000000)
	var hand_cash := 2 + int(CoinEffects.sum_of(passives, "unused_hand_cash"))
	var result := {"base": base_reward, "hands": hands_unused * hand_cash, "excess": excess, "interest": int(floor(interest_raw))}
	result.total = result.base + result.hands + result.excess + result.interest
	return result
