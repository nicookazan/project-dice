extends RefCounted
## Controlled results for tests only; never loaded by the playable game.
const DiceState = preload("res://scripts/dice_state.gd")
const Rules = preload("res://scripts/rules.gd")

## Partida de prueba que deja repetir categoría: para medir poderes que se arrastran entre manos sin cambiar la jugada.
class RepeatGame extends "res://scripts/game.gd":
	func scored_categories() -> Array: return []

## Para probar la mano siguiente aunque la primera ya alcanzara: al llegar al objetivo el encuentro se termina (D24).
static func keep_playing(game) -> void:
	game.level_encounters[game.rival].target = game.points + 1

static func group(ids: Array, category: String) -> Dictionary:
	return {"ids": ids, "category": category, "locked": false}

## Cuenta de varios grupos a la vez (la mesa anota uno solo por mano): prueba la aritmética y el alcance de cada grupo.
static func multi_score(game, groups: Array) -> Dictionary:
	var context: Dictionary = game.coin_context()
	context.erase("scored_categories")
	return Rules.score(game.dice, groups, game.passives, game.impulses, game.rolls_made == 1, game.global_points, game.cup.stickers, game.sticker_catalog, game.boss_context(), context)

static func dice_with_values(values: Array) -> Array:
	var result: Array = []
	for id in range(values.size()):
		var die := DiceState.create_die(id)
		die.value = values[id]
		die.face_index = values[id] - 1
		die.zone = "reserve"
		result.append(die)
	return result

static func set_values(game, values: Array) -> void:
	set_results(game, values)
	game.rolls_made = 2
	game.rolls_left = 1

static func set_results(game, values: Array) -> void:
	assert(values.size() == DiceState.COUNT, "Game fixtures must keep five dice.")
	# Keep the actual persistent dice and their references/components.
	for id in range(values.size()):
		game.dice[id].value = values[id]
		game.dice[id].face_index = game.dice[id].faces.find(values[id])
		game.dice[id].zone = "reserve"

static func set_coin_offer(game, slot: int, id: String) -> void:
	var ids: Array = game.offers
	ids[slot] = id
	game.offers = ids
