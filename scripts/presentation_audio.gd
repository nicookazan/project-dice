extends Node
## Sonidos y música del juego (docs/AUDIO.md). Dos canales con volumen propio: juego y música.
## Los archivos son originales y se generan con tools/audio; acá solo se reproducen. No usa el azar de la partida.

signal cued(cue: String)

const CupThrow = preload("res://scripts/cup_throw.gd")
const SFX_PATH := "res://assets/audio/sfx/%s.wav"
const MUSIC_PATH := "res://assets/audio/musica/%s.res"
## Archivos de cada sonido. Si hay varios, se alternan en orden para que no se repita siempre el mismo.
const SOUNDS := {
	"mix": ["mezclar_0", "mezclar_1", "mezclar_2"],
	"throw": ["tirar_0", "tirar_1", "tirar_2"],
	"land": ["mesa_0", "mesa_1", "mesa_2", "mesa_3", "mesa_4"],
	"cup": ["vaso_0", "vaso_1"],
	"score": ["anotar"],
	"score_big": ["anotar_grande"],
	"move": ["agrupar"],
	"buy": ["comprar"],
	"repair": ["reparar"],
	"break": ["resquebrajar"],
	"level": ["nivel"],
	"speak": ["vendedor_0", "vendedor_1", "vendedor_2", "vendedor_3", "vendedor_4"],
}
## Tema de cada ambiente; «semilla» es el del jefe final.
const MUSIC := {"dia": "nivel_1", "tarde": "nivel_2", "noche": "nivel_3", "cierre": "nivel_4", "espacio": "nivel_5", "agujero_negro": "nivel_6", "cielo": "nivel_7", "semilla": "semilla"}
const VOICES := 12
const CROSSFADE := 0.7

var voices: Array[AudioStreamPlayer] = []
var music_players: Array[AudioStreamPlayer] = []
var preferences: Dictionary = {}
var last_cue := ""
## Tema que corresponde a este momento, suene o no.
var track := ""
## Sonidos que faltan de una secuencia sin animación: [{"time": segundos, "cue": nombre}].
var pending: Array = []
var _clock := 0.0
var _next_voice := 0
var _turns: Dictionary = {}
var _active := 0
var _weights := [0.0, 0.0]
var _fade: Tween

func _ready() -> void:
	_protect_master()
	for index in range(VOICES):
		var voice := AudioStreamPlayer.new()
		voice.name = "Juego%d" % index
		add_child(voice)
		voices.append(voice)
	for index in range(2):
		var player := AudioStreamPlayer.new()
		player.name = "Musica%d" % index
		add_child(player)
		music_players.append(player)

## Con varios golpes encima de la música y todo al máximo la suma se pasa: un limitador evita que sature.
static func _protect_master() -> void:
	for index in range(AudioServer.get_bus_effect_count(0)):
		if AudioServer.get_bus_effect(0, index) is AudioEffectHardLimiter: return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)

static func path_of(cue_name: String, variant := 0) -> String:
	return SFX_PATH % SOUNDS[cue_name][variant % SOUNDS[cue_name].size()]

func game_volume() -> float:
	return 0.0 if preferences.get("muted", false) else float(preferences.get("game_volume", 0.0))

func music_volume() -> float:
	return 0.0 if preferences.get("muted", false) else float(preferences.get("music_volume", 0.0))

func _audible() -> bool:
	return DisplayServer.get_name() != "headless"

func configure(values: Dictionary, environment_id: String) -> void:
	preferences = values.duplicate()
	if game_volume() <= 0.0:
		stop_sequence()
		for voice in voices: voice.stop()
	for voice in voices: voice.volume_linear = game_volume()
	track = MUSIC.get(environment_id, MUSIC.dia)
	_update_music()

## Todo callado, por ejemplo al silenciar.
func is_silent() -> bool:
	return voices.all(func(voice): return not voice.playing) and music_players.all(func(player): return not player.playing)

func cue(cue_name: String) -> void:
	if not SOUNDS.has(cue_name): return
	last_cue = cue_name
	var turn: int = _turns.get(cue_name, 0)
	_turns[cue_name] = turn + 1
	cued.emit(cue_name)
	if game_volume() <= 0.0 or not _audible(): return
	var voice := _free_voice()
	voice.stream = load(path_of(cue_name, turn))
	voice.volume_linear = game_volume()
	voice.play()

func _free_voice() -> AudioStreamPlayer:
	for voice in voices:
		if not voice.playing: return voice
	_next_voice = (_next_voice + 1) % voices.size()
	return voices[_next_voice]

## Tirada sin animación: los dados ya están en la mesa, así que solo se oye cómo la tocan.
func throw_without_animation(count: int) -> void:
	var first := CupThrow.landed_frame(0)
	var items: Array = []
	for order in range(count): items.append({"time": (CupThrow.landed_frame(order) - first) * CupThrow.FRAME_SECONDS, "cue": "land"})
	play_sequence(items)

## «Probar sonidos» de Opciones: una tirada entera de cinco dados con sus tiempos.
func preview_throw() -> void:
	var items: Array = []
	for entry in CupThrow.sound_cues(5): items.append({"time": entry[0] * CupThrow.FRAME_SECONDS, "cue": entry[1]})
	play_sequence(items)

func play_sequence(items: Array) -> void:
	pending = items.duplicate()
	_clock = 0.0
	_advance(0.0)

func stop_sequence() -> void:
	pending.clear()

func _process(delta: float) -> void:
	_advance(delta)

func _advance(delta: float) -> void:
	_clock += delta
	while not pending.is_empty() and pending[0].time <= _clock:
		cue(pending.pop_front().cue)

## Cambia de tema con un fundido y sigue en el mismo punto del compás: todos tienen la misma forma.
func _update_music() -> void:
	if music_volume() <= 0.0 or not _audible():
		if _fade != null: _fade.kill()
		for index in range(2):
			music_players[index].stop()
			_weights[index] = 0.0
		return
	var current := music_players[_active]
	if current.playing and current.get_meta("track", "") == track:
		_apply_music_volume()
		return
	var stream: AudioStream = load(MUSIC_PATH % track)
	var from := 0.0
	if current.playing: from = fposmod(current.get_playback_position() / current.stream.get_length(), 1.0) * stream.get_length()
	if _fade != null: _fade.kill()
	_active = 1 - _active
	var next := music_players[_active]
	next.stop()
	next.stream = stream
	next.set_meta("track", track)
	_weights[_active] = 0.0
	_apply_music_volume()
	next.play(from)
	var old := _active ^ 1
	var old_weight: float = _weights[old]
	_fade = create_tween()
	_fade.tween_method(func(t: float):
		_weights[_active] = t
		_weights[old] = old_weight * (1.0 - t)
		_apply_music_volume(), 0.0, 1.0, CROSSFADE)
	_fade.tween_callback(music_players[old].stop)

func _apply_music_volume() -> void:
	for index in range(2): music_players[index].volume_linear = music_volume() * float(_weights[index])
