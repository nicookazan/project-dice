extends RefCounted
const Materials = preload("res://scripts/materials.gd")
## Explicit provisional data for step 16, opt-in only. Not approved commercial balance.
const ID := "nivel-corto-prueba-v1"
const SAVE_PATH := "user://saves/validacion-nivel-v1.json"
const Coins = preload("res://scripts/coins.gd")
const Shop = preload("res://scripts/shop.gd")

## Precios del 04/12/2026 (pedido del autor): componentes $5, stickers todos $4 (el paquete $6) y cambios de cara en
## componentes a $4, con una de cada cinco apariciones.
const COMPONENT_PRICE := 5
const STICKER_PRICE := 4
const STICKER_PACK_PRICE := 6
const FACE_PRICE := 4
const FACE_SHARE := 0.2

static func stickers() -> Dictionary:
	return {
		"pair_loose": {"points_per_level": 2, "multiplier_per_level": 0.25, "price": STICKER_PRICE},
		"trio": {"points_per_level": 3, "multiplier_per_level": 0.5, "price": STICKER_PRICE},
		"straight": {"points_per_level": 0, "multiplier_per_level": 1.0, "price": STICKER_PRICE},
		"full": {"points_per_level": 4, "multiplier_per_level": 0.75, "price": STICKER_PRICE},
		"poker": {"points_per_level": 5, "multiplier_per_level": 1.25, "price": STICKER_PRICE},
		"generala": {"points_per_level": 7, "multiplier_per_level": 1.5, "price": STICKER_PRICE}
	}

static func tables() -> Dictionary:
	var result := {"coins": [], "components": [], "numbers": [], "stickers": [], "numeric_rarity_weights": {"common": 4.0, "rare": 2.0, "epic": 1.0, "legendary": 0.5}}
	var staged := Shop.default_tables()
	result["coin_type_weights"] = staged.coin_type_weights
	result["coin_rarity_weights"] = staged.coin_rarity_weights
	result["coin_packs"] = staged.coin_packs
	for id in Coins.catalog(): result.coins.append({"kind": "coin", "price": Coins.definition(id).price, "weight": 1.0, "effect": {"coin_id": id}})
	for id in Materials.METALS: result.components.append({"kind": "material", "price": COMPONENT_PRICE, "weight": 1.0, "effect": {"id": id}})
	for id in ["fire", "water", "electricity", "earth", "wind"]: result.components.append({"kind": "element", "price": COMPONENT_PRICE, "weight": 1.0, "effect": {"id": id}})
	var face_weight: float = float(result.components.size()) * FACE_SHARE / (1.0 - FACE_SHARE) / 6.0
	for n in range(1, 7): result.components.append({"kind": "face", "price": FACE_PRICE, "weight": face_weight, "effect": {"number": n}})
	# Las gemas ya no se venden (25/11/2026): son la recompensa de cada jefe (una por jefe, ver Game.pending_reward).
	result["gems"] = []
	for id in ["emerald", "sapphire", "ruby", "diamond"]: result.gems.append({"kind": "shell", "price": 0, "weight": 1.0, "effect": {"id": id, "intact": true}})
	var rarities := ["common", "rare", "epic", "legendary"]
	var globals := [1, 4, 6, 9]
	for n in range(1, 7):
		for r in range(4):
			result.numbers.append({"kind": "global", "price": 2 + r, "weight": 1.0, "rarity": rarities[r], "effect": {"number": n, "amount": globals[r]}})
		result.numbers.append({"kind": "face", "price": 2, "weight": 1.0, "rarity": "common", "effect": {"number": n}})
	var pool: Array = []
	for id in stickers():
		pool.append(id)
		result.stickers.append({"kind": "sticker", "price": stickers()[id].price, "weight": 1.0, "effect": {"id": id}})
	for kind in ["choose_one", "receive_two"]:
		result.stickers.append({"kind": "pack", "price": STICKER_PACK_PRICE, "weight": 1.0, "effect": {"pack_kind": kind, "pool": pool.duplicate()}})
	return result

static func apply(game) -> void:
	game.sticker_catalog = stickers()
	game.shop_tables = tables()
