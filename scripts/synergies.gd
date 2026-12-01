extends RefCounted
## Sinergias material × elemento (tema 7, 01/12/2026; contrato en docs/SINERGIAS.md). Datos y evaluación puros: nada
## de azar ni de estado. rules.gd las suma al cálculo (la previsión sigue siendo igual a la anotación) y game.gd aplica
## las partes de tirada (Veleta, Turbina, Raíz, Temple, Polvo de oro) y la plata del oro.
##
## - «same» (mismo dado): un dado con ese material y ese elemento. Está siempre lista; su efecto vale cuando el dado
##   está en la combinación anotada (o, si es de tirada, cuando se tira).
## - «pair» (entre dados, 01/12): dos o más dados de la combinación con el MISMO material y el MISMO elemento. Un solo
##   dado no alcanza, salvo con la medalla del material (Fragua, Cable pelado, Orfebre, Carpintero). El efecto lo
##   recibe cada dado de la pareja. Son más potentes porque cuestan más.
## Un jefe que suspende el material o el elemento del dado apaga sus sinergias (el dado llega marcado con
## `off_material` / `off_element`, ver Rules.live_die).

const MATERIALS := ["steel", "copper", "gold", "wood"]
const ELEMENTS := ["fire", "water", "electricity", "earth", "wind"]
const MATERIAL_NAMES := {"steel": "Hierro", "copper": "Cobre", "gold": "Oro", "wood": "Madera"}
const ELEMENT_NAMES := {"fire": "Fuego", "water": "Agua", "electricity": "Electricidad", "earth": "Tierra", "wind": "Viento"}

## Orden del catálogo: por material y, dentro, por elemento (es el orden de la tabla 4 × 5 de Colecciones).
const DATA := {
	"forge": {"name": "Forja", "material": "steel", "element": "fire", "kind": "same",
		"text": "Si el fuego se activa, los puntos acumulados del hierro cuentan el doble."},
	"temper": {"name": "Temple", "material": "steel", "element": "water", "kind": "pair",
		"text": "El hierro de estos dados cuenta el doble (+6 por conservación) y relanzarlos ya no lo borra."},
	"electromagnet": {"name": "Electroimán", "material": "steel", "element": "electricity", "kind": "same",
		"text": "La electricidad cuenta como coincidencia a cada otro dado de metal de la combinación, aunque tenga otro número."},
	"vein": {"name": "Veta", "material": "steel", "element": "earth", "kind": "pair",
		"text": "El hierro y la tierra de estos dados cuentan el doble."},
	"weathervane": {"name": "Veleta", "material": "steel", "element": "wind", "kind": "same",
		"text": "Relanzar el dado ya no borra su hierro; el viento sigue sumando como siempre."},
	"solder": {"name": "Soldadura", "material": "copper", "element": "fire", "kind": "pair",
		"text": "El fuego de estos dados se activa con cualquier número y cada uno suma +1 mult."},
	"patina": {"name": "Pátina", "material": "copper", "element": "water", "kind": "same",
		"text": "Si el agua se activa, suma además +0,5 mult."},
	"conductor": {"name": "Conductor", "material": "copper", "element": "electricity", "kind": "same",
		"text": "Cada coincidencia de la electricidad suma además +0,5 mult."},
	"grounding": {"name": "Descarga a tierra", "material": "copper", "element": "earth", "kind": "pair",
		"text": "El mult acumulado por el cobre de estos dados también suma puntos: +10 por cada +1 mult."},
	"turbine": {"name": "Turbina", "material": "copper", "element": "wind", "kind": "same",
		"text": "Lo que acumula el viento no se borra al terminar la mano: dura todo el encuentro."},
	"crucible": {"name": "Crisol", "material": "gold", "element": "fire", "kind": "same",
		"text": "Si el fuego se activa en la mano ganadora, el oro paga el doble (+$6)."},
	"panning": {"name": "Batea", "material": "gold", "element": "water", "kind": "pair",
		"text": "En la mano ganadora, cada oro de estos dados paga +$6, y el agua se activa con cualquier número."},
	"contact": {"name": "Contacto", "material": "gold", "element": "electricity", "kind": "same",
		"text": "La electricidad suma +5 por coincidencia en vez de +3."},
	"deposit": {"name": "Yacimiento", "material": "gold", "element": "earth", "kind": "pair",
		"text": "El oro de estos dados paga sus +$3 en cada mano anotada, no solo en la ganadora."},
	"gold_dust": {"name": "Polvo de oro", "material": "gold", "element": "wind", "kind": "same",
		"text": "Cada relanzamiento propio da +$1 (como mucho $3 por encuentro)."},
	"firewood": {"name": "Leña", "material": "wood", "element": "fire", "kind": "same",
		"text": "Si el fuego se activa, la madera suma el doble de lo que recuerda."},
	"irrigation": {"name": "Riego", "material": "wood", "element": "water", "kind": "pair",
		"text": "Las maderas de estos dados comparten memoria: cada una suma también lo que recuerdan las otras."},
	"lightning": {"name": "Rayo", "material": "wood", "element": "electricity", "kind": "pair",
		"text": "La electricidad cuenta como coincidencia cada número que recuerdan estas maderas igual al suyo, y sus puntos cuentan el doble."},
	"root": {"name": "Raíz", "material": "wood", "element": "earth", "kind": "same",
		"text": "La madera recuerda su número también cuando se conserva al relanzar otros dados."},
	"kite": {"name": "Barrilete", "material": "wood", "element": "wind", "kind": "same",
		"text": "+0,25 mult por cada número que recuerda la madera."}}

## Números de balance (provisionales hasta el tema 6). Nada de números sueltos en el código.
const NUMBERS := {
	"forge_factor": 2.0, "firewood_factor": 2.0, "temper_factor": 2.0, "vein_factor": 2.0,
	"solder_mult": 1.0, "patina_mult": 0.5, "conductor_mult": 0.5, "kite_mult": 0.25, "grounding_points": 10.0,
	"contact_gain": 5.0, "lightning_factor": 2.0,
	"gold_cash": 3, "crucible_factor": 2, "panning_cash": 6, "gold_dust_cash": 1, "gold_dust_cap": 3}

## Medallas de sinergia (C88–C99): reglas que lee este módulo. Ver coins.gd.
const SOLO_RULE := {"steel": "solo_steel", "copper": "solo_copper", "gold": "solo_gold", "wood": "solo_wood"}

static func ids() -> Array:
	return DATA.keys()

static func defined(id: String) -> bool:
	return DATA.has(id)

static func name_of(id: String) -> String:
	return DATA.get(id, {}).get("name", id)

static func text_of(id: String) -> String:
	return DATA.get(id, {}).get("text", "")

static func kind_of(id: String) -> String:
	return DATA.get(id, {}).get("kind", "")

static func material_of(id: String) -> String:
	return DATA.get(id, {}).get("material", "")

static func element_of(id: String) -> String:
	return DATA.get(id, {}).get("element", "")

static func number(key: String) -> float:
	return float(NUMBERS[key])

## La sinergia de un par material × elemento ("" si no hay).
static func id_for(material: String, element: String) -> String:
	for id in DATA:
		if DATA[id].material == material and DATA[id].element == element: return id
	return ""

static func of_material(material: String) -> Array:
	return DATA.keys().filter(func(id): return DATA[id].material == material)

static func of_element(element: String) -> Array:
	return DATA.keys().filter(func(id): return DATA[id].element == element)

## Sinergia del par que lleva un dado ("" si no tiene material y elemento, o si el jefe apaga alguno).
static func pair_of(die: Dictionary) -> String:
	if die.get("off_material", false) or die.get("off_element", false): return ""
	return id_for(str(die.get("material", "")), str(die.get("element", "")))

## Sinergia de mismo dado del dado ("" si no tiene).
static func same_of(die: Dictionary) -> String:
	var id := pair_of(die)
	return id if kind_of(id) == "same" else ""

## Dados (ids) que arman una sinergia «pair» entre `pool` (ids de dados). Devuelve {id: [ids]} solo de las activas.
## `rules`: reglas de medallas (solo_<material> deja activarla con un dado).
static func pairs_in(dice: Array, pool: Array, rules: Dictionary = {}) -> Dictionary:
	var found: Dictionary = {}
	for index in pool:
		var id := pair_of(dice[index])
		if id == "" or kind_of(id) != "pair": continue
		if not found.has(id): found[id] = []
		found[id].append(index)
	var result: Dictionary = {}
	for id in found:
		var needed := 1 if rules.get(SOLO_RULE[material_of(id)], false) else 2
		if found[id].size() >= needed: result[id] = found[id]
	return result

## Sinergias activas en la combinación anotada. `dice`: dados ya marcados por el jefe (live); `group_ids`: la
## combinación; `leftover_ids`: los sobrantes (solo cuentan para completar una pareja de tierra con Surco).
## Devuelve {"list": [{"id", "dice"}], "by_die": {id_dado: [ids de sinergia]}}, en el orden del catálogo.
static func active(dice: Array, group_ids: Array, leftover_ids: Array = [], rules: Dictionary = {}) -> Dictionary:
	var list: Array = []
	var by_die: Dictionary = {}
	var pairs := pairs_in(dice, group_ids, rules)
	if rules.get("earth_leftover_syn", false):
		var wide := pairs_in(dice, group_ids + leftover_ids, rules)
		for id in wide:
			if element_of(id) == "earth": pairs[id] = wide[id]
	for id in DATA:
		var members: Array = []
		if DATA[id].kind == "same":
			members = group_ids.filter(func(index): return same_of(dice[index]) == id)
			for index in members: list.append({"id": id, "dice": [index]})
		elif pairs.has(id):
			# Los efectos se aplican a los dados de la pareja que están en la combinación.
			members = pairs[id].filter(func(index): return index in group_ids)
			list.append({"id": id, "dice": pairs[id].duplicate()})
		for index in members:
			if not by_die.has(index): by_die[index] = []
			by_die[index].append(id)
	return {"list": list, "by_die": by_die}

## Sinergias que un dado tiene «en la mesa», sin mirar la combinación (para la ficha, las animaciones y las partes de
## tirada): la de mismo dado si la tiene y las «pair» que arma con los demás dados de la mano.
static func on_table(dice: Array, index: int, rules: Dictionary = {}) -> Array:
	var result: Array = []
	var same := same_of(dice[index])
	if same != "": result.append(same)
	var pairs := pairs_in(dice, range(dice.size()), rules)
	for id in pairs:
		if index in pairs[id]: result.append(id)
	return result

## Plata del oro de una mano anotada (7.9, 7.17): +$3 por cada dado de oro de la combinación; Crisol lo duplica si
## el fuego se activó, Batea lo lleva a +$6 y Yacimiento lo paga en cada mano. `die_rows` y `synergies` salen de la
## fila de la combinación (Rules.score). Devuelve {"now": int (Yacimiento), "on_win": int}.
static func gold_cash(dice: Array, row: Dictionary) -> Dictionary:
	var result := {"now": 0, "on_win": 0}
	if row.get("category", "Sin combinación") == "Sin combinación": return result
	for detail in row.get("die_rows", []):
		var die: Dictionary = dice[detail.id]
		if str(die.get("material", "")) != "gold" or detail.get("off_material", false): continue
		var own: Array = detail.get("synergies", [])
		var amount := int(NUMBERS.gold_cash)
		if "panning" in own: amount = int(NUMBERS.panning_cash)
		var fire_on: bool = detail.get("element_effect", {}).get("id", "") == "fire" and detail.get("element_effect", {}).get("active", false)
		if "crucible" in own and fire_on: amount *= int(NUMBERS.crucible_factor)
		if "deposit" in own: result.now += amount
		else: result.on_win += amount
	return result
