extends RefCounted
## Guion del tutorial como datos (docs/TUTORIAL.md). Nada de esto toca el azar de las jugadas normales:
## las tiradas guionadas, la semilla de la tienda y el jefe vendedor solo se usan con `Game.tutorial`.
const ENCOUNTERS := [
	{"id": "tutorial_r1", "kind": "normal", "target": 40},
	{"id": "tutorial_r2", "kind": "normal", "target": 70},
	{"id": "tutorial_vendedor", "kind": "boss", "target": 125}]
## Plata con la que se entra a la tienda guiada.
const SHOP_CASH := 20
## Semilla fija de la tienda del tutorial (se busca con tools/tutorial_shop_seeds.gd; el autor puede cambiarla).
## 53 desde el 25/11/2026 (la tienda suma la sección de un uso y cambió el sorteo): gema, elemento, cara, mejora de número,
## sticker, tres monedas pasivas, paquete y una de un uso. Falta la aprobación del autor.
const SHOP_SEED := 53
## Tiradas guionadas del primer encuentro: [mano][tirada] = valores que salen, para los dados que se tiran, en orden de id.
## Mano 1: 4 4 2 6 3 → se conservan los 4 y se tiran los otros tres → 4 1 5 → trío de cuatros.
## Mano 2: 6 6 6 3 2 → otro trío, que no se puede anotar (ya se usó contra este rival) → se tiran los dos últimos → 3 3 → full.
const ROLLS := [[[4, 4, 2, 6, 3], [4, 1, 5]], [[6, 6, 6, 3, 2], [3, 3]]]

## Zonas de la pantalla (coordenadas lógicas 1440 × 900) a las que apuntan los carteles.
const ZONES := {
	"roll": Rect2(1082, 681, 312, 47), "group": Rect2(375, 681, 224, 47), "to_cup": Rect2(611, 681, 224, 47),
	"score": Rect2(40, 681, 292, 47), "table": Rect2(712, 324, 350, 330), "cup": Rect2(1082, 324, 358, 330),
	"groups": Rect2(366, 324, 330, 330), "notebook": Rect2(18, 18, 324, 652), "boss_hand": Rect2(560, 20, 330, 160),
	"close": Rect2(375, 626, 236, 42), "next_hand": Rect2(725, 626, 262, 42), "choice_shop": Rect2(338, 565, 366, 56),
	"payout_continue": Rect2(768, 510, 232, 56), "lobby_shop": Rect2(748, 430, 272, 58), "lobby_play": Rect2(380, 430, 292, 58),
	"inventory": Rect2(40, 740, 700, 130), "thermos": Rect2(1180, 130, 220, 260), "advance": Rect2(1025, 25, 380, 93),
	"components": Rect2(538, 252, 367, 179), "coins": Rect2(534, 442, 560, 179), "single_use": Rect2(1122, 442, 208, 179),
	"stickers": Rect2(929, 252, 388, 179), "cash": Rect2(518, 30, 193, 80), "seller": Rect2(60, 160, 440, 470),
	# Tienda guiada: las dos ofertas de componentes, el dado 1 y los botones de la ventana de compra, la fila de dados de abajo.
	"comp_0": Rect2(550, 280, 171, 145), "comp_1": Rect2(722, 280, 171, 145), "pt_die0": Rect2(362, 256, 132, 116),
	"pt_confirm": Rect2(354, 659, 732, 46), "pt_synergy": Rect2(314, 125, 190, 36), "inv_dice": Rect2(355, 805, 370, 70),
	"lobby_skip": Rect2(434, 548, 176, 42)}
## Lo que siempre se puede tocar para no quedar encerrado: Menú, Opciones y Abandonar partida.
const ALWAYS_CLICK := [Rect2(1220, 23, 185, 38), Rect2(1025, 126, 380, 36), Rect2(60, 300, 236, 50), Rect2(60, 366, 236, 50)]
## Zonas que habilita cada acción cuando el paso no dice otra cosa (`click`).
const ACTION_ZONES := {"roll": ["roll"], "score": ["score"], "close": ["close"], "next_hand": ["next_hand"], "continue": ["payout_continue"],
	"open_shop": ["lobby_shop"], "play_next": ["lobby_play"], "to_cup": ["to_cup", "cup"], "group": ["group", "groups"], "select": ["table"]}

static func rolls_for(hand: int, roll_number: int, count: int) -> Array:
	## Valores guionados para la tirada `roll_number` (0 = primera) de la mano `hand` (1 = primera), o [] si no hay.
	if hand < 1 or hand > ROLLS.size() or roll_number < 0 or roll_number >= ROLLS[hand - 1].size(): return []
	var values: Array = ROLLS[hand - 1][roll_number]
	return values.duplicate() if values.size() == count else []

static func note(text: String, zone: String, side := "right") -> Dictionary:
	return {"text": text, "zone": zone, "side": side}

## Paso actual según el estado visible. `ctx`: phase, rival, hand, rolls_made, grouped (cantidad de grupos), cup (ids en el vaso),
## selected (ids elegidos), points, target, boss (el encuentro es el jefe), shop_visited.
## Devuelve {} si no hay guía. `allow` lista las acciones que el paso deja hacer; `select` la selección que espera.
static func step(ctx: Dictionary) -> Dictionary:
	var phase: String = ctx.get("phase", "")
	var rival: int = ctx.get("rival", 0)
	if phase == "level_intro":
		return {"id": "intro", "notes": [], "allow": ["begin"], "select": []}
	if rival == 0 and phase == "play":
		return _first_encounter(ctx)
	if rival == 0 and phase == "hand_result":
		if int(ctx.points) >= int(ctx.target):
			return {"id": "close_1", "notes": [note("Llegaste al objetivo. Cerrá el encuentro para cobrar.", "close", "above")], "allow": ["close"], "select": []}
		return {"id": "next_hand_1", "notes": [note("Todavía no llegaste al objetivo: jugá la segunda mano.", "next_hand", "above")], "allow": ["next_hand"], "select": []}
	if rival == 0 and phase == "reward":
		# Abajo del botón: arriba taparía cuánto se ganó.
		return {"id": "reward_1", "notes": [note("Ganaste y cobraste. Tocá Continuar.", "payout_continue", "below")], "allow": ["continue"], "select": []}
	if rival == 0 and phase == "lobby" and not ctx.get("shop_visited", false):
		return {"id": "lobby_shop_1", "notes": [note("Antes de seguir, pasá por la tienda: ahí se compran las mejoras.", "lobby_shop", "above")], "allow": ["open_shop"], "select": []}
	if rival == 0 and phase == "lobby":
		return {"id": "lobby_play_1", "notes": [
			note("La tienda se cierra al salir y vuelve después de tu próxima victoria. Ahora jugá contra el siguiente rival.", "lobby_play", "above"),
			note("Saltear: a un rival común lo podés saltear. No cobrás, y no hay recompensa ni tienda nueva, pero elegís un premio. Acá no se puede: es para que sepas que existe.", "lobby_skip", "below")], "allow": ["play_next"], "select": []}
	if phase == "shop" and rival == 0: return _shop(ctx)
	if phase == "purchase_target" and rival == 0: return _purchase(ctx)
	if rival == 2 and phase == "play" and int(ctx.get("hand", 1)) == 1 and int(ctx.get("rolls_made", 0)) == 0:
		# Un solo cartel bajo la mano del jefe: dos carteles se pisaban entre sí y con el marco de la mano.
		return {"id": "boss_intro", "notes": [
			note("Cada jefe tiene una mecánica propia. Esta es la del vendedor: al terminar te saca toda la plata. Tocá su mano para ver el poder en cualquier momento.", "boss_hand", "below")], "blocking": true, "allow": ["all"], "select": []}
	return {}

static func _first_encounter(ctx: Dictionary) -> Dictionary:
	var hand: int = ctx.hand
	var rolls_made: int = ctx.rolls_made
	var cup: Array = ctx.cup
	var selected: Array = ctx.selected
	var grouped: int = ctx.grouped
	if rolls_made == 0:
		var intro := [note("Este es tu objetivo: sumar 40 puntos en dos manos.", "notebook"), note("Los cinco dados esperan en el vaso. Tirá.", "roll", "above")]
		return {"id": "h%d_roll_0" % hand, "notes": intro if hand == 1 else [note("Segunda mano: tirá de nuevo los cinco dados.", "roll", "above")], "allow": ["roll"], "select": []}
	if grouped > 0:
		return {"id": "h%d_score" % hand, "notes": [note("Con el grupo armado, anotá la mano: la previsión de la libreta es exactamente lo que vas a sumar.", "score", "above")], "allow": ["score"], "select": []}
	var throw_ids: Array = [2, 3, 4] if hand == 1 else [3, 4]
	if rolls_made == 1:
		if cup.is_empty() and hand == 2 and "h2_repeat_blocked" not in ctx.get("seen", []):
			# Segunda mano: sale otro trío, que ya se anotó contra este rival. Se prueba armarlo y el botón dice que no se puede.
			if not selection_matches([0, 1, 2], selected):
				return {"id": "h2_repeat", "notes": [note("Salió otro trío: los tres 6. Probá armarlo: tocá los tres 6.", "table", "above")], "allow": ["select"], "select": [0, 1, 2], "highlight": [0, 1, 2]}
			return {"id": "h2_repeat_blocked", "notes": [
				note("Mirá el botón: dice «Trío ya usado». Contra el mismo rival no se puede anotar dos veces el mismo grupo: cada categoría se usa una sola vez.", "group", "above"),
				note("Hay que buscar otro grupo. Seguí con un full: conservá los tres 6 y tirá los otros dos dados.", "table", "above")], "blocking": true, "clear_on_dismiss": true, "allow": ["all"], "select": []}
		if cup.is_empty():
			var text := "Elegí los dados que querés volver a tirar. Los dos 4 se quedan: tocá los otros tres y mandalos al vaso." if hand == 1 else "Vamos por un full: tocá los dos dados sueltos (los últimos) para tirarlos de nuevo y mandalos al vaso."
			if Array(selected).size() > 0 and selection_matches(throw_ids, selected):
				return {"id": "h%d_to_cup" % hand, "notes": [note("Listo. Apretá «Al vaso →» o arrastrá esos dados al vaso, a la derecha.", "to_cup", "above")], "allow": ["select", "to_cup"], "select": throw_ids, "to_cup_select": throw_ids, "highlight": throw_ids, "glow_zones": ["to_cup", "cup"]}
			return {"id": "h%d_select_throw" % hand, "notes": [note(text, "table", "above")], "allow": ["select", "to_cup"], "select": throw_ids, "to_cup_select": throw_ids, "highlight": throw_ids}
		return {"id": "h%d_roll_1" % hand, "notes": [note("Ya están en el vaso. Tirá otra vez: los dados que dejaste en la mesa se conservan.", "roll", "above")], "allow": ["roll"], "select": []}
	var group_ids: Array = [0, 1, 2] if hand == 1 else [0, 1, 2, 3, 4]
	var group_text := "Salió otro 4: tenés un trío. Armalo con esos tres dados." if hand == 1 else "¡Salieron dos 3! Tenés tres 6 y dos 3: un full. Armalo con los cinco dados."
	return {"id": "h%d_group" % hand, "notes": [note(group_text, "table", "above"), note("Se arma tocando la jugada posible de la izquierda (%s), o eligiendo los dados y apretando Armar grupo." % ("Trío" if hand == 1 else "Full"), "groups", "left")], "allow": ["select", "group"], "select": group_ids, "group_select": group_ids, "highlight": group_ids, "glow_zones": ["play_first", "group"]}

## La tienda: primero un recorrido (con «Continuar») y después una compra guiada. Componentes trae siempre Hierro y Fuego
## (ver Game._generated_shop): el Dado 1 con los dos arma la sinergia Forja, que es lo que se explica.
static func _shop(ctx: Dictionary) -> Dictionary:
	if "shop" not in ctx.get("seen", []):
		return {"id": "shop", "notes": [
			note("Acá comprás mejoras con la plata que cobraste. Tenés $%d. Al salir, la tienda se cierra." % SHOP_CASH, "cash", "below"),
			note("Stickers: potencian una categoría y se pegan en el termo.", "stickers", "above"),
			note("Componentes: elementos y materiales, para uno de tus cinco dados.", "components", "left"),
			note("Medallas: cambian las reglas mientras las tenés. Podés vender las tuyas arrastrándolas al maletín.", "coins", "left"),
			note("Moneda de un uso: se gasta al usarla.", "single_use", "below")], "blocking": true, "allow": ["all"], "select": []}
	if ctx.get("d0_material", "") != "steel":
		return {"id": "shop_buy_material", "notes": [note("Probemos con un material. El Hierro suma puntos si lo conservás al relanzar. Tocalo para comprarlo.", "comp_0", "below")], "allow": ["buy"], "click": ["comp_0"], "select": []}
	if ctx.get("d0_element", "") != "fire":
		return {"id": "shop_buy_element", "notes": [note("Ahora un elemento: el Fuego. Si lo ponés en el mismo dado que el Hierro, pasa algo especial. Tocalo.", "comp_1", "below")], "allow": ["buy"], "click": ["comp_1"], "select": []}
	return {"id": "shop_done", "notes": [
		note("Tu Dado 1 es de Hierro con Fuego: eso arma una sinergia, Forja. Cada material con cada elemento tiene la suya.", "inv_dice", "above"),
		note("Tocá un dado para ver su ficha con la sinergia, o «Volver a la mesa» para seguir.", "advance", "below")], "allow": ["exit_shop"], "click": ["advance", "inv_dice"], "select": []}

## La ventana de compra: elegir el Dado 1 y confirmar. Con el elemento, el cartel apunta a «Ver sinergias».
static func _purchase(ctx: Dictionary) -> Dictionary:
	if int(ctx.get("purchase_die", -1)) != 0:
		return {"id": "buy_die", "notes": [note("Elegí el dado que lo recibe: el Dado 1.", "pt_die0", "left")], "allow": ["buy"], "click": ["pt_die0"], "select": []}
	if ctx.get("purchase_kind", "") == "element":
		return {"id": "buy_confirm_element", "notes": [
			note("El Dado 1 ya es de Hierro: con Fuego forma la sinergia Forja. Tocá «Ver sinergias» para ver qué hace.", "pt_synergy", "left"),
			note("Cuando termines, confirmá la compra.", "pt_confirm", "below")], "allow": ["buy"], "click": ["pt_synergy", "pt_confirm"], "select": []}
	return {"id": "buy_confirm_material", "notes": [note("Confirmá la compra.", "pt_confirm", "below")], "allow": ["buy"], "click": ["pt_confirm"], "select": []}

## Zonas de la pantalla que el paso deja tocar (solo para pasos que no tapan el mouse). Siempre incluye Menú y Abandonar.
static func click_rects(step: Dictionary) -> Array:
	var rects: Array = ALWAYS_CLICK.duplicate()
	var zones: Array = step.get("click", [])
	if zones.is_empty():
		for action in step.get("allow", []):
			for zone in ACTION_ZONES.get(action, []): zones.append(zone)
	for zone in zones:
		if ZONES.has(zone): rects.append(ZONES[zone])
	return rects

## ¿La acción está permitida en este paso? "all" deja todo; sin paso (o sin notas esperadas) no se bloquea nada.
static func allows(current: Dictionary, action: String) -> bool:
	if current.is_empty(): return true
	var allowed: Array = current.get("allow", [])
	return "all" in allowed or action in allowed

## ¿La selección actual coincide con la que espera el paso (sin importar el orden)?
static func selection_matches(expected: Array, selected: Array) -> bool:
	if expected.size() != selected.size(): return false
	var a := expected.duplicate()
	var b := selected.duplicate()
	a.sort()
	b.sort()
	return a == b
