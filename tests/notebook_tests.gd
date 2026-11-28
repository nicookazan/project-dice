extends RefCounted
## Libreta pixel art (28/11/2026): el desglose explica exactamente la puntuación calculada, las cajas siguen al grupo
## elegido y cada número tiene su cuenta. Se comprueba el desglose en manos sorteadas con una semilla fija.
const Breakdown = preload("res://scripts/notebook_breakdown.gd")
const Notebook = preload("res://scripts/notebook.gd")
const BossRules = preload("res://scripts/boss_rules.gd")
const Rules = preload("res://scripts/rules.gd")
const DiceState = preload("res://scripts/dice_state.gd")
const Coins = preload("res://scripts/coins.gd")
const Game = preload("res://scripts/game.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
const Profile = preload("res://scripts/validation_profile.gd")
const UI = preload("res://tests/interface_tests.gd")
const HANDS := 1500

static func run(scene, check: Callable) -> void:
	_random_hands(check)
	_view(scene, check)

static func _random_hands(check: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 281126
	var bosses := [{}, {"id": "a", "name": "a", "kind": "face_scale", "target": "5,6=0.5"}, {"id": "b", "name": "b", "kind": "face_scale", "target": "6=0"},
		{"id": "c", "name": "c", "kind": "repeat_half", "target": "Par,Full,Trío"}, {"id": "d", "name": "d", "kind": "hand_factor", "target": "1.5"},
		{"id": "e", "name": "e", "kind": "suspend_shell", "target": "all"}]
	var scored := 0
	var wrong: Array = []
	var kinds: Dictionary = {}
	for hand in range(HANDS):
		var dice: Array = []
		for id in range(5):
			var die := DiceState.create_die(id)
			die.value = rng.randi_range(1, 6) if rng.randf() > 0.4 else 4
			die.face_index = die.value - 1
			die.shell = ["", "", "emerald", "sapphire", "ruby", "diamond"][rng.randi_range(0, 5)]
			die.element = ["", "", "fire", "water", "electricity", "earth", "wind"][rng.randi_range(0, 6)]
			die.material = ["basic", "basic", "steel", "copper", "gold", "wood"][rng.randi_range(0, 5)]
			die.encounter_effects = {"steel_points": 3.0 * rng.randi_range(0, 2), "copper_multiplier": 0.5 * rng.randi_range(0, 2)}
			die.hand_effects = {"earth_points": 2.0 * rng.randi_range(0, 3), "wind_multiplier": 0.5 * rng.randi_range(0, 2), "wood_points": 1.0 * rng.randi_range(0, 8)}
			dice.append(die)
		var passives: Array = []
		for slot in range(rng.randi_range(0, 5)):
			var coin: String = Rules.PASSIVES[rng.randi_range(0, Rules.PASSIVES.size() - 1)]
			if coin not in passives: passives.append(coin)
		var order: Array = [0, 1, 2, 3, 4]
		var groups: Array = []
		var at := 0
		while at < 5:
			var size := 0
			for tried in [5, 4, 3, 2]:
				if at + tried > 5: continue
				var values: Array = order.slice(at, at + tried).map(func(id): return dice[id].value)
				var category := Rules.category(values)
				if category != "" and rng.randf() > 0.3:
					groups.append({"ids": order.slice(at, at + tried), "category": category})
					size = tried
					break
			at += maxi(size, 1)
		var boss: Dictionary = bosses[rng.randi_range(0, bosses.size() - 1)]
		var impulses: Array = ["boost"] if rng.randf() > 0.8 else []
		var coin_context := {"hand": rng.randi_range(1, 2), "level": 3, "rolls_made": rng.randi_range(1, 3), "rolls_left": rng.randi_range(0, 2), "cash": 23,
			"double_mult": rng.randf() > 0.8, "hand_mult_bonus": 2 if rng.randf() > 0.8 else 0, "hand_points_bonus": 20 if rng.randf() > 0.8 else 0}
		var global_points := {"4": 2} if rng.randf() > 0.5 else {}
		var stickers := {"full": 2, "pair_loose": 1, "trio": 1} if rng.randf() > 0.4 else {}
		var score := Rules.score(dice, groups, passives, impulses, coin_context.rolls_made == 1, global_points, stickers, Profile.stickers(), boss, coin_context)
		if not score.valid: continue
		scored += 1
		var context := {"names": func(source: String) -> String: return source, "boss_rule": boss, "boss_state": {}, "hand": coin_context.hand}
		for row in score.rows:
			var group := Breakdown.group(row, context)
			if group.flat:
				if not is_equal_approx(group.total, row.total): wrong.append("fila plana %s" % row.category)
				continue
			var points := 0.0
			for term in group.points:
				points += term.value
				kinds[term.color] = true
				if term.info.title == "Otros puntos": wrong.append("mano %d: puntos sin origen en %s" % [hand, row.category])
			var sum := 0.0
			var factor := 1.0
			for term in group.mult:
				kinds[term.color] = true
				if term.op == "×": factor *= term.value
				else: sum += term.value
			if absf(points - row.subtotal) > 0.0001: wrong.append("mano %d: puntos %s ≠ %s" % [hand, points, row.subtotal])
			if absf(sum * factor - row.multiplier) > 0.0001: wrong.append("mano %d: mult %s ≠ %s" % [hand, sum * factor, row.multiplier])
			if absf(row.subtotal * row.multiplier * (1.0 + row.copy_count) - row.total) > 0.0001: wrong.append("mano %d: total" % hand)
			if group.copies.size() != row.copies.size(): wrong.append("mano %d: copias" % hand)
			for term in group.points + group.mult + group.copies:
				if term.info.calc.is_empty() or term.info.title == "": wrong.append("mano %d: ficha sin cuenta (%s)" % [hand, term.color])
	check.call(scored > 800 and wrong.is_empty(), "Libreta: en %d manos sorteadas cada ficha tiene su cuenta y puntos × mult dan la puntuación (%s)" % [scored, ", ".join(wrong.slice(0, 5))])
	var expected := ["tinta", "numero", "steel", "copper", "wood", "fire", "water", "electricity", "earth", "wind", "emerald", "sapphire", "ruby", "coin", "sticker", "boss"]
	var absent: Array = expected.filter(func(key): return not kinds.has(key))
	check.call(absent.is_empty(), "Libreta: las manos sorteadas cubren todos los orígenes (faltan: %s)" % ", ".join(absent))
	check.call(expected.all(func(key): return Notebook.INK.has(key)) and Notebook.INK.has("diamond") and Notebook.INK.has("gold"), "Libreta: cada origen tiene su tinta")
	check.call(Breakdown.number(7.125) == "7.125" and Breakdown.number(100.0) == "100" and Breakdown.number(0.1 + 0.2) == "0.3", "Libreta: los decimales se muestran sin colas")

static func _find(scene, name: String):
	return scene.ui.find_child(name, true, false)

static func _view(scene, check: Callable) -> void:
	var previous = scene.game
	var previous_selected: Array = scene.selected.duplicate()
	scene.detail.hide()
	scene.confirmation.hide()
	scene.game = Game.new(42)
	scene.selected = []
	scene.notebook_group = ""
	scene.render()
	check.call(_find(scene, "BoxPoints").get_meta("value") == "-" and UI.text_in(scene.ui, "Tirá los dados para\nempezar."), "Libreta: antes de tirar las cajas están vacías")
	var game = scene.game
	game.dice[0].shell = "sapphire"
	game.dice[1].element = "fire"
	game.roll()
	Fixture.set_results(game, [5, 5, 2, 2, 3])
	game.form_group([0, 1])
	game.form_group([2, 3])
	scene.render()
	var rows: Array = game.preview().rows
	check.call(_find(scene, "BoxPoints").get_meta("value") == Breakdown.number(rows[0].subtotal) and _find(scene, "BoxMult").get_meta("value") == Breakdown.number(rows[0].multiplier), "Libreta: las cajas muestran puntos y mult del primer grupo armado")
	var state: Dictionary = game.snapshot()
	_find(scene, "GroupSelect_1").pressed.emit()
	check.call(_find(scene, "BoxPoints").get_meta("value") == Breakdown.number(rows[1].subtotal) and _find(scene, "BoxMult").get_meta("value") == Breakdown.number(rows[1].multiplier) and game.snapshot() == state, "Libreta: tocar otro grupo cambia las cajas sin tocar la jugada")
	check.call(_find(scene, "NotebookTotal").text == Breakdown.number(game.preview().total), "Libreta: el total es el de la previsión")
	check.call(["BoxPoints", "BoxMult"].all(func(id): return not _find(scene, id).has_meta("calc") and _find(scene, id).mouse_filter == Control.MOUSE_FILTER_IGNORE), "Libreta: las cajas azul y roja no abren ningún recuadro")
	var value = _find(scene, "GroupTotal_0")
	scene.notebook_tip.show_for(value.get_meta("calc"), value.get_global_rect())
	check.call(scene.notebook_tip.visible and "Total · " in scene.notebook_tip.plain_text() and scene.notebook_tip.position.x >= Notebook.ORIGIN.x + Notebook.SIZE.x * 2, "Libreta: el recuadro de la cuenta sale a la derecha de la libreta")
	scene.notebook_tip.hide()
	_find(scene, "GroupTotal_0").pressed.emit()
	check.call(scene.detail.visible and "Total: " in scene.detail_text, "Libreta: tocar el total de un grupo abre todo el detalle")
	scene.detail.hide()
	var ribbon = _find(scene, "EncounterRule")
	check.call(BossRules.description(game.boss_rule, game.boss_state, game.hand) in ribbon.get_meta("calc").body and ribbon.drawn_text().begins_with("Generala") and ribbon.get_meta("calc").title.begins_with("Próximo jefe"), "Libreta: la cinta anuncia el próximo jefe y su regla sale al señalarla")
	var footer: Label = scene.notebook_status
	check.call(footer.position.x + footer.size.x <= Notebook.SIZE.x * 2 and footer.autowrap_mode != TextServer.AUTOWRAP_OFF, "Libreta: los avisos se parten dentro de la hoja")
	scene.selected = [4]
	scene.signal_action("move", "Dados reservados")
	scene.render()
	check.call(scene.notebook_status.visible and not scene.feedback_label.visible and scene.notebook_status.text.begins_with("Selección: "), "Libreta: con dados seleccionados manda la selección sobre los avisos")
	scene.selected = []
	scene.signal_action("move", "Dados reservados")
	scene.render()
	check.call(scene.feedback_label.visible and not scene.notebook_status.visible and game.message in _find(scene, "NotebookMessages").get_meta("calc").body, "Libreta: el aviso corto pasa por encima y el estado sigue a mano")
	game.hand = 2
	scene.render()
	check.call(_find(scene, "BoxPoints").get_meta("value") == Breakdown.number(game.preview().rows[0].subtotal), "Libreta: la elección de grupo no pasa a la mano siguiente")
	# Tres grupos y filas de monedas aparte: la lista se desplaza en vez de pisar las cajas.
	scene.game = Game.new(43)
	scene.game.passives = ["unused_rolls", "interest"]
	scene.game.cash = 30
	scene.game.roll()
	Fixture.set_results(scene.game, [4, 4, 2, 2, 6])
	scene.game.form_group([0, 1])
	scene.game.form_group([2, 3])
	scene.feedback_remaining = 0
	scene.render()
	var scroll: ScrollContainer = _find(scene, "NotebookGroups")
	var page: Control = scroll.get_child(0)
	check.call(scene.game.preview().rows.size() >= 4 and page.custom_minimum_size.y > scroll.size.y and scroll.position.y + scroll.size.y <= (Notebook.BOXES - 6) * 2, "Libreta: con muchos renglones la lista se desplaza y no pisa las cajas")
	check.call(_find(scene, "GroupSelect_%d" % (scene.game.preview().rows.size() - 1)) == null, "Libreta: los renglones planos de monedas no se eligen para las cajas")
	# Diamante: sello de copia en la caja roja.
	scene.game = Game.new(44)
	scene.game.dice[0].shell = "diamond"
	scene.game.roll()
	Fixture.set_results(scene.game, [4, 4, 2, 2, 6])
	scene.game.form_group([0, 1])
	scene.render()
	check.call(_find(scene, "CopyStamp") != null and _find(scene, "CopyStamp").drawn_text() == "×2" and not _find(scene, "CopyStamp").has_meta("calc"), "Libreta: el diamante se ve como sello ×2 en la caja del mult, sin recuadro")
	scene.game = previous
	scene.selected = previous_selected
	scene.render()
