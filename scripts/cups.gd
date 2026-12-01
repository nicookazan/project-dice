extends RefCounted
## Vasos (tema 5, 01/12/2026; contrato en docs/VASOS.md). Un vaso se elige antes de empezar la jugada de campaña y solo
## cambia cómo arrancan los cinco dados; el resto de las reglas es igual. Cada vaso se desbloquea venciendo a La Semilla
## con el anterior de la cadena (el logro `seed_<id>` de Achievements); no hay claves nuevas en la partida guardada.
##
## `start`: regla de arranque declarativa.
## - "fixed": campos que reciben los cinco dados (la Bobina: electricidad).
## - "kinds": tipos de mejora que se sortean; cada dado recibe UNA sola mejora: primero el tipo (con igual chance entre
##   los de la lista) y después la mejora puntual, sacada sin reponer de una bolsa con cada opción MAX_REPEATS veces.
##   Así, como mucho dos dados reciben la misma mejora (decisión 5.11).
## `components_shop` falso (los cuatro vasos que arrancan con mejoras, 01/12/2026): la sección de componentes de la
## tienda queda cerrada toda la jugada y los jefes no dan gema de recompensa.
## El sorteo usa un generador propio, sembrado con la semilla de la jugada y el id del vaso: con el vaso actual la
## jugada sale idéntica a la de antes y la tienda y los jefes no cambian por elegir otro vaso.

const MAX_REPEATS := 2
const ART := "res://assets/art/pixel-v3/vasos/"
const ELEMENTS := ["fire", "water", "electricity", "earth", "wind"]
const MATERIALS := ["steel", "copper", "gold", "wood"]
const GEMS := ["emerald", "ruby", "sapphire", "diamond"]
const KIND_FIELDS := {"element": "element", "material": "material", "gem": "shell"}

## Orden de la cadena de desbloqueo (decisión 5.12) y de la pantalla «Elegí un vaso».
const ORDER := ["classic", "materials", "mixed", "elements", "electrician"]

## `art`: hoja (cuadros de 72×94 en grilla de `cols` columnas, a `fps`), lo que se ve con «Reducir destellos» y la
## pared delantera. Los cuatro nuevos salen de tools/art/make_vasos_v1.py.
const DATA := {
	"classic": {"name": "Cuero", "short": "el vaso de cuero", "text": "El vaso de siempre: los dados arrancan sin mejoras.",
		"unlocked_by": "", "start": {},
		"art": {"sheet": "res://assets/art/pixel-v3/vaso-v3.png", "frames": 1, "cols": 1, "fps": 10,
			"calm": "res://assets/art/pixel-v3/vaso-v3.png", "calm_frames": 1, "calm_cols": 1,
			"front": "res://assets/art/pixel-v3/vaso-frente-v3.png", "front_calm": "res://assets/art/pixel-v3/vaso-frente-v3.png"}},
	"materials": {"name": "Barril", "short": "el Barril", "text": "Cada dado arranca con un material al azar: hierro, cobre, oro o madera.",
		"unlocked_by": "seed_classic", "components_shop": false, "start": {"kinds": [{"kind": "material", "options": MATERIALS}]},
		"art": {"sheet": ART + "vaso-materials-v1.png", "frames": 1, "cols": 1, "fps": 10,
			"calm": ART + "vaso-materials-calmo-v1.png", "calm_frames": 1, "calm_cols": 1,
			"front": ART + "vaso-materials-frente-v1.png", "front_calm": ART + "vaso-materials-frente-calmo-v1.png"}},
	"mixed": {"name": "Remendado", "short": "el Remendado", "text": "Cada dado arranca con una sola mejora al azar: una gema, un material o un elemento.",
		"unlocked_by": "seed_materials", "components_shop": false, "start": {"kinds": [{"kind": "gem", "options": GEMS}, {"kind": "material", "options": MATERIALS}, {"kind": "element", "options": ELEMENTS}]},
		"art": {"sheet": ART + "vaso-mixed-v1.png", "frames": 24, "cols": 12, "fps": 10,
			"calm": ART + "vaso-mixed-calmo-v1.png", "calm_frames": 1, "calm_cols": 1,
			"front": ART + "vaso-mixed-frente-v1.png", "front_calm": ART + "vaso-mixed-frente-calmo-v1.png"}},
	"elements": {"name": "Brasas", "short": "las Brasas", "text": "Cada dado arranca con un elemento al azar.",
		"unlocked_by": "seed_mixed", "components_shop": false, "start": {"kinds": [{"kind": "element", "options": ELEMENTS}]},
		"art": {"sheet": ART + "vaso-elements-v1.png", "frames": 150, "cols": 15, "fps": 10,
			"calm": ART + "vaso-elements-calmo-v1.png", "calm_frames": 50, "calm_cols": 10, "calm_fps": 10.0 / 3.0,
			"front": ART + "vaso-elements-frente-v1.png", "front_calm": ART + "vaso-elements-frente-calmo-v1.png"}},
	"electrician": {"name": "Bobina", "short": "la Bobina", "text": "Los cinco dados arrancan con electricidad y cada uno con un metal al azar: hierro, cobre u oro.",
		"unlocked_by": "seed_elements", "components_shop": false, "start": {"fixed": {"element": "electricity"}, "kinds": [{"kind": "material", "options": ["steel", "copper", "gold"]}]},
		"art": {"sheet": ART + "vaso-electrician-v1.png", "frames": 12, "cols": 12, "fps": 10,
			"calm": ART + "vaso-electrician-calmo-v1.png", "calm_frames": 1, "calm_cols": 1,
			"front": ART + "vaso-electrician-frente-v1.png", "front_calm": ART + "vaso-electrician-frente-calmo-v1.png"}}}

const FRAME := Vector2(72, 94)

static func exists(id: String) -> bool:
	return DATA.has(id)

static func name_of(id: String) -> String:
	return DATA.get(id, DATA.classic).name

static func text_of(id: String) -> String:
	return DATA.get(id, DATA.classic).text

## La tienda vende componentes y los jefes dan gema (solo con el vaso de cuero).
static func components_shop(id: String) -> bool:
	return bool(DATA.get(id, DATA.classic).get("components_shop", true))

static func short_of(id: String) -> String:
	return DATA.get(id, DATA.classic).short

## El logro que desbloquea el vaso ("" para el actual).
static func unlocker_of(id: String) -> String:
	return DATA.get(id, {}).get("unlocked_by", "")

## El vaso que desbloquea un logro ("" si ninguno).
static func unlocked_by_achievement(achievement: String) -> String:
	for id in ORDER:
		if DATA[id].unlocked_by != "" and DATA[id].unlocked_by == achievement: return id
	return ""

## El vaso anterior de la cadena (con el que hay que vencer a La Semilla), "" para el actual.
static func previous_of(id: String) -> String:
	var index := ORDER.find(id)
	return ORDER[index - 1] if index > 0 else ""

## Datos de la partida guardada (ProfileStore): logros y «Desbloquear todo».
static func is_unlocked(id: String, profile: Dictionary) -> bool:
	if not DATA.has(id): return false
	if bool(profile.get("unlock_all", false)): return true
	var by: String = DATA[id].unlocked_by
	return by == "" or by in profile.get("achievements", [])

static func available(profile: Dictionary) -> Array:
	return ORDER.filter(func(id): return is_unlocked(id, profile))

## Condición para la ficha del vaso bloqueado.
static func unlock_hint(id: String) -> String:
	var before := previous_of(id)
	return "" if before == "" else "Vencé a La Semilla con %s." % short_of(before)

## Generador del arranque: propio del vaso, sembrado con la semilla de la jugada.
static func start_rng(run_seed: int, id: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("cup:%s:%d" % [id, run_seed])
	return rng

## Aplica la regla de arranque del vaso `id` sobre los dados recién creados. Devuelve los mismos dados (cambiados).
static func apply_start(dice: Array, id: String, run_seed: int) -> Array:
	var start: Dictionary = DATA.get(id, DATA.classic).start
	if start.is_empty(): return dice
	var rng := start_rng(run_seed, id)
	var bags := {}
	var kinds: Array = start.get("kinds", [])
	for entry in kinds:
		var bag: Array = []
		for option in entry.options:
			for _n in range(MAX_REPEATS): bag.append(option)
		bags[entry.kind] = bag
	for die in dice:
		for field in start.get("fixed", {}): die[field] = start.fixed[field]
		if kinds.is_empty(): continue
		var entry: Dictionary = kinds[rng.randi_range(0, kinds.size() - 1)]
		var bag: Array = bags[entry.kind]
		var pick: String = bag[rng.randi_range(0, bag.size() - 1)]
		bag.erase(pick)
		die[KIND_FIELDS[entry.kind]] = pick
	return dice

# ---------------------------------------------------------------- arte

static var _textures := {}

static func _texture(path: String) -> Texture2D:
	if not _textures.has(path): _textures[path] = load(path)
	return _textures[path]

## Cuadro del vaso a los `seconds` segundos (reloj de presentación, nunca el azar de la jugada).
## `animated` falso: el primer cuadro (movimiento reducido). `calm`: la versión de «Reducir destellos».
## Devuelve {"texture", "region"} para draw_texture_rect_region.
static func frame(id: String, seconds: float, animated := true, calm := false, front := false) -> Dictionary:
	var art: Dictionary = DATA.get(id, DATA.classic).art
	var path: String = art.calm if calm else art.sheet
	if front: path = art.front_calm if calm else art.front
	var count: int = art.calm_frames if calm else art.frames
	var cols: int = art.calm_cols if calm else art.cols
	var fps: float = art.get("calm_fps", art.fps) if calm else art.fps
	var index := int(floor(seconds * fps)) % count if animated and count > 1 else 0
	return {"texture": _texture(path), "region": Rect2(Vector2(index % cols, index / cols) * FRAME, FRAME)}

## Pared delantera en el mismo cuadro que el vaso (misma grilla que su hoja): tapa a los dados que entran o se sacuden.
static func front_frame(id: String, seconds: float, animated := true, calm := false) -> Dictionary:
	return frame(id, seconds, animated, calm, true)

static func animated(id: String) -> bool:
	return int(DATA.get(id, DATA.classic).art.frames) > 1
