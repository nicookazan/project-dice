extends RefCounted
## Earned material counters are changed only by effective rerolls.
const STEEL_POINTS := 3.0
const COPPER_MULTIPLIER := 0.5

## Tabla única de materiales del cuerpo (D16). `base` es el metal del que toma la mecánica. Desde el 01/12/2026 (tema 7,
## decisión 7.9) el oro tiene mecánica propia: no acumula puntos y paga +$3 si está en la combinación de la mano que gana
## el encuentro (Synergies.gold_cash, cobrado por game.gd).
## `name` es lo que se muestra en el juego («Hierro» para el id interno `steel`, para no migrar partidas).
## `body_kind` es el cuerpo que dibuja die_body.gdshader; `color` es el tono de las fichas y recibos.
const TABLE := {
	"basic": {"name": "Base", "base": "basic", "body_kind": 0, "color": "fff0c7"},
	"steel": {"name": "Hierro", "base": "steel", "body_kind": 1, "color": "b8c4d4"},
	"copper": {"name": "Cobre", "base": "copper", "body_kind": 2, "color": "e89a5c"},
	"gold": {"name": "Oro", "base": "gold", "body_kind": 5, "color": "f0c850"},
	"wood": {"name": "Madera", "base": "wood", "body_kind": 6, "color": "b97a3c"}}
## Metales: todos los materiales del cuerpo salvo el básico, en orden de catálogo.
const METALS := ["steel", "copper", "gold", "wood"]

static func is_metal(id: String) -> bool:
	return id in METALS

static func base_of(id: String) -> String:
	return String(TABLE.get(id, TABLE.basic).base)

static func display_name(id: String) -> String:
	return String(TABLE.get(id, TABLE.basic).name)

static func body_kind(id: String) -> int:
	return int(TABLE.get(id, TABLE.basic).body_kind)

static func color_hex(id: String) -> String:
	return String(TABLE.get(id, TABLE.basic).color)

## `steel_keeps`: dados de hierro que relanzarlos no les borra lo acumulado (Veleta y Temple, tema 7).
static func after_reroll(dice: Array, rolled_ids: Array, kept_ids: Array, suspended_materials: Array = [], steel_keeps: Array = []) -> void:
	if rolled_ids.is_empty(): return
	for die in dice:
		if die.id in rolled_ids:
			if base_of(die.material) == "steel":
				if die.id not in steel_keeps: die.encounter_effects["steel_points"] = 0.0
			elif base_of(die.material) == "copper" and base_of(die.material) not in suspended_materials:
				die.encounter_effects["copper_multiplier"] = copper_multiplier(die) + COPPER_MULTIPLIER
		elif die.id in kept_ids and base_of(die.material) == "steel" and base_of(die.material) not in suspended_materials:
			die.encounter_effects["steel_points"] = steel_points(die) + STEEL_POINTS

static func steel_points(die: Dictionary) -> float:
	return float(die.encounter_effects.get("steel_points", 0.0)) if base_of(die.material) == "steel" else 0.0

static func copper_multiplier(die: Dictionary) -> float:
	return float(die.encounter_effects.get("copper_multiplier", 0.0)) if base_of(die.material) == "copper" else 0.0

static func inspect(die: Dictionary) -> Dictionary:
	var material: String = die.material
	var base := base_of(material)
	return {
		"id": material, "name": display_name(material), "duration": "encounter",
		"points": steel_points(die), "multiplier_addition": copper_multiplier(die),
		"gain": STEEL_POINTS if base == "steel" else (COPPER_MULTIPLIER if base == "copper" else 0.0),
		"trigger": "kept_on_reroll" if base == "steel" else ("own_reroll" if base == "copper" else ""),
		"applies_to_leftovers": base == "steel",
		"resets_on_own_reroll": base == "steel"
	}

## Madera (22/11/2026): recuerda los números que mostró en las tiradas anteriores de la mano y, cuando forma grupo, suma todos
## esos números como puntos propios. Se guarda en hand_effects (se borra al empezar otra mano), así que no pisa a hierro ni cobre.
static func is_wood(die: Dictionary) -> bool:
	return die.get("material", "") == "wood"

static func wood_points(die: Dictionary) -> float:
	return float(die.get("hand_effects", {}).get("wood_points", 0.0)) if is_wood(die) else 0.0

## Se llama justo antes de relanzar el dado: `previous` es el número que tenía. Desde el tema 7 también lleva la cuenta
## de cuántas veces recordó cada número (`wood_mem_N`) y en total (`wood_count`), para Barrilete y Rayo. Raíz la llama
## además para los dados de madera que se conservan.
static func remember_wood(die: Dictionary, previous: int) -> void:
	if not is_wood(die) or previous <= 0: return
	die.hand_effects["wood_points"] = wood_points(die) + previous
	die.hand_effects["wood_mem_%d" % previous] = int(die.hand_effects.get("wood_mem_%d" % previous, 0)) + 1
	die.hand_effects["wood_count"] = int(die.hand_effects.get("wood_count", 0)) + 1

## Cuántos números recuerda la madera (Barrilete).
static func wood_count(die: Dictionary) -> int:
	return int(die.get("hand_effects", {}).get("wood_count", 0)) if is_wood(die) else 0

## Cuántas veces recuerda la madera el número `value` (Rayo).
static func wood_memory_of(die: Dictionary, value: int) -> int:
	return int(die.get("hand_effects", {}).get("wood_mem_%d" % value, 0)) if is_wood(die) else 0

## Claves de mano de la madera (se conservan juntas con Quebracho y se borran juntas al cambiar el material).
static func wood_keys(die: Dictionary) -> Array:
	return die.get("hand_effects", {}).keys().filter(func(key): return key == "wood_points" or key == "wood_count" or str(key).begins_with("wood_mem_"))
