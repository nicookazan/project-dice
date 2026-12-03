extends RefCounted
## Provisional D07 data for a technical 21-encounter campaign, not final content/balance.
const Boss = preload("res://scripts/boss_rules.gd")
const Catalog = preload("res://scripts/boss_catalog.gd")
const ID := "hasta-dios-jefes-v1"
const NORMAL_REWARD := 6
## La Semilla (docs/LA-SEMILLA.md): encuentro 22, después del guardián del último nivel. Datos provisionales (D07/D11).
const SEED_ID := "la_semilla"
const SEED_NAME := "La Semilla"
## Objetivo = objetivo del guardián × 1,5, redondeado una sola vez (0,5 hacia arriba).
const SEED_TARGET_MULTIPLIER := 1.5
## La mano con el maletín (tienda antes del derrumbe): un ítem por sección gratis; cada tanda nueva cuesta esto, siempre igual.
const SEED_SHOP_RESTOCK_PRICE := 5

static func prototype() -> Array:
	# Curva del 03/12/2026 (docs/BALANCE-SIMULACION.md): los objetivos siguen al poder del jugador. Antes: [[40, 70], [70, 110], [110, 160],
	# [160, 230], [230, 320], [320, 440], [440, 600]]; con esos valores el nivel 1 mataba al 36% y de ahí en más casi no se perdía.
	var targets := [[30, 50], [85, 130], [230, 335], [400, 575], [715, 990], [1185, 1630], [1320, 1800]]
	var environments := ["dia", "tarde", "noche", "cierre", "espacio", "agujero_negro", "cielo"]
	var levels: Array = []
	for level in range(7):
		var candidates: Array = Catalog.of_level(level + 1).map(func(row): return Catalog.candidate_of(row))
		levels.append({"id": "nivel_" + str(level + 1), "name": "Dios" if level == 6 else "Nivel " + str(level + 1), "environment": environments[level], "targets": targets[level], "candidates": candidates})
	return levels

static func valid(levels: Variant) -> bool:
	if not levels is Array or levels.size() != 7: return false
	var ids: Array = []
	for level in levels:
		if not level is Dictionary or level.size() != 5 or not level.get("id") is String or level.id in ids or not level.get("name") is String or level.get("environment") not in ["dia", "tarde", "noche", "cierre", "espacio", "agujero_negro", "cielo"] or not level.get("targets") is Array or level.targets.size() != 2 or not level.get("candidates") is Array or level.candidates.size() != 3: return false
		ids.append(level.id)
		for target in level.targets:
			if not target is int or target < 1: return false
		for candidate in level.candidates:
			if not candidate is Dictionary or candidate.size() != 5 or not candidate.get("id") is String or candidate.id in ids or not candidate.get("name") is String or not candidate.get("target") is int or candidate.target < 1 or not candidate.get("base_reward") is int or candidate.base_reward < 1 or not Boss.valid_rule(candidate.get("rule")) or candidate.rule.id != candidate.id: return false
			ids.append(candidate.id)
	return true

static func candidate(level: Dictionary, id: String) -> Dictionary:
	for entry in level.candidates:
		if entry.id == id: return entry.duplicate(true)
	return {}

## `last`: el último nivel suma a La Semilla después de su jefe (el guardián).
static func encounters(level: Dictionary, chosen: Dictionary, last := false) -> Array:
	var plan := [{"id": level.id + "_r1", "kind": "normal", "target": level.targets[0]}, {"id": level.id + "_r2", "kind": "normal", "target": level.targets[1]}, {"id": chosen.id, "kind": "boss", "target": chosen.target}]
	if last: plan.append({"id": SEED_ID, "kind": "seed", "target": seed_target(chosen.target)})
	return plan

static func seed_target(guardian_target: int) -> int:
	return int(floor(guardian_target * SEED_TARGET_MULTIPLIER + 0.5))

## Poder de La Semilla: uno de los jefes que tocaron en la jugada, sorteado con un generador aparte (semilla + "la_semilla").
## No toca el azar principal y da siempre lo mismo para la misma semilla y los mismos jefes.
static func seed_rule(levels: Array, selected: Dictionary, run_seed: int) -> Dictionary:
	var pool: Array = []
	var ids: Array = []
	for index in range(levels.size()):
		if not selected.has(str(index)): continue
		var chosen := candidate(levels[index], selected[str(index)])
		if chosen.is_empty() or chosen.rule.id in ids: continue
		ids.append(chosen.rule.id)
		pool.append(chosen.rule)
	if pool.is_empty(): return {}
	var generator := RandomNumberGenerator.new()
	generator.seed = ("%d:%s" % [run_seed, SEED_ID]).hash()
	return pool[generator.randi_range(0, pool.size() - 1)].duplicate(true)

## `endless_levels` (modo sin fin): los niveles 8+ armados hasta ahora; deben ser exactamente los que arma `endless_level`.
static func valid_progress(game: Dictionary) -> bool:
	var endless: bool = game.get("endless", false)
	var extra: Array = game.get("endless_levels", [])
	if game.campaign.is_empty(): return game.level_index == 0 and game.selected_bosses.is_empty() and game.completed_encounters.is_empty() and not endless and extra.is_empty()
	if not valid(game.campaign) or game.level_index < 0 or game.selected_bosses.size() != game.level_index + 1: return false
	if not endless and (game.level_index > 6 or not extra.is_empty()): return false
	if endless and extra.size() != maxi(game.level_index - 6, 0): return false
	var completed: Array = []
	for index in range(game.level_index + 1):
		var key := str(index)
		if not game.selected_bosses.get(key) is String: return false
		var level: Dictionary
		if index < game.campaign.size(): level = game.campaign[index]
		else:
			level = endless_level(game.campaign, game.selected_bosses, game.run_seed, index + 1)
			if extra[index - game.campaign.size()] != level or level.boss != game.selected_bosses[key]: return false
		var chosen := candidate(level, game.selected_bosses[key])
		if chosen.is_empty(): return false
		var plan := encounters(level, chosen, index == game.campaign.size() - 1)
		if index < game.level_index:
			for encounter in plan: completed.append(encounter.id)
		else:
			if game.level_encounters != plan or game.rival >= plan.size(): return false
			# En La Semilla el poder es el sorteado entre los jefes de la jugada; en el resto, el del jefe del nivel.
			var rule: Dictionary = seed_rule(game.campaign, game.selected_bosses, game.run_seed) if plan[game.rival].kind == "seed" else chosen.rule
			if game.boss_rule != rule: return false
			var count: int = game.rival + (1 if game.phase in ["reward", "repair", "bonus", "perk", "lobby", "shop", "purchase_target", "sticker_choice", "coin_choice", "won"] else 0)
			for i in range(count): completed.append(plan[i].id)
	# Tras La Semilla, «Seguir jugando» deja la jugada en la tienda de su mano: solo ahí y después hay modo sin fin.
	if endless and game.level_index == game.campaign.size() - 1 and (game.rival != game.level_encounters.size() - 1 or game.phase not in ["lobby", "shop", "purchase_target", "sticker_choice", "coin_choice"]): return false
	return completed == game.completed_encounters

## Después de La Semilla (tema 2, docs/MODO-SIN-FIN.md): se vuelve a recorrer la campaña en orden, del nivel 8 en
## adelante (8 → nivel 1, 14 → nivel 7, 15 → nivel 1 otra vez). Objetivos provisionales: el encuentro `step` (0 = primer
## rival del nivel 8, contando rivales y jefes) pide el objetivo de La Semilla × ENDLESS_GROWTH^step, redondeado a 5; el
## jefe además por su factor de dificultad. La tasa se ajusta en el tema 6 (D11).
const ENDLESS_FIRST_LEVEL := 8
const ENDLESS_GROWTH := 1.15
## Tope de cualquier objetivo (evita desbordar enteros en partidas larguísimas).
const ENDLESS_TARGET_CAP := 1000000000000

## Nivel de la campaña (1–7) cuyo fondo, música y jefes usa el nivel `number` (8, 9…).
static func base_level_of(number: int) -> int:
	return (number - ENDLESS_FIRST_LEVEL) % 7 + 1

static func endless_target(seed_target_value: int, step: int, k := 1.0) -> int:
	var value: float = seed_target_value * pow(ENDLESS_GROWTH, step) * k
	if is_nan(value) or value >= ENDLESS_TARGET_CAP: return ENDLESS_TARGET_CAP
	return Catalog.round5(value)

## Objetivo de La Semilla de una jugada: el del guardián elegido para el último nivel × 1,5.
static func run_seed_target(levels: Array, selected: Dictionary) -> int:
	var guardian := candidate(levels[levels.size() - 1], str(selected.get(str(levels.size() - 1), "")))
	return seed_target(guardian.get("target", 0))

## Arma el nivel `number` (8, 9…) con el formato de los de la campaña, más `base_level` y el jefe elegido (`boss`).
## El jefe sale de los 3 del nivel que toca, entre los menos usados en la jugada (`selected`: los jefes ya elegidos, por
## índice de nivel); así no se repite ninguno hasta que el nivel se queda sin jefes nuevos, y ahí vuelven los 3.
## Lo sortea un generador propio (semilla + número de nivel): no toca el azar principal y es siempre el mismo.
static func endless_level(levels: Array, selected: Dictionary, run_seed: int, number: int) -> Dictionary:
	var base := base_level_of(number)
	var source: Dictionary = levels[base - 1]
	var first_step := (number - ENDLESS_FIRST_LEVEL) * 3
	var seed_value := run_seed_target(levels, selected)
	var candidates: Array = []
	for entry in source.candidates:
		var row := Catalog.entry(entry.id)
		var boss: Dictionary = entry.duplicate(true)
		boss.target = endless_target(seed_value, first_step + 2, float(row.get("k", 1.0)) if not row.has("fixed_target") else 1.0)
		candidates.append(boss)
	var uses: Dictionary = {}
	for entry in candidates: uses[entry.id] = 0
	for key in selected:
		if int(key) < number - 1 and uses.has(selected[key]): uses[selected[key]] += 1
	var fewest: int = uses.values().min()
	var pool: Array = candidates.filter(func(entry): return uses[entry.id] == fewest)
	var generator := RandomNumberGenerator.new()
	generator.seed = ("%d:sin_fin:%d" % [run_seed, number]).hash()
	var chosen: Dictionary = pool[generator.randi_range(0, pool.size() - 1)]
	return {"id": "sin_fin_%d" % number, "name": "Nivel %d" % number, "environment": source.environment, "base_level": base,
		"targets": [endless_target(seed_value, first_step), endless_target(seed_value, first_step + 1)],
		"candidates": candidates, "boss": chosen.id}
