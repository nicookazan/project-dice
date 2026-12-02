extends RefCounted
## Pure descriptions plus a presentation-only observer. No mutation of game data.
const LINES = {"dia": "¿Una mano más? El mate todavía está caliente.", "tarde": "La mesa es la misma. Las miradas, no tanto.", "noche": "Afuera ya cerraron. Acá todavía se juega.", "cierre": "Taparon las ventanas. Nadie se levantó.", "espacio": "El club sigue acá. El barrio quedó lejos.", "agujero_negro": "No mires afuera. Terminá de contar.", "cielo": "Llegaste. Ahora anotá sin bajar la mirada."}
## Categorías que suenan como jugada fuerte al anotar («anotar grande»).
const BIG_CATEGORIES = ["Póker", "Generala"]
var observed: Dictionary = {}

static func profile(game) -> Dictionary:
	var actor := "common"
	if game.is_boss(): actor = "god" if not game.campaign.is_empty() and game.base_level_index() == 6 else game.boss_rule.kind
	var dialogue: String = LINES.get(game.environment_id(), LINES.dia)
	if game.is_boss() and actor != "god": dialogue = "El jefe marca la condición: " + game.boss_rule.name + "."
	return {"environment": game.environment_id(), "actor": actor, "finale": finale_stage(game), "seed": game.run_seed, "guardian_id": game.selected_bosses.get(str(game.level_index), "") if not game.campaign.is_empty() else "", "rule_target": game.boss_rule.target, "boss_id": game.boss_rule.get("id", ""), "thermos_stolen": game.thermos_stolen(), "level": game.base_level_index(), "dialogue": dialogue, "beverage": "mate", "cup": game.cup_kind}

## Música del momento: la del ambiente, o la de La Semilla desde que arranca su encuentro hasta el final.
static func music_for(profile_data: Dictionary) -> String:
	return "semilla" if profile_data.finale in ["matrix", "ending"] else profile_data.environment

static func big_score(score: Dictionary) -> bool:
	return score.get("rows", []).any(func(row): return row.get("category", "") in BIG_CATEGORIES)

## Etapa del final de La Semilla: «matrix» durante su encuentro; «beaten» desde que se vence al guardián hasta que se deja
## la mano con el maletín (el guardián sigue vivo y el bar intacto); "" en cualquier otro momento.
static func finale_stage(game) -> String:
	if game.campaign.is_empty() or game.level_encounters.size() < 4 or game.endless: return ""
	if game.is_seed(): return "ending" if game.phase == "won" else "matrix"
	if game.is_seed_shop_visit() and game.phase in ["reward", "repair", "bonus", "lobby", "shop", "purchase_target", "sticker_choice", "coin_choice"]: return "beaten"
	return ""

func observe(game) -> Dictionary:
	var now := {"seed": game.run_seed, "level": game.level_index, "rival": game.rival, "phase": game.phase, "rolls": game.rolls_made, "event": game.event_sequence, "groups": game.groups.size(), "receipts": game.purchase_receipts.size(), "repair": game.repair_resolution.get("status", ""), "broken": game.dice.filter(func(die): return die.shell_broken).size()}
	var cue := {}
	if not observed.is_empty() and now.seed == observed.seed:
		if now.level != observed.level: cue = {"sound": "level", "text": "Nuevo nivel · jefe anunciado"}
		elif now.rival == observed.rival:
			if now.rolls > observed.rolls: cue = {"sound": "roll", "text": "Tirada resuelta · elegí tus grupos"}
			elif now.phase in ["hand_result", "lost"] and observed.phase == "play": cue = {"sound": "break" if now.broken > observed.broken else "score_big" if big_score(game.last_score) else "score", "text": "Mano anotada" + (" · carcasa resquebrajada (R)" if now.broken > observed.broken else " · lapicera azul")}
			elif now.receipts > observed.receipts: cue = {"sound": "buy", "text": "Compra aplicada · pago único"}
			elif now.repair == "repaired" and observed.repair == "pending": cue = {"sound": "repair", "text": "Reparación aplicada"}
			elif now.groups > observed.groups: cue = {"sound": "move", "text": "Grupo formado · editable hasta relanzar"}
	observed = now
	return cue
