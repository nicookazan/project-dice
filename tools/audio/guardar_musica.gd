extends SceneTree
## Guarda los bucles que deja exportar_audio.py como recursos comprimidos (QOA) con el bucle exacto.
## Uso (lo llama el exportador): godot --headless --path . --script res://tools/audio/guardar_musica.gd

const SOURCE := "res://test-results/audio-musica/"
const TARGET := "res://assets/audio/musica/"
## Muestras del comienzo repetidas al final (exportar_audio.py): al dar la vuelta, el motor interpola leyendo un
## poco más allá del bucle y sin ellas se oye un chasquido.
const TAIL := 16

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TARGET))
	var failures := 0
	for index in range(8):
		var track := "semilla" if index == 7 else "nivel_%d" % (index + 1)
		var path := ProjectSettings.globalize_path(SOURCE + track + ".wav")
		var plain := AudioStreamWAV.load_from_file(path, {"compress/mode": 0})
		var stream := AudioStreamWAV.load_from_file(path, {"compress/mode": 2})
		if plain == null or stream == null:
			push_error("No se pudo leer " + path)
			failures += 1
			continue
		var frames := plain.data.size() / (4 if plain.stereo else 2) - TAIL
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = frames
		if ResourceSaver.save(stream, TARGET + track + ".res") != OK: failures += 1
		print("%s: %d muestras, formato %d, %.1f MB" % [track, frames, stream.format, stream.data.size() / 1048576.0])
	quit(1 if failures > 0 else 0)
