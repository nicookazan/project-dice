extends RefCounted
## Logros como datos (tema 4, 30/11/2026; docs/LOGROS-Y-DESBLOQUEOS.md). Cada logro tiene una condición declarativa y
## puede desbloquear medallas o monedas bloqueadas (Coins.LOCKED) para la partida guardada que lo consiguió. Desbloquear
## no regala nada: suma la medalla al pozo de la tienda desde la jugada siguiente. Desde el 01/12/2026 cada logro que
## muestra una medalla en su ícono desbloquea esa medalla (solo Nivel 3 y Nivel 7 no desbloquean nada).
## Los ids son estables y en inglés, para poder mapearlos a los logros de Steam más adelante.
##
## Condiciones (`when`):
## - {"kind": "tutorial"}: terminar el tutorial (lo da ProfileStore.record_run).
## - {"kind": "level", "level": N}: llegar al nivel N en una jugada de campaña.
## - {"kind": "bosses", "level": N}: haber vencido a los 3 jefes del nivel N, sumando jugadas.
## - {"kind": "any_boss", "level": N}: haber vencido a cualquier jefe del nivel N.
## - {"kind": "all_bosses"}: haber vencido a los 21 jefes.
## - {"kind": "seed", "cup": id}: vencer a La Semilla con ese vaso.
## - {"kind": "five", "field": "element"|"material", "value": id}: anotar escalera, full o generala con los 5 dados de ese elemento o material.
## - {"kind": "sixes_generala"}, {"kind": "served_generala"}, {"kind": "full_notebook"}.
## - Sinergias (tema 7, 01/12/2026; la partida guardada lleva las vistas en `synergies_seen`):
##   {"kind": "synergy_any"} la primera; {"kind": "synergy_material"|"synergy_element", "value": id} todas las de ese
##   material o elemento; {"kind": "synergy_group", "count": N} N sinergias en una misma combinación; {"kind": "synergy_all"}.
## - Tema 8 (02/12/2026), con los datos de la partida guardada (ver `earned_by_profile`):
##   {"kind": "uses", "category": "Par", "count": 50} anotar ese grupo N veces, sumando partidas (`category_uses`);
##   {"kind": "all_mastery"} los siete logros de maestría; {"kind": "losses", "count": 10} partidas perdidas (jugadas
##   menos ganadas); {"kind": "skull_saves", "count": 7} salvadas con la calavera (`skull_saves`).
##   {"kind": "endless_level", "level": N}: llegar al nivel N después de La Semilla (hecho «endless»).
const Coins = preload("res://scripts/coins.gd")
const BossCatalog = preload("res://scripts/boss_catalog.gd")
const Synergies = preload("res://scripts/synergies.gd")

## Vasos (tema 5, scripts/cups.gd): cada logro de La Semilla da la icónica de ese vaso y desbloquea el vaso siguiente
## de la cadena (Cups.unlocked_by_achievement); el vaso no va en `unlocks`, que son solo monedas.
const CUPS := ["classic", "materials", "mixed", "elements", "electrician"]
## Categorías de cinco dados: las únicas en las que pueden estar los cinco a la vez.
const FIVE_DICE := ["Escalera", "Full", "Generala"]
const ELEMENT_NAMES := {"fire": "fuego", "water": "agua", "electricity": "electricidad", "earth": "tierra", "wind": "viento"}
const MATERIAL_NAMES := {"steel": "hierro", "copper": "cobre", "gold": "oro", "wood": "madera"}

## Grupos de la vitrina, en orden.
const GROUPS := [["progress", "Progreso"], ["bosses", "Jefes"], ["seed", "La Semilla"], ["elements", "Elementos"], ["materials", "Materiales"], ["combos", "Combinaciones"], ["synergies", "Sinergias"], ["mastery", "Maestría"], ["tutorial", "Tutorial"]]
## Logros de maestría (uno por grupo): el resto de la vitrina «Maestría» depende de ellos.
const MASTERY := ["mastery_pair", "mastery_twopair", "mastery_trio", "mastery_straight", "mastery_full", "mastery_poker", "mastery_generala"]
## Condiciones que se miran con los datos de la partida guardada (no con un hecho de la jugada).
const PROFILE_KINDS := ["uses", "all_mastery", "losses", "skull_saves"]

const DATA := {
	"tutorial_completed": {"name": "Tutorial completado", "text": "Terminaste el tutorial con el vendedor.", "group": "tutorial", "when": {"kind": "tutorial"}, "unlocks": ["vendor_gift"]},
	"level_3": {"name": "Nivel 3", "text": "Llegá al nivel 3.", "group": "progress", "when": {"kind": "level", "level": 3}, "unlocks": []},
	"level_5": {"name": "Nivel 5", "text": "Llegá al nivel 5.", "group": "progress", "when": {"kind": "level", "level": 5}, "unlocks": ["extra_roll_perm"]},
	"level_7": {"name": "Nivel 7", "text": "Llegá al nivel 7.", "group": "progress", "when": {"kind": "level", "level": 7}, "unlocks": []},
	"atheist": {"name": "Ateo", "text": "Vencé a Dios.", "group": "progress", "when": {"kind": "any_boss", "level": 7}, "unlocks": ["extra_hand"]},
	"level_1_bosses": {"name": "Nivel 1 completo", "text": "Vencé a los 3 jefes del nivel 1.", "group": "bosses", "when": {"kind": "bosses", "level": 1}, "unlocks": ["napa"]},
	"level_2_bosses": {"name": "Nivel 2 completo", "text": "Vencé a los 3 jefes del nivel 2.", "group": "bosses", "when": {"kind": "bosses", "level": 2}, "unlocks": ["eternal_brewer"]},
	"level_3_bosses": {"name": "Nivel 3 completo", "text": "Vencé a los 3 jefes del nivel 3.", "group": "bosses", "when": {"kind": "bosses", "level": 3}, "unlocks": ["full_moon"]},
	"level_4_bosses": {"name": "Nivel 4 completo", "text": "Vencé a los 3 jefes del nivel 4.", "group": "bosses", "when": {"kind": "bosses", "level": 4}, "unlocks": ["the_house"]},
	"level_5_bosses": {"name": "Nivel 5 completo", "text": "Vencé a los 3 jefes del nivel 5.", "group": "bosses", "when": {"kind": "bosses", "level": 5}, "unlocks": ["orbit"]},
	"level_6_bosses": {"name": "Nivel 6 completo", "text": "Vencé a los 3 jefes del nivel 6.", "group": "bosses", "when": {"kind": "bosses", "level": 6}, "unlocks": ["instant"]},
	"level_7_bosses": {"name": "Nivel 7 completo", "text": "Vencé a Dios en sus tres formas.", "group": "bosses", "when": {"kind": "bosses", "level": 7}, "unlocks": ["all_seeing_eye"]},
	"all_bosses": {"name": "Cazador de guardianes", "text": "Vencé a los 21 jefes.", "group": "bosses", "when": {"kind": "all_bosses"}, "unlocks": ["bosshunter"]},
	"seed_classic": {"name": "La Semilla", "text": "Vencé a La Semilla con el vaso de cuero.", "group": "seed", "when": {"kind": "seed", "cup": "classic"}, "unlocks": ["icon_debut"]},
	"seed_elements": {"name": "La Semilla · Brasas", "text": "Vencé a La Semilla con las Brasas.", "group": "seed", "when": {"kind": "seed", "cup": "elements"}, "unlocks": ["icon_elements"]},
	"seed_materials": {"name": "La Semilla · Barril", "text": "Vencé a La Semilla con el Barril.", "group": "seed", "when": {"kind": "seed", "cup": "materials"}, "unlocks": ["icon_materials"]},
	"seed_electrician": {"name": "La Semilla · Bobina", "text": "Vencé a La Semilla con la Bobina.", "group": "seed", "when": {"kind": "seed", "cup": "electrician"}, "unlocks": ["icon_electrician"]},
	"seed_mixed": {"name": "La Semilla · Remendado", "text": "Vencé a La Semilla con el Remendado.", "group": "seed", "when": {"kind": "seed", "cup": "mixed"}, "unlocks": ["icon_mixed"]},
	"five_fire": {"name": "Cinco de fuego", "text": "Anotá escalera, full o generala con los 5 dados de fuego.", "group": "elements", "when": {"kind": "five", "field": "element", "value": "fire"}, "unlocks": ["fire_brazier"]},
	"five_water": {"name": "Cinco de agua", "text": "Anotá escalera, full o generala con los 5 dados de agua.", "group": "elements", "when": {"kind": "five", "field": "element", "value": "water"}, "unlocks": ["water_sudestada"]},
	"five_electricity": {"name": "Cinco de electricidad", "text": "Anotá escalera, full o generala con los 5 dados de electricidad.", "group": "elements", "when": {"kind": "five", "field": "element", "value": "electricity"}, "unlocks": ["electric_storm"]},
	"five_earth": {"name": "Cinco de tierra", "text": "Anotá escalera, full o generala con los 5 dados de tierra.", "group": "elements", "when": {"kind": "five", "field": "element", "value": "earth"}, "unlocks": ["earth_terruno"]},
	"five_wind": {"name": "Cinco de viento", "text": "Anotá escalera, full o generala con los 5 dados de viento.", "group": "elements", "when": {"kind": "five", "field": "element", "value": "wind"}, "unlocks": ["wind_pampero"]},
	"five_steel": {"name": "Cinco de hierro", "text": "Anotá escalera, full o generala con los 5 dados de hierro.", "group": "materials", "when": {"kind": "five", "field": "material", "value": "steel"}, "unlocks": ["iron_forge"]},
	"five_copper": {"name": "Cinco de cobre", "text": "Anotá escalera, full o generala con los 5 dados de cobre.", "group": "materials", "when": {"kind": "five", "field": "material", "value": "copper"}, "unlocks": ["copper_wire"]},
	"five_gold": {"name": "Cinco de oro", "text": "Anotá escalera, full o generala con los 5 dados de oro.", "group": "materials", "when": {"kind": "five", "field": "material", "value": "gold"}, "unlocks": ["gold_fever"]},
	"five_wood": {"name": "Cinco de madera", "text": "Anotá escalera, full o generala con los 5 dados de madera.", "group": "materials", "when": {"kind": "five", "field": "material", "value": "wood"}, "unlocks": ["wood_quebracho"]},
	"sixes_generala": {"name": "Generala de seises", "text": "Anotá una generala de seises.", "group": "combos", "when": {"kind": "sixes_generala"}, "unlocks": ["sixes"]},
	"served_generala": {"name": "Servida", "text": "Anotá una generala en la primera tirada.", "group": "combos", "when": {"kind": "served_generala"}, "unlocks": ["served"]},
	"full_notebook": {"name": "Libreta llena", "text": "Anotá las 7 categorías en una misma partida.", "group": "combos", "when": {"kind": "full_notebook"}, "unlocks": ["collection"]},
	"synergy_first": {"name": "Primera sinergia", "text": "Anotá una combinación con una sinergia activa.", "group": "synergies", "when": {"kind": "synergy_any"}, "unlocks": ["syn_affinity"]},
	"synergy_steel": {"name": "Herrero", "text": "Activá las 5 sinergias del hierro.", "group": "synergies", "when": {"kind": "synergy_material", "value": "steel"}, "unlocks": ["syn_forge"]},
	"synergy_copper": {"name": "Electricista", "text": "Activá las 5 sinergias del cobre.", "group": "synergies", "when": {"kind": "synergy_material", "value": "copper"}, "unlocks": ["syn_cable"]},
	"synergy_gold": {"name": "Buscador de oro", "text": "Activá las 5 sinergias del oro.", "group": "synergies", "when": {"kind": "synergy_material", "value": "gold"}, "unlocks": ["syn_goldsmith"]},
	"synergy_wood": {"name": "Ebanista", "text": "Activá las 5 sinergias de la madera.", "group": "synergies", "when": {"kind": "synergy_material", "value": "wood"}, "unlocks": ["syn_carpenter"]},
	"synergy_fire": {"name": "Parrillero", "text": "Activá las 4 sinergias del fuego.", "group": "synergies", "when": {"kind": "synergy_element", "value": "fire"}, "unlocks": ["syn_stove"]},
	"synergy_water": {"name": "Aguatero", "text": "Activá las 4 sinergias del agua.", "group": "synergies", "when": {"kind": "synergy_element", "value": "water"}, "unlocks": ["syn_cistern"]},
	"synergy_electricity": {"name": "Chispero", "text": "Activá las 4 sinergias de la electricidad.", "group": "synergies", "when": {"kind": "synergy_element", "value": "electricity"}, "unlocks": ["syn_rod"]},
	"synergy_earth": {"name": "Chacarero", "text": "Activá las 4 sinergias de la tierra.", "group": "synergies", "when": {"kind": "synergy_element", "value": "earth"}, "unlocks": ["syn_furrow"]},
	"synergy_wind": {"name": "Barrilete cósmico", "text": "Activá las 4 sinergias del viento.", "group": "synergies", "when": {"kind": "synergy_element", "value": "wind"}, "unlocks": ["syn_whirl"]},
	"synergy_three": {"name": "Reacción", "text": "Anotá una combinación con 3 sinergias activas a la vez.", "group": "synergies", "when": {"kind": "synergy_group", "count": 3}, "unlocks": ["syn_chain"]},
	"synergy_all": {"name": "Alquimia", "text": "Activá las 20 sinergias.", "group": "synergies", "when": {"kind": "synergy_all"}, "unlocks": ["syn_alchemist"]},
	"endless_14": {"name": "Más allá", "text": "Llegá al nivel 14 después de La Semilla.", "group": "progress", "when": {"kind": "endless_level", "level": 14}, "unlocks": []},
	"endless_21": {"name": "Sin fin", "text": "Llegá al nivel 21 después de La Semilla.", "group": "progress", "when": {"kind": "endless_level", "level": 21}, "unlocks": []},
	"mastery_pair": {"name": "Pares de memoria", "text": "Anotá 50 pares.", "group": "mastery", "when": {"kind": "uses", "category": "Par", "count": 50}, "unlocks": ["mastery_pair"]},
	"mastery_twopair": {"name": "Dobles de memoria", "text": "Anotá 50 dobles pares.", "group": "mastery", "when": {"kind": "uses", "category": "Doble par", "count": 50}, "unlocks": ["mastery_twopair"]},
	"mastery_trio": {"name": "Tríos de memoria", "text": "Anotá 50 tríos.", "group": "mastery", "when": {"kind": "uses", "category": "Trío", "count": 50}, "unlocks": ["mastery_trio"]},
	"mastery_straight": {"name": "Escaleras de memoria", "text": "Anotá 50 escaleras.", "group": "mastery", "when": {"kind": "uses", "category": "Escalera", "count": 50}, "unlocks": ["mastery_straight"]},
	"mastery_full": {"name": "Full de memoria", "text": "Anotá 50 full.", "group": "mastery", "when": {"kind": "uses", "category": "Full", "count": 50}, "unlocks": ["mastery_full"]},
	"mastery_poker": {"name": "Póker de memoria", "text": "Anotá 50 póker.", "group": "mastery", "when": {"kind": "uses", "category": "Póker", "count": 50}, "unlocks": ["mastery_poker"]},
	"mastery_generala": {"name": "Generalas de memoria", "text": "Anotá 50 generalas.", "group": "mastery", "when": {"kind": "uses", "category": "Generala", "count": 50}, "unlocks": ["mastery_generala"]},
	"mastery_all": {"name": "Maestro", "text": "Conseguí los siete logros de memoria.", "group": "mastery", "when": {"kind": "all_mastery"}, "unlocks": []},
	"losses_10": {"name": "Duro de matar", "text": "Perdé 10 partidas.", "group": "mastery", "when": {"kind": "losses", "count": 10}, "unlocks": ["skull"]},
	"skull_7": {"name": "Siete vidas", "text": "Salvate 7 veces con la calavera.", "group": "mastery", "when": {"kind": "skull_saves", "count": 7}, "unlocks": []}}

## Orden de la vitrina: por grupo y, dentro del grupo, en el orden de DATA.
static func ids() -> Array:
	var result: Array = []
	for group in GROUPS:
		for id in DATA:
			if DATA[id].group == group[0]: result.append(id)
	return result

static func defined(id: String) -> bool:
	return DATA.has(id)

static func name_of(id: String) -> String:
	return DATA.get(id, {}).get("name", id)

static func text_of(id: String) -> String:
	return DATA.get(id, {}).get("text", "")

static func unlocks_of(id: String) -> Array:
	return DATA.get(id, {}).get("unlocks", []).duplicate()

## Monedas desbloqueadas por una lista de logros, sin repetidos.
static func unlocked_coins(achievements: Array) -> Array:
	var result: Array = []
	for id in achievements:
		for coin in DATA.get(id, {}).get("unlocks", []):
			if coin not in result: result.append(coin)
	return result

## El logro que desbloquea una moneda bloqueada ("" si ninguno).
static func unlocker_of(coin_id: String) -> String:
	for id in DATA:
		if coin_id in DATA[id].unlocks: return id
	return ""

## Texto de la condición para la ficha de una medalla bloqueada (con el progreso de jefes o sinergias si corresponde).
static func unlock_hint(coin_id: String, bosses_defeated: Array = [], synergies_seen: Array = [], profile: Dictionary = {}) -> String:
	var id := unlocker_of(coin_id)
	if id == "": return ""
	var text: String = DATA[id].text
	var progress := progress_of(id, bosses_defeated, synergies_seen, profile)
	if not progress.is_empty(): text += " (%d/%d)" % [progress.done, progress.total]
	return text

## Ids del catálogo de los jefes de un nivel (los tres guardianes; en el 7, las tres formas de Dios).
static func level_bosses(level: int) -> Array:
	return BossCatalog.of_level(level).map(func(row): return row.id)

static func all_boss_ids() -> Array:
	var result: Array = []
	for level in range(1, 8): result.append_array(level_bosses(level))
	return result

## Progreso de los logros de jefes y de sinergias: {"done", "total"}; vacío para los demás.
static func progress_of(id: String, bosses_defeated: Array, synergies_seen: Array = [], profile: Dictionary = {}) -> Dictionary:
	var when: Dictionary = DATA.get(id, {}).get("when", {})
	if when.get("kind", "") in PROFILE_KINDS:
		var done := profile_count(when, profile)
		var total: int = MASTERY.size() if when.kind == "all_mastery" else int(when.count)
		return {"done": mini(done, total), "total": total}
	var wanted: Array = []
	var seen: Array = bosses_defeated
	match when.get("kind", ""):
		"bosses": wanted = level_bosses(int(when.level))
		"all_bosses": wanted = all_boss_ids()
		"synergy_material":
			wanted = Synergies.of_material(when.value)
			seen = synergies_seen
		"synergy_element":
			wanted = Synergies.of_element(when.value)
			seen = synergies_seen
		"synergy_all":
			wanted = Synergies.ids()
			seen = synergies_seen
		_: return {}
	return {"done": wanted.filter(func(item): return item in seen).size(), "total": wanted.size()}

## Logros que se cumplen con un hecho de la jugada (`fact`, ver Game.progress_facts) y los jefes vencidos hasta ahora
## (ya incluido el del hecho). Devuelve ids en el orden de DATA; el llamador descarta los que ya tenía.
## `synergies_seen`: sinergias activadas alguna vez por la partida guardada (ya incluidas las del hecho).
static func earned_by(fact: Dictionary, bosses_defeated: Array, synergies_seen: Array = []) -> Array:
	var result: Array = []
	for id in DATA:
		var when: Dictionary = DATA[id].when
		var hit := false
		match when.kind:
			"level": hit = fact.kind == "level" and int(fact.level) >= int(when.level)
			"bosses", "all_bosses":
				var progress := progress_of(id, bosses_defeated)
				hit = fact.kind == "boss" and progress.total > 0 and progress.done == progress.total
			"any_boss": hit = fact.kind == "boss" and level_bosses(int(when.level)).any(func(boss): return boss in bosses_defeated)
			"seed": hit = fact.kind == "seed" and fact.get("cup", "") == when.cup
			"five": hit = fact.kind == "hand" and fact.get("five_" + when.field, "") == when.value
			"sixes_generala": hit = fact.kind == "hand" and fact.get("sixes_generala", false)
			"served_generala": hit = fact.kind == "hand" and fact.get("served_generala", false)
			"full_notebook": hit = fact.kind == "hand" and fact.get("full_notebook", false)
			"synergy_any": hit = fact.kind == "hand" and not fact.get("synergies", []).is_empty()
			"synergy_group": hit = fact.kind == "hand" and int(fact.get("synergy_count", 0)) >= int(when.count)
			"endless_level": hit = fact.kind == "endless" and int(fact.get("level", 0)) >= int(when.level)
			"synergy_material", "synergy_element", "synergy_all":
				var progress := progress_of(id, bosses_defeated, synergies_seen)
				hit = fact.kind == "hand" and not fact.get("synergies", []).is_empty() and progress.done == progress.total
		if hit: result.append(id)
	return result

## Cuánto lleva la partida guardada `profile` en una condición de perfil.
static func profile_count(when: Dictionary, profile: Dictionary) -> int:
	match when.get("kind", ""):
		"uses": return int(profile.get("category_uses", {}).get(when.category, 0))
		"all_mastery": return MASTERY.filter(func(id): return id in profile.get("achievements", [])).size()
		"losses": return maxi(0, int(profile.get("plays", 0)) - int(profile.get("wins", 0)))
		"skull_saves": return int(profile.get("skull_saves", 0))
	return 0

## Logros de perfil que ya se cumplen con los datos de la partida guardada (en el orden de DATA). «Maestro» se mira
## después de los de maestría, así entra en la misma escritura.
static func earned_by_profile(profile: Dictionary) -> Array:
	var result: Array = []
	var seen: Dictionary = profile.duplicate()
	seen["achievements"] = profile.get("achievements", []).duplicate()
	for id in DATA:
		var when: Dictionary = DATA[id].when
		if when.kind not in PROFILE_KINDS or when.kind == "all_mastery": continue
		if profile_count(when, seen) >= int(when.count):
			result.append(id)
			if id not in seen.achievements: seen.achievements.append(id)
	for id in DATA:
		if DATA[id].when.kind == "all_mastery" and profile_count(DATA[id].when, seen) >= MASTERY.size(): result.append(id)
	return result

## Grupo anotado en la mano (Par, Doble par, … Generala), o "" si fue solo sobrantes. Cuenta para la maestría (tema 8).
static func combination_category(score: Dictionary) -> String:
	for row in score.get("rows", []):
		if not row.get("ids", []).is_empty() and row.get("category", "") in preload("res://scripts/boss_rules.gd").CATEGORIES: return row.category
	return ""

## Hecho de una mano anotada: qué logros de mano puede dar. `score`: el cálculo anotado; `dice`: los dados de la jugada;
## `categories`: las categorías anotadas en la jugada (incluida esta).
static func hand_fact(score: Dictionary, dice: Array, categories: Array) -> Dictionary:
	var fact := {"kind": "hand", "category": combination_category(score)}
	# Sinergias activas en la combinación anotada (tema 7): distintas, en el orden del catálogo.
	var synergies: Array = []
	for row in score.get("rows", []):
		for entry in row.get("synergies", []):
			if entry.id not in synergies: synergies.append(entry.id)
	fact["synergies"] = synergies
	fact["synergy_count"] = synergies.size()
	var combo: Dictionary = {}
	for row in score.get("rows", []):
		if row.get("category", "") in FIVE_DICE and row.get("ids", []).size() == 5: combo = row
		elif row.get("category", "") == "Generala" and combo.is_empty(): combo = row
	var categories_needed: Array = preload("res://scripts/boss_rules.gd").CATEGORIES
	fact["full_notebook"] = categories_needed.all(func(category): return category in categories)
	if combo.is_empty(): return fact
	var ids: Array = combo.ids
	if combo.category in FIVE_DICE and ids.size() == 5:
		for field in ["element", "material"]:
			var first: String = str(dice[ids[0]].get(field, ""))
			var valid := ELEMENT_NAMES.has(first) if field == "element" else MATERIAL_NAMES.has(first)
			if valid and ids.all(func(id): return str(dice[id].get(field, "")) == first): fact["five_" + field] = first
	if combo.category == "Generala":
		fact["sixes_generala"] = ids.all(func(id): return int(dice[id].value) == 6)
		fact["served_generala"] = bool(score.get("served", false))
	return fact
