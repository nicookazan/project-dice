extends RefCounted
## Preferences are independent of the run/save format and never use gameplay RNG.
const VERSION = 2
const DEFAULTS = {"muted": false, "game_volume": 0.80, "music_volume": 0.40, "speed": 1, "reduced_motion": false, "reduced_flashes": true, "high_contrast": false, "drag_groups": false, "plays_list": true, "last_profile": 0, "fullscreen": true, "last_cups": {}}
var path: String
var last_error := ""

func _init(file_path := "user://preferences.cfg") -> void:
	path = ProjectSettings.globalize_path(file_path)

static func valid(data: Variant) -> bool:
	if not data is Dictionary or data.size() != DEFAULTS.size(): return false
	for key in DEFAULTS:
		if not data.has(key): return false
		if DEFAULTS[key] is bool and not data[key] is bool: return false
	for key in ["game_volume", "music_volume"]:
		if not (data[key] is float or data[key] is int) or not is_finite(float(data[key])) or data[key] < 0 or data[key] > 1: return false
	# last_cups (vasos, 01/12/2026): último vaso elegido en cada partida guardada, {"1".."3": id}. El id se revisa al
	# usarlo (si no existe o está bloqueado se elige el de cuero), así que acá solo se exige la forma.
	if not data.last_cups is Dictionary: return false
	for slot in data.last_cups:
		if not slot in ["1", "2", "3"] or not data.last_cups[slot] is String: return false
	# last_profile: última partida guardada usada (0 = ninguna todavía, 1–3 = ranura).
	return data.speed is int and data.speed in [0, 1, 2] and data.last_profile is int and data.last_profile >= 0 and data.last_profile <= 3

func load_values() -> Dictionary:
	var config := ConfigFile.new()
	if not FileAccess.file_exists(path): return DEFAULTS.duplicate()
	var version: Variant = config.get_value("presentation", "version", 0) if config.load(path) == OK else 0
	if not version is int or version < 1 or version > VERSION:
		last_error = "No se pudieron leer las preferencias; se conservó el archivo y se usan valores iniciales."
		return DEFAULTS.duplicate()
	var data = config.get_value("presentation", "values", {})
	if data is Dictionary and version == 1 and data.has("dice_volume"): data = _two_channels(data)
	if data is Dictionary and not data.has("drag_groups"): data["drag_groups"] = false
	if data is Dictionary and not data.has("plays_list"): data["plays_list"] = true
	if data is Dictionary and not data.has("last_profile"): data["last_profile"] = 0
	# Pantalla completa (30/11): arranca encendida también para quien ya tenía preferencias guardadas.
	if data is Dictionary and not data.has("fullscreen"): data["fullscreen"] = true
	if data is Dictionary and not data.has("last_cups"): data["last_cups"] = {}
	if not valid(data):
		last_error = "Preferencias inválidas; se conserva el archivo hasta elegir opciones nuevas."
		return DEFAULTS.duplicate()
	last_error = ""
	return data.duplicate()

## Versión 1: cuatro volúmenes (dados, club, ambiente, efectos). Pasan a «juego» (el mayor de dados y efectos) y
## «música», que queda en silencio solo si el club y el ambiente estaban los dos en cero. El resto no cambia y el
## archivo se reescribe recién al elegir opciones nuevas. Un volumen inválido deja el archivo como inválido.
static func _two_channels(data: Dictionary) -> Variant:
	var values := data.duplicate()
	var old := {}
	for key in ["dice_volume", "club_volume", "ambient_volume", "effects_volume"]:
		var value: Variant = values.get(key)
		if not (value is float or value is int) or not is_finite(float(value)) or value < 0 or value > 1: return null
		old[key] = float(value)
		values.erase(key)
	values["game_volume"] = maxf(old.dice_volume, old.effects_volume)
	values["music_volume"] = 0.0 if old.club_volume == 0 and old.ambient_volume == 0 else DEFAULTS.music_volume
	return values

func save_values(data: Dictionary) -> bool:
	if not valid(data): return false
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		last_error = "No se pudieron guardar las opciones; siguen aplicadas durante esta sesión."
		return false
	var config := ConfigFile.new()
	config.set_value("presentation", "version", VERSION)
	config.set_value("presentation", "values", data)
	if config.save(path + ".tmp") != OK or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		last_error = "No se pudieron guardar las opciones; siguen aplicadas durante esta sesión."
		return false
	last_error = ""
	return true
