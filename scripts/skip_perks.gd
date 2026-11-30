extends RefCounted
## Ventajas por saltear un rival (D22, 30/11/2026): datos y sorteos puros. Montos y pesos provisionales.
## Cada rival salteable tiene una sola ventaja, que sale de la semilla, el nivel y el encuentro: se ve antes de decidir
## y no cambia al recargar. Lo que trae adentro (medalla, monedas, stickers, mejoras) se sortea al saltear.
const Coins = preload("res://scripts/coins.gd")
const Shop = preload("res://scripts/shop.gd")
const Stickers = preload("res://scripts/stickers.gd")

const WEIGHTS := {"cash": 1.0, "stickers": 1.0, "medal": 1.0, "uses": 1.0, "dice": 1.0}
const CASH := 10
## Paquetes de stickers que se abren, uno detrás del otro, y cuántos muestra cada uno (se elige uno).
const STICKER_PACKS := 2
const STICKERS_PER_PACK := 3
## Mejoras de dados: opciones a la vista y cuántas se toman.
const DICE_OPTIONS := 5
const DICE_PICKS := 2
## Paquete de regalo de cada ventaja con monedas (tamaños en Shop.COIN_PACK_SIZES).
const COIN_PACKS := {"medal": "gift_medal", "uses": "gift_uses"}
const NAMES := {"cash": "+$10", "stickers": "Dos paquetes de stickers", "medal": "Una medalla al azar",
	"uses": "Elegís 2 monedas de un uso", "dice": "Elegís 2 mejoras de dados"}

static func generator(run_seed: int, level: int, encounter: int, step: String) -> RandomNumberGenerator:
	var result := RandomNumberGenerator.new()
	result.seed = hash([run_seed, level, encounter, "saltear", step])
	return result

## Solo depende de las tablas de la partida (no del inventario): comprar después de verla no la cambia.
static func available(kind: String, tables: Dictionary, stickers: Dictionary) -> bool:
	match kind:
		"cash": return true
		"stickers": return defined_stickers(stickers).size() >= STICKERS_PER_PACK
		"medal": return _count(tables, "passive") >= Shop.COIN_PACK_SIZES[COIN_PACKS.medal].shown
		"uses": return _count(tables, "consumable") >= Shop.COIN_PACK_SIZES[COIN_PACKS.uses].shown
		"dice": return ["global", "face"].all(func(kind_name): return tables.get("numbers", []).any(func(item): return item is Dictionary and item.get("kind") == kind_name))
	return false

static func _count(tables: Dictionary, type: String) -> int:
	return tables.get("coins", []).filter(func(item): return Coins.definition(item.effect.coin_id).type == type and not Coins.locked(item.effect.coin_id)).size()

static func defined_stickers(stickers: Dictionary) -> Array:
	return Stickers.CATEGORIES.keys().filter(func(id): return Stickers.defined(id, stickers))

static func draw_kind(tables: Dictionary, stickers: Dictionary, rng: RandomNumberGenerator) -> String:
	var pool: Array = []
	for kind in WEIGHTS:
		if available(kind, tables, stickers): pool.append({"kind": kind, "weight": WEIGHTS[kind]})
	return "" if pool.is_empty() else Shop.pick(pool, rng).kind

static func draw_stickers(stickers: Dictionary, rng: RandomNumberGenerator) -> Array:
	var pool := defined_stickers(stickers)
	var result: Array = []
	for index in range(mini(STICKERS_PER_PACK, pool.size())): result.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return result

## Monedas del regalo: del tipo que corresponde, sin las medallas propias, las bloqueadas ni las de una vez ya vistas.
## {"items": ids, "once_seen": Array}; sin ids si no alcanzan.
static func draw_coins(kind: String, tables: Dictionary, owned: Array, once_seen: Array, unlocked: Array, rng: RandomNumberGenerator) -> Dictionary:
	var type := "passive" if kind == "medal" else "consumable"
	var pool: Array = tables.get("coins", []).filter(func(item):
		var id: String = item.effect.coin_id
		if Coins.definition(id).type != type or (Coins.locked(id) and id not in unlocked): return false
		if type == "passive" and id in owned and not Coins.stackable(id): return false
		return not (Coins.once_per_run(id) and id in once_seen))
	var size: String = COIN_PACKS[kind]
	var rules: Dictionary = Shop.COIN_PACK_SIZES[size]
	var entry := {"kind": "coin_pack", "price": 0, "weight": 1.0, "effect": {"size": size, "shown": rules.shown, "picks": rules.picks}}
	var seen := once_seen.duplicate()
	var staged: bool = tables.get("coin_type_weights") is Dictionary and not tables.coin_type_weights.is_empty()
	var pack: Dictionary = Shop._draw_coin_pack(pool, [entry], tables, staged, rng, seen) if not pool.is_empty() else {}
	return {"items": pack.effect.items if not pack.is_empty() else [], "once_seen": seen}
