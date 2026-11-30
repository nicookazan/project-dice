extends RefCounted
const Preferences = preload("res://scripts/presentation_preferences.gd")
const Presentation = preload("res://scripts/presentation_state.gd")
const Audio = preload("res://scripts/presentation_audio.gd")
const CupThrow = preload("res://scripts/cup_throw.gd")
const Game = preload("res://scripts/game.gd")
const Campaign = preload("res://scripts/campaign.gd")
const CampaignTests = preload("res://tests/campaign_tests.gd")
const Flow = preload("res://tests/level_flow_tests.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
const RepairTests = preload("res://tests/repair_tests.gd")
const PurchaseTests = preload("res://tests/purchase_tests.gd")
const BreakageGame = preload("res://tests/support/breakage_game.gd")

static func run(scene, check: Callable) -> Dictionary:
	scene.profiles_enabled = false
	scene.preferences_enabled = true
	scene.preference_store = Preferences.new("res://test-results/preferences/" + str(Time.get_ticks_usec()) + "/options.cfg")
	var service = scene.preference_store
	check.call(service.load_values() == Preferences.DEFAULTS, "Presentation: missing preferences uses defaults independently of run")
	var saved := Preferences.DEFAULTS.duplicate()
	saved.muted = true
	saved.game_volume = 0.37
	saved.speed = 2
	saved.reduced_motion = true
	saved.drag_groups = true
	check.call(service.save_values(saved) and Preferences.new(service.path).load_values() == saved, "Presentation: preferences round-trip in separate versioned file")
	var legacy_values := saved.duplicate()
	for key in ["drag_groups", "game_volume", "music_volume"]: legacy_values.erase(key)
	legacy_values.merge({"dice_volume": 0.30, "club_volume": 0.20, "ambient_volume": 0.0, "effects_volume": 0.55})
	var legacy_config := ConfigFile.new()
	legacy_config.set_value("presentation", "version", 1)
	legacy_config.set_value("presentation", "values", legacy_values)
	legacy_config.save(service.path)
	var legacy_text := FileAccess.get_file_as_string(service.path)
	var migrated: Dictionary = service.load_values()
	check.call(not migrated.drag_groups and migrated.speed == 2 and migrated.muted and service.last_error.is_empty(), "Presentation: old options keep display settings and gain new ones")
	check.call(migrated.game_volume == 0.55 and migrated.music_volume == Preferences.DEFAULTS.music_volume and not migrated.has("dice_volume") and FileAccess.get_file_as_string(service.path) == legacy_text, "Presentation: four old volumes become game and music without rewriting the file")
	legacy_values.club_volume = 0.0
	legacy_config.set_value("presentation", "values", legacy_values)
	legacy_config.save(service.path)
	check.call(service.load_values().music_volume == 0.0, "Presentation: silenced club and ambience keep the music off")
	legacy_values.dice_volume = 3.0
	legacy_config.set_value("presentation", "values", legacy_values)
	legacy_config.save(service.path)
	legacy_text = FileAccess.get_file_as_string(service.path)
	check.call(service.load_values() == Preferences.DEFAULTS and service.last_error != "" and FileAccess.get_file_as_string(service.path) == legacy_text, "Presentation: invalid old volumes preserve the file")
	service.save_values(saved)
	var original := FileAccess.get_file_as_string(service.path)
	for bad in [{}, {"muted": "yes"}, {"speed": 8}, {"game_volume": -0.01}, {"music_volume": 1.01}, {"music_volume": NAN}, {"reduced_motion": 1}]:
		var candidate := saved.duplicate()
		if bad.is_empty(): candidate.erase("muted")
		else: candidate.merge(bad, true)
		check.call(not service.save_values(candidate) and FileAccess.get_file_as_string(service.path) == original, "Presentation: invalid preferences rejected without replacing valid file " + str(bad))
	var config := ConfigFile.new()
	config.set_value("presentation", "version", 99)
	config.save(service.path)
	var future := FileAccess.get_file_as_string(service.path)
	check.call(service.load_values() == Preferences.DEFAULTS and service.last_error != "" and FileAccess.get_file_as_string(service.path) == future, "Presentation: future/corrupt preferences preserved with readable fallback")
	service.save_values(saved)
	scene.preferences = saved.duplicate()
	scene.game = Game.new(9)
	scene.render()
	var before: Dictionary = scene.game.snapshot()
	scene.show_options()
	scene.settings_panel.get_node("Mute").button_pressed = false
	scene.settings_panel.get_node("gameVolume").value = 42
	scene.settings_panel.get_node("musicVolume").value = 0
	scene.settings_panel.get_node("AnimationSpeed").item_selected.emit(0)
	scene.settings_panel.get_node("reduced_motion").button_pressed = false
	scene.settings_panel.get_node("high_contrast").button_pressed = true
	check.call(not scene.preferences.muted and scene.preferences.game_volume == 0.42 and scene.preferences.music_volume == 0 and scene.preferences.speed == 0 and scene.preferences.high_contrast, "Presentation UI: real controls apply mute, both volumes, speed and contrast")
	check.call(["diceVolume", "clubVolume", "ambientVolume", "effectsVolume"].all(func(id): return scene.settings_panel.get_node_or_null(id) == null), "Presentation UI: only game and music volumes remain")
	check.call(service.load_values() == scene.preferences and scene.game.snapshot() == before, "Presentation UI: options persist without touching snapshot or any gameplay RNG")
	check.call(not scene.background.motion and scene.detail.visible and "F11" in scene.detail_text, "Presentation UI: instant mode freezes presentation while modal retains keyboard help")
	scene.set_preference("muted", true)
	check.call(scene.audio.is_silent(), "Presentation: global mute stops game and music players")
	scene.detail.hide()
	scene.preferences_enabled = false
	var baseline: Dictionary = {}
	var traces: Array = []
	for mode in [1, 2, 0]:
		scene.preferences = Preferences.DEFAULTS.duplicate()
		scene.preferences.muted = true
		scene.preferences.speed = mode
		scene.preferences.reduced_motion = mode == 0
		scene.preferences.high_contrast = mode == 0
		scene.game = Game.new(18) # misma semilla que el recorrido de Flow (cambia cuando cambia el sorteo de la tienda)
		scene.selected.clear()
		scene.render()
		var trace := Flow.play_run(scene.game, scene)
		traces.append(trace)
		check.call(scene.game.phase == "won", "Presentation: natural seeded UI route completes with speed " + str(mode))
		if baseline.is_empty(): baseline = scene.game.snapshot()
		else: check.call(scene.game.snapshot() == baseline and trace == traces[0], "Presentation: identical rolls, stock, receipts, score, reward and RNG at speed " + str(mode))
	var stages: Array = []
	for level in range(7):
		scene.game = CampaignTests.advance_model(Campaign.prototype(), level * 3 + 2)
		before = scene.game.snapshot()
		scene.render()
		scene.background._process(0.5)
		scene._process(0.5)
		var profile := Presentation.profile(scene.game)
		check.call(profile.environment == Campaign.prototype()[level].environment and profile.beverage == "mate", "Presentation: level environment and mate always " + str(level + 1))
		check.call(scene.game.snapshot() == before and scene.background.environment_id == profile.environment, "Presentation: stage render/animation never consumes gameplay RNG " + str(level + 1))
		check.call(profile.actor == ("god" if level == 6 else scene.game.boss_rule.kind), "Presentation: boss prop follows active rule, God uses triangle/eye")
		stages.append(profile)
	var observer = Presentation.new()
	var game = Game.new(501)
	check.call(observer.observe(game).is_empty(), "Presentation: initial/reloaded state emits no replayed transaction")
	game.roll()
	check.call(observer.observe(game).get("sound") == "roll" and observer.observe(game).is_empty(), "Presentation: roll cue once without repeating on redraw")
	Fixture.set_results(game, [2, 2, 3, 4, 6])
	game.form_group([0, 1])
	check.call(observer.observe(game).get("sound") == "move", "Presentation: grouping has text and sound")
	game.score_hand()
	check.call(observer.observe(game).get("sound") == "score", "Presentation: scoring cue follows committed result")
	game = PurchaseTests.fixture("coin", {"coin_id": "even"}, 4)
	observer.observe(game)
	game.begin_purchase("coins", "fixture:1")
	check.call(observer.observe(game).get("sound") == "buy" and observer.observe(game).is_empty(), "Presentation: actual paid purchase signals once")
	game = BreakageGame.new(507)
	game.dice[0].shell = "ruby"
	game.draws = [0.0]
	Fixture.set_values(game, [4, 4, 2, 2, 6])
	game.points = game.target()
	game.form_group([0, 1])
	observer.observe(game)
	game.score_hand()
	check.call(observer.observe(game).get("sound") == "break" and game.dice[0].shell_broken, "Presentation: break cue only after actual shell break, retaining score")
	game.close_encounter()
	observer.observe(game)
	game.resolve_repairs([0])
	check.call(observer.observe(game).get("sound") == "repair" and not game.dice[0].shell_broken, "Presentation: actual selected repair has text and sound")
	observer = Presentation.new()
	game = Game.new(503)
	game.roll()
	Fixture.set_results(game, [4, 4, 4, 4, 6])
	game.form_group([0, 1, 2, 3])
	observer.observe(game)
	game.score_hand()
	check.call(observer.observe(game).get("sound") == "score_big", "Presentation audio: póker scores with the big cue")
	_audio_assets(check)
	_audio_flow(scene, check)
	scene.preferences.muted = true
	scene.render()
	return {"stages": stages, "natural_traces": traces, "same_full_snapshot": true, "preferences_separate": true, "audio": "original synthesized sounds and tango; chosen by the author from sketches"}

## Archivos, bucles y correspondencia entre ambientes y temas.
static func _audio_assets(check: Callable) -> void:
	var limiters := range(AudioServer.get_bus_effect_count(0)).filter(func(index): return AudioServer.get_bus_effect(0, index) is AudioEffectHardLimiter)
	check.call(limiters.size() == 1, "Presentation audio: one limiter keeps the sum of both channels from clipping")
	for cue_name in Audio.SOUNDS:
		for variant in range(Audio.SOUNDS[cue_name].size()):
			var stream = load(Audio.path_of(cue_name, variant))
			check.call(stream is AudioStreamWAV and stream.get_length() > 0.05 and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, "Presentation audio: finite sound %s %d" % [cue_name, variant])
	var tracks: Array = []
	for environment in Audio.MUSIC:
		var stream = load(Audio.MUSIC_PATH % Audio.MUSIC[environment])
		check.call(stream is AudioStreamWAV and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_begin == 0 and stream.stereo and int(round(stream.get_length() * stream.mix_rate)) - stream.loop_end == 16 and stream.get_length() > 25.0, "Presentation audio: seamless music loop " + environment)
		tracks.append(Audio.MUSIC[environment])
	check.call(tracks.size() == 8 and tracks.all(func(id): return tracks.count(id) == 1), "Presentation audio: one tango arrangement per level plus La Semilla")
	check.call(Campaign.prototype().all(func(level): return Audio.MUSIC.has(level.environment)), "Presentation audio: every campaign environment has music")
	check.call(Presentation.music_for({"environment": "cielo", "finale": "beaten"}) == "cielo" and Presentation.music_for({"environment": "cielo", "finale": "matrix"}) == "semilla" and Presentation.music_for({"environment": "cielo", "finale": "ending"}) == "semilla", "Presentation audio: La Semilla owns its theme from the encounter to the ending")
	var cues: Array = CupThrow.sound_cues(5)
	var frames: Array = cues.map(func(entry): return entry[0])
	var sorted_frames := frames.duplicate()
	sorted_frames.sort()
	check.call(cues.map(func(entry): return entry[1]) == ["mix", "throw", "land", "land", "land", "land", "land", "cup"] and frames == sorted_frames and frames[-1] < CupThrow.FRAMES and frames[2] == CupThrow.landed_frame(0) - 3, "Presentation audio: throw cues follow the cup animation frames")
	check.call(CupThrow.sound_cues(2).filter(func(entry): return entry[1] == "land").size() == 2, "Presentation audio: one table hit per thrown die")

## Los sonidos salen del juego real: con animación, sin ella y cortados.
static func _audio_flow(scene, check: Callable) -> void:
	var heard: Array = []
	var listener := func(cue_name): heard.append(cue_name)
	scene.audio.cued.connect(listener)
	scene.preferences = Preferences.DEFAULTS.duplicate()
	scene.game = Game.new(31)
	scene.render()
	heard.clear()
	scene.act(scene.game.roll)
	check.call(heard == ["mix"], "Presentation audio: a throw starts only with the shake")
	for step in range(80): scene.step_throw(CupThrow.FRAME_SECONDS)
	check.call(heard == ["mix", "throw", "land", "land", "land", "land", "land", "cup"], "Presentation audio: animated throw plays shake, pour, five hits and the cup once")
	scene.game = Game.new(31)
	scene.render()
	heard.clear()
	scene.act(scene.game.roll)
	scene.end_cup_animation()
	for step in range(80): scene.step_throw(CupThrow.FRAME_SECONDS)
	check.call(heard == ["mix"] and scene.throw_sounds.is_empty(), "Presentation audio: cutting the animation drops its pending sounds")
	scene.finish_throw()
	scene.preferences.speed = 0
	scene.game = Game.new(31)
	scene.render()
	heard.clear()
	scene.act(scene.game.roll)
	scene.audio._process(2.0)
	check.call(heard == ["land", "land", "land", "land", "land"], "Presentation audio: without animation only the table hits sound")
	heard.clear()
	scene.audio.preview_throw()
	scene.audio._process(5.0)
	check.call(heard.size() == 8 and heard[0] == "mix" and heard[-1] == "cup", "Presentation audio: options preview plays a whole throw")
	scene.preferences.muted = true
	scene.render()
	check.call(scene.audio.game_volume() == 0.0 and scene.audio.music_volume() == 0.0 and scene.audio.pending.is_empty() and scene.audio.is_silent(), "Presentation audio: mute silences both channels")
	scene.audio.cued.disconnect(listener)
