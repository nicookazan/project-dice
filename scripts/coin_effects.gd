extends RefCounted
## Pure evaluation of the declarative `effects` in coins.gd. No state, no randomness.
const Coins = preload("res://scripts/coins.gd")

static func _each(ids: Array, kinds: Array) -> Array:
	var result: Array = []
	for id in ids:
		for effect in Coins.effects(id):
			if effect.kind in kinds: result.append({"id": id, "effect": effect})
	return result

## `element_is` y `material_is` (segunda tanda) miran un elemento o material puntual y respetan la suspensión del jefe:
## rules.gd marca el dado con `off_element` / `off_material` cuando el jefe los apaga. `lucky` compara con el número de
## la suerte del encuentro (`context.lucky_number`).
static func matches(filter: Dictionary, die: Dictionary, number: int, context: Dictionary = {}) -> bool:
	if filter.has("parity") and number % 2 != (0 if filter.parity == "even" else 1): return false
	if filter.has("numbers") and number not in filter.numbers: return false
	if filter.has("material") and die.get("material", "") not in filter.material: return false
	if filter.get("element", "") == "any" and die.get("element", "") == "": return false
	if filter.get("shell", "") == "any" and die.get("shell", "") == "": return false
	if filter.has("element_is") and (die.get("off_element", false) or die.get("element", "") not in filter.element_is): return false
	if filter.has("material_is") and (die.get("off_material", false) or die.get("material", "") not in filter.material_is): return false
	if filter.get("lucky", false) and number != int(context.get("lucky_number", 0)): return false
	return true

## Monto de un efecto por dado: un número fijo o "face" (el número del dado, Electricista).
static func die_amount(effect: Dictionary, number: int) -> float:
	return float(number) if str(effect.amount) == "face" else float(effect.amount)

## Decisión 7.15 (tema 7): una medalla de un elemento o material puntual cuenta el doble en un dado cuya sinergia activa
## usa ese elemento o material (rules.gd marca el dado con `syn_tags`).
static func synergy_boost(filter: Dictionary, die: Dictionary) -> float:
	var tags: Array = die.get("syn_tags", [])
	if tags.is_empty(): return 1.0
	for key in ["element_is", "material_is"]:
		for id in filter.get(key, []):
			if id in tags: return 2.0
	return 1.0

static func die_points(equipped: Array, impulses: Array, die: Dictionary, number: int, context: Dictionary = {}) -> Array:
	var result: Array = []
	for item in _each(equipped, ["die_points_if"]):
		if matches(item.effect.filter, die, number, context):
			result.append({"source": "coin:" + item.id, "amount": die_amount(item.effect, number) * synergy_boost(item.effect.filter, die)})
	for item in _each(impulses, ["impulse"]):
		if number in item.effect.numbers:
			result.append({"source": "consumable:" + item.id, "amount": float(item.effect.amount)})
	return result

static func die_mult(equipped: Array, die: Dictionary, number: int, context: Dictionary = {}) -> Array:
	# Dice-level multiplier additions only count for dice inside a combination.
	var result: Array = []
	for item in _each(equipped, ["die_mult_if"]):
		if matches(item.effect.filter, die, number, context):
			result.append({"source": "coin:" + item.id, "amount": die_amount(item.effect, number) * synergy_boost(item.effect.filter, die)})
	return result

## Medallas de sinergia (C88–C99) que miran cuántas sinergias hay activas en la combinación (`context.synergy_count`):
## Afinidad suma puntos, Alquimista suma mult y Reacción en cadena multiplica con tres o más.
static func synergy_points(equipped: Array, context: Dictionary) -> Array:
	var count := int(context.get("synergy_count", 0))
	var result: Array = []
	for item in _each(equipped, ["synergy_points"]):
		if count > 0: result.append({"source": "coin:" + item.id, "amount": float(item.effect.amount) * count})
	return result

static func synergy_mult(equipped: Array, context: Dictionary) -> Array:
	var count := int(context.get("synergy_count", 0))
	var result: Array = []
	for item in _each(equipped, ["synergy_mult"]):
		if count > 0: result.append({"source": "coin:" + item.id, "amount": float(item.effect.amount) * count})
	return result

static func synergy_factors(equipped: Array, context: Dictionary) -> Array:
	var count := int(context.get("synergy_count", 0))
	var result: Array = []
	for item in _each(equipped, ["synergy_factor"]):
		if count >= int(item.effect.minimum): result.append({"source": "coin:" + item.id, "amount": float(item.effect.factor)})
	return result

## Efectos de la segunda tanda que miran toda la combinación. `live` son los dados del grupo ya marcados con lo que el jefe
## suspende; `context` es el mismo de la previsión y la anotación.
static func combo_mult(equipped: Array, category: String, live: Array, context: Dictionary) -> Array:
	var result: Array = []
	for item in _each(equipped, ["electric_link", "variety_mult", "debut_mult", "modifier_mult"]):
		var effect: Dictionary = item.effect
		var amount := 0.0
		match effect.kind:
			"electric_link":
				var charged_dice := live.filter(func(die): return die.get("element", "") == "electricity" and not die.get("off_element", false))
				var charged := charged_dice.size()
				# Cada dado cargado suma por los otros; con una sinergia de electricidad, ese dado suma el doble (7.15).
				for die in charged_dice:
					amount += float(maxi(charged - 1, 0)) * float(effect.amount) * (2.0 if "electricity" in die.get("syn_tags", []) else 1.0)
			"variety_mult": amount = float(variety_count(live)) * float(effect.amount)
			"debut_mult":
				if category not in context.get("run_categories", []): amount = float(effect.amount)
			"modifier_mult": amount = float(modifier_count(live)) * float(effect.amount)
		if amount > 0: result.append({"source": "coin:" + item.id, "amount": amount})
	return result

## Gemas, materiales y elementos que aportan en los dados de la combinación (Tango, 01/12/2026): cada dado puede sumar
## hasta tres. No cuentan una gema rota ni lo que el jefe suspende.
static func modifier_count(live: Array) -> int:
	var count := 0
	for die in live:
		if die.get("shell", "") != "" and not die.get("shell_broken", false) and not die.get("off_shell", false): count += 1
		if die.get("material", "basic") != "basic" and not die.get("off_material", false): count += 1
		if die.get("element", "") != "" and not die.get("off_element", false): count += 1
	return count

## Elementos y materiales distintos que aportan en la combinación (Mate).
static func variety_count(live: Array) -> int:
	var kinds: Dictionary = {}
	for die in live:
		if die.get("element", "") != "" and not die.get("off_element", false): kinds["e:" + die.element] = true
		if die.get("material", "basic") != "basic" and not die.get("off_material", false): kinds["m:" + die.material] = true
	return kinds.size()

## Factores ×mult de la combinación (01/12/2026): Mate (+1× por elemento o material distinto) y la parte × de Tango
## (+0,5× por gema, material o elemento). Cada medalla da un solo factor, 1 + lo que junta; sin nada, no aparece.
static func combo_factors(equipped: Array, live: Array) -> Array:
	var result: Array = []
	for item in _each(equipped, ["variety_factor", "modifier_mult"]):
		var count := variety_count(live) if item.effect.kind == "variety_factor" else modifier_count(live)
		var amount := 1.0 + float(count) * float(item.effect.factor)
		if count > 0: result.append({"source": "coin:" + item.id, "amount": amount})
	return result

## Cuántas veces cuenta el efecto de los elementos o los materiales (Asado y Copa del mundo: tres veces).
static func component_factor(equipped: Array, target: String) -> float:
	var factor := 1.0
	for item in _each(equipped, ["component_factor"]):
		if item.effect.target == target: factor *= float(item.effect.factor)
	return factor

## Obelisco: el mult de la combinación se eleva al cuadrado.
static func squares_mult(equipped: Array) -> Array:
	return _each(equipped, ["mult_square"]).map(func(item): return "coin:" + item.id)

## Puntos de grupo por nivel del sticker de la categoría (Cebada larga).
static func sticker_points(equipped: Array, sticker_level: int) -> Array:
	var result: Array = []
	if sticker_level <= 0: return result
	for item in _each(equipped, ["sticker_points"]):
		result.append({"source": "coin:" + item.id, "amount": float(item.effect.amount) * sticker_level})
	return result

## Factores que multiplican la mano entera (cada fila de dados): La casa y Todo o nada. `combo` es la categoría anotada
## ("Sin combinación" si no hay grupo).
static func hand_factors(equipped: Array, combo: String) -> Array:
	var result: Array = []
	for item in _each(equipped, ["hand_factor", "gamble"]):
		var effect: Dictionary = item.effect
		var amount: float = float(effect.amount) if effect.kind == "hand_factor" else (float(effect.win) if combo in effect.categories else float(effect.lose))
		if amount != 1.0: result.append({"source": "coin:" + item.id, "amount": amount})
	return result

## Factor de multiplicador de una categoría (Ojo que todo lo ve: la generala ×2).
static func category_factors(equipped: Array, category: String) -> Array:
	var result: Array = []
	for item in _each(equipped, ["category_factor"]):
		if category in item.effect.categories: result.append({"source": "coin:" + item.id, "amount": float(item.effect.amount)})
	return result

## Plata al ganar el encuentro por dado que cumple el filtro (Fiebre del oro). Un dado marcado con `syn_tags` (sinergia
## activa en la mano ganadora) cobra el doble (7.15).
static func cash_per_die(equipped: Array, dice: Array) -> int:
	var total := 0
	for item in _each(equipped, ["encounter_cash_per_die"]):
		for die in dice:
			if matches(item.effect.filter, die, int(die.get("value", 0))): total += int(item.effect.amount) * int(synergy_boost(item.effect.filter, die))
	return total

static func categories_for(category: String, rules: Dictionary) -> Array:
	return [category, "Doble par"] if category == "Par" and rules.get("pair_double", false) else [category]

static func group_points(equipped: Array, category: String, rules: Dictionary) -> Array:
	var result: Array = []
	var names := categories_for(category, rules)
	for item in _each(equipped, ["category_points"]):
		for name in names:
			if name in item.effect.categories:
				result.append({"source": "coin:" + item.id, "amount": float(item.effect.amount)})
				break
	return result

static func scale(per: String, context: Dictionary) -> float:
	match per:
		"sticker_levels": return float(context.get("sticker_total", 0))
		"equipped": return float(context.get("equipped_count", 0))
		"campaign_level": return float(context.get("level", 1))
		"run_categories": return float(context.get("run_categories", []).size())
	return 0.0

static func group_mult(equipped: Array, category: String, rules: Dictionary, context: Dictionary) -> Array:
	var result: Array = []
	var names := categories_for(category, rules)
	for item in _each(equipped, ["category_mult", "flat_group_mult", "cond_mult", "scaled_mult", "state_mult"]):
		var effect: Dictionary = item.effect
		var amount := 0.0
		match effect.kind:
			"category_mult":
				for name in names:
					if name in effect.categories:
						amount = float(effect.amount)
						break
			"flat_group_mult": amount = float(effect.amount)
			"cond_mult":
				var active: bool = (effect.when == "first_roll" and context.get("rolls_made", 0) == 1) or (effect.when == "second_hand" and context.get("hand", 1) == 2) or (effect.when == "boss" and context.get("boss", false))
				if active: amount = float(effect.amount)
			"scaled_mult": amount = scale(effect.per, context) * float(effect.amount)
			"state_mult": amount = float(context.get("states", {}).get(item.id, {}).get(effect.key, 0)) * float(effect.amount)
		if amount > 0: result.append({"source": "coin:" + item.id, "amount": amount})
	return result

static func hand_rows(equipped: Array, context: Dictionary) -> Array:
	# Flat hand points: one row each, outside any multiplier.
	var result: Array = []
	for item in _each(equipped, ["hand_points"]):
		var effect: Dictionary = item.effect
		var points := 0.0
		match effect.per:
			"unused_rolls": points = float(context.get("rolls_left", 0)) * effect.amount
			"last_roll": points = float(effect.amount) if context.get("rolls_left", 1) == 0 and context.get("rolls_made", 0) > 0 else 0.0
			"leftover_dice": points = float(context.get("leftover_dice", 0)) * effect.amount
			"cash_fifth": points = float(int(maxi(context.get("cash", 0), 0) / 5)) * effect.amount
			"state": points = float(context.get("states", {}).get(item.id, {}).get(effect.key, 0)) * effect.amount
		if points > 0: result.append({"source": "coin:" + item.id, "points": points})
	return result

static func rules(equipped: Array) -> Dictionary:
	var result: Dictionary = {}
	for item in _each(equipped, ["rule"]): result[item.effect.rule] = true
	return result

static func sum_of(equipped: Array, kind: String, key := "amount") -> float:
	var total := 0.0
	for item in _each(equipped, [kind]): total += float(item.effect.get(key, 0))
	return total

static func gem_rule(equipped: Array, rule: String) -> bool:
	for item in _each(equipped, ["gem"]):
		if item.effect.rule == rule: return true
	return false

## `visit_rate` (U16) se multiplica con el Descuento (C45) y se redondea una sola vez: precio × 0,8 × 0,5.
## `single_coin` marca el precio de una moneda suelta: ahí, después de los porcentajes, cada copia de «El regalo del vendedor»
## resta $1 y el precio nunca baja de $1. Los paquetes, las renovaciones y las demás ofertas no lo usan.
static func discounted(price: int, equipped: Array, visit_rate := 0.0, single_coin := false) -> int:
	var rate := minf(sum_of(equipped, "discount"), 0.9)
	var factor := (1.0 - rate) * (1.0 - clampf(visit_rate, 0.0, 0.9))
	# Ñapa (C76): las sueltas cuestan la mitad; se multiplica con los otros descuentos.
	if single_coin: factor *= 1.0 - clampf(sum_of(equipped, "coin_discount_rate"), 0.0, 0.9)
	var result: int = price if factor >= 1.0 else int(floor(price * factor + 0.5))
	var flat := int(sum_of(equipped, "coin_discount_flat")) if single_coin else 0
	if flat > 0 and price > 0: result = maxi(result - flat, 1)
	return result
