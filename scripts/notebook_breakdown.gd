extends RefCounted
## Explica una puntuación ya calculada (Rules.score) como los términos que muestra la libreta, cada uno con su origen y
## su cuenta. No calcula puntos: los términos de puntos suman el subtotal de la fila y los de multiplicador dan su mult.
## `context`: {"names": Callable(origen) -> String, "boss_rule", "boss_state", "hand"}.

const Coins = preload("res://scripts/coins.gd")
const Elements = preload("res://scripts/elements.gd")
const Gems = preload("res://scripts/gems.gd")
const DieCard = preload("res://scripts/die_card.gd")
const BossRules = preload("res://scripts/boss_rules.gd")
const Stickers = preload("res://scripts/stickers.gd")
const Synergies = preload("res://scripts/synergies.gd")

## Orden de los iconos en libreta-iconos-v4.png (tools/art/make_libreta_v4.py); -1 = sin icono.
const ICON_GEM := 0
const ICON_ELEMENT := 1
const ICON_MATERIAL := 2
const ICON_COIN := 3
const ICON_STICKER := 4
const ICON_NUMBER := 5
const ICON_BOSS := 6
const LOOSE := "Sin combinación"

static func number(value: float) -> String:
	var text := "%.4f" % value
	text = text.rstrip("0").rstrip(".")
	return "0" if text == "-0" else text

## Texto de la ficha: «15», «+5», «×1.5» o «-6».
static func text(term: Dictionary) -> String:
	if term.op == "": return number(term.value)
	return ("-" if term.value < 0 else term.op) + number(absf(term.value))

static func info(title: String, color: String, body: Array, calc: Array) -> Dictionary:
	return {"title": title, "color": color, "body": body.filter(func(line): return line != ""), "calc": calc}

## [clave de color, icono] del origen de un aporte.
static func family(source: String) -> Array:
	var parts := source.split(":")
	match parts[0]:
		"shell": return [parts[1], ICON_GEM]
		"element": return [parts[1], ICON_ELEMENT]
		"material": return [parts[1], ICON_MATERIAL]
		"number": return ["numero", ICON_NUMBER]
		"coin", "consumable": return ["coin", ICON_COIN]
		"sticker": return ["sticker", ICON_STICKER]
		# Sinergia (tema 7): con el color de su elemento y el icono de elemento.
		"synergy": return [Synergies.element_of(parts[1]), ICON_ELEMENT]
	return ["boss", ICON_BOSS]

static func rule_text(source: String, context: Dictionary) -> String:
	var parts := source.split(":")
	match parts[0]:
		"shell": return Gems.definition(parts[1]).get("description", "")
		"element": return Elements.definition(parts[1]).get("condition", "")
		"material": return DieCard.HINTS.get(parts[1], "")
		"number": return "Mejora global: los dados que muestran %s valen puntos extra." % parts[2]
		"coin", "consumable": return Coins.definition(parts[1]).get("description", "")
		"boss": return BossRules.description(context.get("boss_rule", {}), context.get("boss_state", {}), context.get("hand", 1))
		"synergy": return Synergies.text_of(parts[1])
	return ""

static func title_of(source: String, context: Dictionary) -> String:
	var names: Callable = context.get("names", Callable())
	var name: String = names.call(source) if names.is_valid() else source
	if source.begins_with("coin:"): return "Medalla · " + name
	if source.begins_with("consumable:"): return "Moneda · " + name
	if source.begins_with("synergy:"): return "Sinergia · " + name
	return name

static func term(op: String, value: float, color: String, icon: int, data: Dictionary) -> Dictionary:
	return {"op": op, "value": value, "color": color, "icon": icon, "info": data}

## Junta por origen conservando el orden de aparición: una moneda que toca tres dados es una sola ficha.
static func _merge(entries: Array) -> Array:
	var order: Array = []
	var found: Dictionary = {}
	for entry in entries:
		if not found.has(entry.source):
			found[entry.source] = {"source": entry.source, "uses": []}
			order.append(found[entry.source])
		found[entry.source].uses.append(entry)
	return order

static func _sum_text(values: Array) -> String:
	var result := ""
	for i in range(values.size()):
		var value: float = values[i]
		if i == 0: result = number(value)
		else: result += (" - " if value < 0 else " + ") + number(absf(value))
	return result

static func _signed(value: float) -> String:
	return ("-" if value < 0 else "+") + number(absf(value))

static func _uses_text(uses: Array, unit: String) -> String:
	var amounts: Array = uses.map(func(use): return float(use.amount))
	var total := 0.0
	for amount in amounts: total += amount
	if amounts.size() == 1: return "%s %s" % [_signed(total), unit]
	if amounts.all(func(amount): return amount == amounts[0]):
		return "%d dados × %s = %s %s" % [amounts.size(), number(amounts[0]), _signed(total), unit]
	return "%s = %s %s" % [_sum_text(amounts), _signed(total), unit]

static func is_flat(row: Dictionary) -> bool:
	return row.get("ids", []).is_empty() and row.get("die_rows", []).is_empty()

static func title(row: Dictionary) -> String:
	var category: String = row.get("category", "")
	if category == LOOSE: return "SUELTOS"
	return category.trim_prefix("Medalla · ").trim_prefix("Moneda · ").to_upper()

static func _die_terms(row: Dictionary, context: Dictionary) -> Array:
	var additions: Array = []
	for die in row.get("die_rows", []):
		for entry in die.get("point_additions", []):
			additions.append({"source": entry.source, "amount": entry.amount, "die": die, "factor": false})
		# Un factor (esmeralda) se muestra como los puntos que agrega.
		var running: float = die.get("before_factors", die.get("points", 0.0))
		for entry in die.get("point_factors", []):
			var next: float = running * entry.amount
			additions.append({"source": entry.source, "amount": next - running, "die": die, "factor": true, "before": running, "by": entry.amount})
			running = next
	var result: Array = []
	for group in _merge(additions):
		var source: String = group.source
		var look := family(source)
		var total := 0.0
		for use in group.uses: total += use.amount
		var first: Dictionary = group.uses[0]
		var calc: Array = []
		if first.factor:
			var parts: Array = [first.die.get("base_points", first.die.get("number", 0))]
			for entry in first.die.get("point_additions", []): parts.append(entry.amount)
			var before: String = "(%s)" % _sum_text(parts) if parts.size() > 1 else number(first.before)
			calc = ["%s × %s = %s" % [before, number(first.by), number(first.before * first.by)], "Agrega %s a los puntos." % _signed(total)]
		elif source.begins_with("element:") or source.begins_with("material:"):
			calc = ["El dado muestra %s: %s puntos" % [number(first.die.get("number", 0)), _signed(total)]]
		else:
			calc = [_uses_text(group.uses, "puntos")]
		result.append(term("+", total, look[0], look[1], info(title_of(source, context), look[0], [rule_text(source, context)], calc)))
	return result

static func _point_terms(row: Dictionary, context: Dictionary) -> Array:
	var result: Array = []
	var category: String = row.get("category", "")
	var served: float = row.get("served_bonus", 0)
	var base: float = row.get("base", 0)
	var base_calc := ["%s: %s" % [category, number(base)]]
	var base_body := ["Todo grupo suma el valor fijo de su categoría."]
	if served != 0:
		base_body.append("Salió en la primera tirada (servida).")
		base_calc = ["%s %s + servida %s = %s" % [category, number(row.get("category_base", base - served)), number(served), number(base)]]
	result.append(term("", base, "tinta", -1, info("Base · " + category, "tinta", base_body, base_calc)))
	var dice: Array = row.get("die_rows", [])
	var face_total: float = row.get("dice", 0)
	if not dice.is_empty() or face_total != 0:
		var faces: Array = dice.map(func(die): return float(die.number))
		var body := ["Cada dado suma el número que muestra."]
		for die in dice:
			if die.get("wildcard", false): body.append("El comodín (dado %d) cuenta como %s." % [die.id + 1, number(die.number)])
		var calc := "%s = %s" % [_sum_text(faces), number(face_total)] if faces.size() > 1 else number(face_total)
		result.append(term("+", face_total, "tinta", -1, info("Caras de los dados", "tinta", body, [calc])))
	result.append_array(_die_terms(row, context))
	var sticker: Dictionary = row.get("sticker_effect", {})
	if sticker.get("points", 0) != 0:
		result.append(term("+", sticker.points, "sticker", ICON_STICKER, info("Sticker · " + sticker.name, "sticker", ["Nivel %d en el termo." % sticker.level],
			["%s por nivel × %d = %s puntos" % [number(float(sticker.points) / sticker.level), sticker.level, _signed(sticker.points)]])))
	for entry in row.get("coin_points", []):
		result.append(term("+", entry.amount, "coin", ICON_COIN, info(title_of(entry.source, context), "coin", [rule_text(entry.source, context)],
			["%s puntos al grupo" % _signed(entry.amount)])))
	# Red de seguridad: la cuenta de la libreta siempre da el subtotal de la fila.
	var shown := 0.0
	for item in result: shown += item.value
	var rest: float = row.get("subtotal", shown) - shown
	if absf(rest) > 0.00001:
		result.append(term("+", rest, "tinta", -1, info("Otros puntos", "tinta", [], ["%s puntos" % _signed(rest)])))
	return result

static func _mult_terms(row: Dictionary, context: Dictionary) -> Array:
	var start: float = row.get("multiplier_base", 1.0)
	var result: Array = [term("", start, "tinta", -1, info("Multiplicador inicial", "tinta", ["Todo grupo arranca en ×1."], ["×" + number(start)]))]
	var sums: Array = [start]
	for group in _merge(row.get("multiplier_additions", [])):
		var source: String = group.source
		var look := family(source)
		var total := 0.0
		for use in group.uses:
			total += use.amount
		sums.append(total)
		var data: Dictionary
		var sticker: Dictionary = row.get("sticker_effect", {})
		if source.begins_with("sticker:") and not sticker.is_empty():
			data = info("Sticker · " + sticker.name, "sticker", ["Nivel %d en el termo." % sticker.level],
				["%s por nivel × %d = %s mult" % [number(total / sticker.level), sticker.level, _signed(total)]])
		else:
			data = info(title_of(source, context), look[0], [rule_text(source, context)], [_uses_text(group.uses, "al multiplicador")])
		result.append(term("+", total, look[0], look[1], data))
	var chain := _sum_text(sums)
	var running := 0.0
	for value in sums: running += value
	for entry in row.get("multiplier_factors", []):
		var look := family(entry.source)
		chain = "(%s) × %s" % [chain, number(entry.amount)] if sums.size() > 1 or "×" in chain else "%s × %s" % [chain, number(entry.amount)]
		running *= entry.amount
		result.append(term("×", entry.amount, look[0], look[1], info(title_of(entry.source, context), look[0], [rule_text(entry.source, context)],
			["%s = %s" % [chain, number(running)]])))
	return result

static func _copy_terms(row: Dictionary, context: Dictionary) -> Array:
	var copies: Array = row.get("copies", [])
	var result: Array = []
	var original: float = row.get("original_total", 0.0)
	for entry in copies:
		var look := family(entry.source)
		# Con un solo diamante la ficha dice ×2; con varios, cada uno suma una copia (no se multiplican entre sí).
		var single := copies.size() == 1
		var value: float = 1.0 + entry.amount if single else entry.amount
		var calc := ["Resultado %s + %s copia" % [number(original), number(entry.amount)]]
		if single: calc.append("%s × %s = %s" % [number(original), number(value), number(row.total)])
		else: calc.append("%s × %s = %s" % [number(original), number(1.0 + row.copy_count), number(row.total)])
		result.append(term("×" if single else "+", value, look[0], look[1], info(title_of(entry.source, context), look[0], [rule_text(entry.source, context)], calc)))
	return result

## Todo lo que la libreta muestra de una fila.
static func group(row: Dictionary, context: Dictionary) -> Dictionary:
	var total: float = row.get("total", 0.0)
	var category: String = row.get("category", "")
	if is_flat(row):
		var source: String = row.get("source", "")
		var look := family(source) if source != "" else ["tinta", -1]
		var body := [rule_text(source, context) if source != "" else "", "Puntos planos: se suman a la mano, fuera de todo multiplicador."]
		var flat_info := info(category, look[0], body, ["%s puntos" % _signed(total)])
		return {"flat": true, "title": title(row), "color": look[0], "icon": look[1], "total": total, "total_info": flat_info}
	var points := _point_terms(row, context)
	var mult := _mult_terms(row, context)
	var copies := _copy_terms(row, context)
	var subtotal: float = row.get("subtotal", row.get("base", 0) + row.get("dice", 0) + row.get("added", 0))
	var multiplier: float = row.get("multiplier", 1.0)
	var points_info := info("Puntos del grupo", "tinta", ["La suma de todo lo que aporta puntos."],
		["%s = %s" % [_sum_text(points.map(func(item): return float(item.value))), number(subtotal)]])
	var mult_calc: String = mult.back().info.calc.back() if not row.get("multiplier_factors", []).is_empty() else \
		"%s = %s" % [_sum_text(mult.map(func(item): return float(item.value))), number(multiplier)]
	var mult_info := info("Multiplicador del grupo", "tinta", ["Primero las sumas, después los ×."], [mult_calc])
	var final := ["%s puntos × %s mult = %s" % [number(subtotal), number(multiplier), number(row.get("original_total", subtotal * multiplier))]]
	var copy_count: float = row.get("copy_count", 0)
	if copy_count > 0:
		final.append("%s × %s (copias) = %s" % [number(row.get("original_total", 0.0)), number(1.0 + copy_count), number(total)])
	var total_info := info("Total · " + category, "total", ["Puntos × multiplicador.", "Clic: todo el detalle, también lo que no se activó."], final)
	return {"flat": false, "title": title(row), "total": total, "subtotal": subtotal, "multiplier": multiplier,
		"points": points, "mult": mult, "copies": copies, "copy_count": copy_count,
		"points_info": points_info, "mult_info": mult_info, "total_info": total_info}

static func hand_total(score: Dictionary) -> Dictionary:
	var rows: Array = score.get("rows", [])
	var calc: Array = []
	var raw: float = score.get("raw_total", score.get("total", 0))
	if rows.size() > 1:
		calc.append("%s = %s" % [_sum_text(rows.map(func(row): return float(row.total))), number(raw)])
	else:
		calc.append(number(raw))
	if raw != float(score.get("total", 0)): calc.append("Redondeado: " + number(score.total))
	return info("Total de mano", "total", ["Suma de los grupos. Se redondea una sola vez (0.5 hacia arriba)."], calc)
