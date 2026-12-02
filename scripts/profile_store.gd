extends RefCounted
## Partidas guardadas: tres ranuras de metaprogreso (docs/PARTIDAS-GUARDADAS.md). Guardan estadísticas, logros, jefes
## vencidos y monedas desbloqueadas; nunca una jugada en curso. Un archivo inválido jamás se sobrescribe.
## Versión 2 (tema 4, 30/11/2026): `bosses_defeated`, `unseen` y `unlock_all`. Un archivo de la versión 1 se lee y se
## convierte (conserva estadísticas y el logro del tutorial; arranca con el set básico) y se reescribe en v2 al guardar.
const Achievements = preload("res://scripts/achievements.gd")
const Coins = preload("res://scripts/coins.gd")
const Synergies = preload("res://scripts/synergies.gd")
const FORMAT := "dios-no-juega-partida-guardada"
const VERSION := 2
const KEYS_V1 := ["plays", "wins", "best_level", "achievements", "unlocked_coins"]
const SLOTS := 3
const KEYS := ["plays", "wins", "best_level", "achievements", "unlocked_coins", "bosses_defeated", "unseen", "unlock_all"]
## Opcional (no cambia la versión): ya se vio entero el final de La Semilla, así que se puede omitir la animación.
const SEED_FINALE_KEY := "seed_finale_seen"
## Opcional (tema 7, 01/12/2026, no cambia la versión): sinergias activadas alguna vez, para sus logros y Colecciones.
const SYNERGIES_KEY := "synergies_seen"
## Opcional (tema 2, 01/12/2026, no cambia la versión): récords de después de La Semilla, {"best_hand", "total", "level"}.
const ENDLESS_KEY := "endless_records"
const ENDLESS_FIELDS := ["best_hand", "total", "level"]
const ENDLESS_MAX := 1000000000000000
## Opcionales (tema 8, 02/12/2026, no cambian la versión): veces que se anotó cada grupo (`{"Par": n, …}`) y veces que
## la calavera salvó un encuentro, sumando partidas.
const USES_KEY := "category_uses"
const SKULL_KEY := "skull_saves"
const COUNT_MAX := 100000000
var directory: String
var fail_at := "" # Inyección de fallos, solo para pruebas.

func _init(dir: String = "user://partidas") -> void:
	directory = ProjectSettings.globalize_path(dir)

static func empty_data() -> Dictionary:
	return {"plays": 0, "wins": 0, "best_level": 0, "achievements": [], "unlocked_coins": [], "bosses_defeated": [], "unseen": [], "unlock_all": false}

static func valid_data(data: Variant) -> bool:
	if not data is Dictionary: return false
	var optional := 0
	for key in [SEED_FINALE_KEY, SYNERGIES_KEY, ENDLESS_KEY, USES_KEY, SKULL_KEY]: optional += 1 if data.has(key) else 0
	if data.has(USES_KEY):
		var uses = data[USES_KEY]
		if not uses is Dictionary: return false
		for key in uses:
			if not key in preload("res://scripts/boss_rules.gd").CATEGORIES or not uses[key] is int or uses[key] < 0 or uses[key] > COUNT_MAX: return false
	if data.has(SKULL_KEY) and (not data[SKULL_KEY] is int or data[SKULL_KEY] < 0 or data[SKULL_KEY] > COUNT_MAX): return false
	if data.size() != KEYS.size() + optional or (data.has(SEED_FINALE_KEY) and not data[SEED_FINALE_KEY] is bool): return false
	if data.has(ENDLESS_KEY):
		var records = data[ENDLESS_KEY]
		if not records is Dictionary or records.size() != ENDLESS_FIELDS.size(): return false
		for key in ENDLESS_FIELDS:
			if not records.get(key) is int or records[key] < 0 or records[key] > ENDLESS_MAX: return false
	if data.has(SYNERGIES_KEY):
		if not data[SYNERGIES_KEY] is Array: return false
		var known: Array = []
		for id in data[SYNERGIES_KEY]:
			if not id is String or id in known or not Synergies.defined(id): return false
			known.append(id)
	for key in KEYS:
		if not data.has(key): return false
	for key in ["plays", "wins", "best_level"]:
		if not data[key] is int or data[key] < 0 or data[key] > 1000000: return false
	if data.wins > data.plays or data.best_level > 7: return false
	if not data.unlock_all is bool: return false
	for key in ["achievements", "unlocked_coins", "bosses_defeated", "unseen"]:
		if not data[key] is Array: return false
		var seen: Array = []
		for id in data[key]:
			if not id is String or id in seen: return false
			seen.append(id)
	if not data.achievements.all(func(id): return Achievements.defined(id)): return false
	if not data.unseen.all(func(id): return id in data.achievements): return false
	var bosses := Achievements.all_boss_ids()
	if not data.bosses_defeated.all(func(id): return id in bosses): return false
	return data.unlocked_coins.all(func(id): return Coins.locked(id))

## Lo que desbloquea una partida: todo lo bloqueado si se eligió «Desbloquear todo»; si no, lo de sus logros.
static func unlocked_of(data: Dictionary) -> Array:
	return Coins.LOCKED.duplicate() if data.get("unlock_all", false) else Achievements.unlocked_coins(data.achievements)

## Convierte los datos de la versión 1: conserva jugadas, victorias, nivel más alto, el final visto y los logros que
## siguen existiendo (el del tutorial); arranca con el set básico (legendarias e icónicas bloqueadas, sin jefes vencidos).
static func migrate_v1(old: Dictionary) -> Variant:
	var optional := 1 if old.has(SEED_FINALE_KEY) else 0
	if old.size() != KEYS_V1.size() + optional: return null
	for key in KEYS_V1:
		if not old.has(key): return null
	if not old.achievements is Array: return null
	var data := empty_data()
	for key in ["plays", "wins", "best_level"]: data[key] = old[key]
	if optional == 1: data[SEED_FINALE_KEY] = old[SEED_FINALE_KEY]
	for id in old.achievements:
		if id is String and Achievements.defined(id) and id not in data.achievements: data.achievements.append(id)
	data.unlocked_coins = unlocked_of(data)
	return data

func path_of(slot: int) -> String:
	return directory.path_join("partida-guardada-%d.json" % slot)

static func valid_slot(slot: int) -> bool:
	return slot >= 1 and slot <= SLOTS

func error(code: String, message: String) -> Dictionary:
	return {"ok": false, "code": code, "message": message}

func encode(data: Dictionary) -> String:
	var body := JSON.stringify(data, "", true)
	return JSON.stringify({"format": FORMAT, "version": VERSION, "sha256": body.sha256_text(), "data": body})

## Lee una ranura: {"ok": true, "exists": false} si no hay archivo; {"ok": true, "exists": true, "data"} si es válido;
## {"ok": false, "code"} si está dañado (el archivo se conserva sin cambios).
func read(slot: int) -> Dictionary:
	if not valid_slot(slot): return error("slot", "Ranura inexistente.")
	var file_path := path_of(slot)
	if not FileAccess.file_exists(file_path): return {"ok": true, "exists": false, "data": empty_data()}
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null or file.get_length() > 100000: return error("read", "No se pudo leer el progreso guardado.")
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary: return error("invalid", "El progreso guardado está dañado. Se conserva el archivo.")
	var envelope: Dictionary = parser.data
	if envelope.get("format") != FORMAT: return error("invalid", "Formato desconocido. Se conserva el archivo.")
	var version = envelope.get("version")
	if version != VERSION and version != 1: return error("version", "El progreso guardado es de otra versión. Se conserva el archivo.")
	if not envelope.get("data") is String or not envelope.get("sha256") is String or envelope.data.sha256_text() != envelope.sha256: return error("checksum", "El progreso guardado está dañado. Se conserva el archivo.")
	var body := JSON.new()
	if body.parse(envelope.data) != OK or not body.data is Dictionary: return error("invalid", "El progreso guardado está dañado. Se conserva el archivo.")
	var data: Dictionary = {}
	for key in body.data:
		var value = body.data[key]
		# JSON devuelve números como float: los contadores vuelven a ser enteros.
		data[key] = int(value) if value is float and key in ["plays", "wins", "best_level"] and value == floor(value) else value
		if key == SKULL_KEY and value is float and value == floor(value): data[key] = int(value)
		if key == USES_KEY and value is Dictionary:
			var uses: Dictionary = {}
			for field in value: uses[field] = int(value[field]) if value[field] is float and value[field] == floor(value[field]) else value[field]
			data[key] = uses
		if key == ENDLESS_KEY and value is Dictionary:
			var records: Dictionary = {}
			for field in value: records[field] = int(value[field]) if value[field] is float and value[field] == floor(value[field]) else value[field]
			data[key] = records
	if version == 1:
		var migrated = migrate_v1(data)
		if migrated == null: return error("state", "El progreso guardado tiene datos inválidos. Se conserva el archivo.")
		data = migrated
	if not valid_data(data): return error("state", "El progreso guardado tiene datos inválidos. Se conserva el archivo.")
	return {"ok": true, "exists": true, "data": data, "migrated": version == 1}

func slots() -> Array:
	var result: Array = []
	for slot in range(1, SLOTS + 1):
		var found := read(slot)
		found["slot"] = slot
		result.append(found)
	return result

func _write(slot: int, data: Dictionary) -> Dictionary:
	if not valid_data(data): return error("state", "Datos de progreso inválidos.")
	if fail_at == "before_write": return error("write", "No se pudo escribir el progreso guardado.")
	if DirAccess.make_dir_recursive_absolute(directory) != OK: return error("write", "No se pudo crear la carpeta del progreso.")
	var file_path := path_of(slot)
	var temp := file_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return error("write", "No se pudo escribir el progreso guardado.")
	file.store_string(encode(data))
	file.flush()
	file.close()
	if fail_at == "after_temp": return error("write", "Escritura interrumpida; el progreso anterior se conserva.")
	if DirAccess.rename_absolute(temp, file_path) != OK: return error("publish", "No se pudo publicar el progreso guardado.")
	return {"ok": true, "data": data}

## Crea una partida vacía. No pisa un archivo existente: si hay uno (válido o no), falla.
func create(slot: int) -> Dictionary:
	if not valid_slot(slot): return error("slot", "Ranura inexistente.")
	if FileAccess.file_exists(path_of(slot)): return error("exists", "Esa ranura ya tiene un progreso guardado.")
	return _write(slot, empty_data())

## Primera ranura libre (1–3) o 0 si están todas ocupadas.
func first_free() -> int:
	for slot in range(1, SLOTS + 1):
		if not FileAccess.file_exists(path_of(slot)): return slot
	return 0

## Borra una ranura (la interfaz pide dos confirmaciones antes).
func delete(slot: int) -> Dictionary:
	if not valid_slot(slot): return error("slot", "Ranura inexistente.")
	var file_path := path_of(slot)
	if not FileAccess.file_exists(file_path): return {"ok": true}
	if DirAccess.remove_absolute(file_path) != OK: return error("delete", "No se pudo borrar el progreso guardado.")
	return {"ok": true}

## Registra una jugada terminada. `run`: {"won": bool, "level": int (1–7, nivel alcanzado), "tutorial": bool, "debug": bool}.
## La jugada debug no escribe nada; el tutorial terminado no suma jugadas: da el logro (y sus monedas).
## Si la ranura no existe se crea; si está dañada, no se toca.
func record_run(slot: int, run: Dictionary) -> Dictionary:
	if not valid_slot(slot): return error("slot", "Ranura inexistente.")
	if run.get("debug", false): return {"ok": true, "skipped": true}
	var found := read(slot)
	if not found.ok: return found
	var data: Dictionary = found.data.duplicate(true)
	if not run.get("tutorial", false):
		data.plays += 1
		if run.get("won", false): data.wins += 1
		data.best_level = maxi(data.best_level, clampi(int(run.get("level", 0)), 0, 7))
	# El tutorial anuncia su logro en su propia ventana: no se repite en el aviso del menú.
	# Solo se completa ganándole al vendedor: perder el tutorial no da nada. `added` dice si el logro es nuevo (si ya estaba, no se anuncia).
	var tutorial_added := _add_achievements(data, ["tutorial_completed"] if run.get("tutorial", false) and run.get("won", false) else [], false)
	# Perder 10 partidas (tema 8) se mira con los datos que acaban de cambiar.
	_add_achievements(data, Achievements.earned_by_profile(data))
	var written := _write(slot, data)
	if written.ok: written["added"] = tutorial_added
	return written

## Suma logros nuevos (los que no tenía) a `data`, los deja para el aviso del menú y recalcula lo desbloqueado.
## Devuelve los ids que entraron. Una partida con «Desbloquear todo» no suma logros.
static func _add_achievements(data: Dictionary, ids: Array, notify := true) -> Array:
	var added: Array = []
	if not data.unlock_all:
		for id in ids:
			if Achievements.defined(id) and id not in data.achievements:
				data.achievements.append(id)
				added.append(id)
	for id in added:
		if notify and id not in data.unseen: data.unseen.append(id)
	data.unlocked_coins = unlocked_of(data)
	return added

## Registra hechos de una jugada en curso (ver Game.progress_facts) en el momento en que pasan: jefes vencidos y logros.
## `facts`: [{"kind": "level"|"boss"|"seed"|"hand", ...}]. Devuelve {"ok", "added": [ids]}. Si nada cambia no escribe.
## Una partida con «Desbloquear todo» no suma nada.
func record_progress(slot: int, facts: Array) -> Dictionary:
	if not valid_slot(slot): return error("slot", "Ranura inexistente.")
	var found := read(slot)
	if not found.ok: return found
	var data: Dictionary = found.data.duplicate(true)
	# Récords, grupos anotados y salvadas: son estadísticas, se guardan también con «Desbloquear todo».
	var records_changed := false
	for fact in facts:
		if not fact is Dictionary: continue
		if fact.get("kind") == "endless": records_changed = _merge_records(data, fact) or records_changed
		if fact.get("kind") == "hand" and str(fact.get("category", "")) in preload("res://scripts/boss_rules.gd").CATEGORIES:
			if not data.has(USES_KEY): data[USES_KEY] = {}
			data[USES_KEY][fact.category] = mini(int(data[USES_KEY].get(fact.category, 0)) + 1, COUNT_MAX)
			records_changed = true
		if fact.get("kind") == "skull":
			data[SKULL_KEY] = mini(int(data.get(SKULL_KEY, 0)) + 1, COUNT_MAX)
			records_changed = true
	if data.unlock_all:
		if records_changed:
			var saved := _write(slot, data)
			if not saved.ok: return saved
		return {"ok": true, "added": []}
	var earned: Array = []
	var changed := records_changed
	for fact in facts:
		if not fact is Dictionary: continue
		if fact.get("kind") == "boss" and fact.get("id", "") in Achievements.all_boss_ids() and fact.id not in data.bosses_defeated:
			data.bosses_defeated.append(fact.id)
			changed = true
		for synergy in fact.get("synergies", []):
			if not Synergies.defined(str(synergy)): continue
			if not data.has(SYNERGIES_KEY): data[SYNERGIES_KEY] = []
			if synergy not in data[SYNERGIES_KEY]:
				data[SYNERGIES_KEY].append(synergy)
				changed = true
		for id in Achievements.earned_by(fact, data.bosses_defeated, data.get(SYNERGIES_KEY, [])):
			if id not in earned: earned.append(id)
	for id in Achievements.earned_by_profile(data):
		if id not in earned: earned.append(id)
	var added := _add_achievements(data, earned)
	if added.is_empty() and not changed and not found.get("migrated", false): return {"ok": true, "added": []}
	var written := _write(slot, data)
	if not written.ok: return written
	return {"ok": true, "added": added, "data": data}

## «Desbloquear todo» (irreversible, por partida guardada): todo lo bloqueado entra al pozo de la tienda y la partida
## deja de sumar logros y jefes vencidos. Solo se vuelve atrás borrando la partida.
func unlock_everything(slot: int) -> Dictionary:
	if not valid_slot(slot): return error("slot", "Ranura inexistente.")
	var found := read(slot)
	if not found.ok: return found
	var data: Dictionary = found.data.duplicate(true) if found.exists else empty_data()
	data.unlock_all = true
	data.unseen = []
	data.unlocked_coins = unlocked_of(data)
	return _write(slot, data)

## Vacía el aviso del menú inicial (ya se mostró lo desbloqueado).
func mark_seen(slot: int) -> Dictionary:
	if not valid_slot(slot): return error("slot", "Ranura inexistente.")
	var found := read(slot)
	if not found.ok or not found.exists: return found
	if found.data.unseen.is_empty() and not found.get("migrated", false): return {"ok": true, "data": found.data}
	var data: Dictionary = found.data.duplicate(true)
	data.unseen = []
	return _write(slot, data)

## Marca que ya se vio entero el final de La Semilla. Si la ranura está dañada no se toca.
func mark_seed_finale_seen(slot: int) -> Dictionary:
	if not valid_slot(slot): return error("slot", "Ranura inexistente.")
	var found := read(slot)
	if not found.ok: return found
	var data: Dictionary = found.data.duplicate(true)
	if data.get(SEED_FINALE_KEY, false): return {"ok": true, "data": data}
	data[SEED_FINALE_KEY] = true
	return _write(slot, data)

## Récords de después de La Semilla (ceros si todavía no hay).
static func endless_records(data: Dictionary) -> Dictionary:
	var records: Dictionary = data.get(ENDLESS_KEY, {})
	var result: Dictionary = {}
	for key in ENDLESS_FIELDS: result[key] = int(records.get(key, 0))
	return result

## Sube en `data` los récords que mejora el hecho `fact` ({"kind": "endless", "best_hand", "total", "level"}).
static func _merge_records(data: Dictionary, fact: Dictionary) -> bool:
	var records := endless_records(data)
	var changed := not data.has(ENDLESS_KEY)
	for key in ENDLESS_FIELDS:
		var value: int = clampi(int(fact.get(key, 0)), 0, ENDLESS_MAX)
		if value > records[key]:
			records[key] = value
			changed = true
	if changed: data[ENDLESS_KEY] = records
	return changed

## Resumen en texto de una ranura para la interfaz.
static func summary(data: Dictionary) -> String:
	var unlocked := "todo desbloqueado" if data.get("unlock_all", false) else "%d / %d desbloqueadas" % [Coins.catalog().size() - Coins.LOCKED.size() + data.unlocked_coins.size(), Coins.catalog().size()]
	return "Partidas: %d · Ganadas: %d · Nivel más alto: %s\nLogros: %d / %d · Jefes vencidos: %d / %d\nMedallas y monedas: %s" % [
		data.plays, data.wins, str(data.best_level) if data.best_level > 0 else "—", data.achievements.size(), Achievements.DATA.size(),
		data.bosses_defeated.size(), Achievements.all_boss_ids().size(), unlocked]
