extends RefCounted
## D22: saltear un rival da una ventaja anunciada (plata, stickers, medalla, monedas de un uso o mejoras de dados) a
## cambio del cobro, la recompensa y la visita nueva a la tienda.
const Game = preload("res://scripts/game.gd")
const Coins = preload("res://scripts/coins.gd")
const SkipPerks = preload("res://scripts/skip_perks.gd")
const Profile = preload("res://scripts/validation_profile.gd")
const Store = preload("res://scripts/save_store.gd")
const Validator = preload("res://scripts/save_validator.gd")
const Fixture = preload("res://tests/support/game_fixture.gd")
const SaveTests = preload("res://tests/save_tests.gd")
const UI = preload("res://tests/interface_tests.gd")
const Flow = preload("res://tests/level_flow_tests.gd")

static func campaign_game(seed_value: int):
	var game = Game.new(seed_value)
	game.begin_campaign(seed_value)
	Profile.apply(game)
	return game

## Partida en la selección inicial cuyo primer rival ofrece la ventaja `kind`.
static func game_with(kind: String):
	for seed_value in range(1, 400):
		var game = campaign_game(seed_value)
		if game.skip_perk_preview() == kind: return game
	return null

## Gana el encuentro en curso y llega a la selección (o a la tienda del jefe, de la que sale).
static func win(game) -> void:
	if game.in_lobby(): game.play_next()
	game.roll()
	game.points = game.target()
	game.score_hand()
	game.close_encounter()
	if game.phase == "repair": game.resolve_repairs([])
	game.continue_after_reward()
	if game.phase == "bonus": game.skip_reward()
	if game.phase == "shop": game.exit_shop()

static func valid(game) -> String:
	return Validator.validate(SaveTests.payload(game))

static func run(scene, check: Callable) -> void:
	_rules(check)
	_flow(check)
	_perks(check)
	_save(check)
	_screens(scene, check)

static func _rules(check: Callable) -> void:
	var game = campaign_game(31)
	var first: String = game.skip_perk_preview()
	var untouched: Dictionary = game.snapshot()
	check.call(first in SkipPerks.WEIGHTS and game.skip_perk_preview() == first and game.snapshot() == untouched and campaign_game(31).skip_perk_preview() == first, "Saltear: la ventaja se ve antes, es la misma con la misma semilla y mirarla no cambia nada")
	var seen: Dictionary = {}
	for seed_value in range(1, 120): seen[campaign_game(seed_value).skip_perk_preview()] = true
	check.call(seen.size() == 5, "Saltear: salen las cinco ventajas (%s)" % str(seen.keys()))
	win(game)
	var second: String = game.skip_perk_preview()
	game.cash += 50
	check.call(second != "" and game.skip_perk_preview() == second, "Saltear: lo comprado o cobrado no cambia la ventaja anunciada")
	win(game)
	check.call(game.lobby_next_index() == 2 and not game.can_skip() and not game.skip_encounter(), "Saltear: el jefe no se puede saltear")
	var tutorial = Game.new(5)
	tutorial.begin_tutorial(5)
	Profile.apply(tutorial)
	check.call(not tutorial.can_skip() and not tutorial.skip_encounter(), "Saltear: en el tutorial no se saltea")
	var playing = campaign_game(32)
	playing.play_next()
	check.call(not playing.can_skip() and not playing.skip_encounter(), "Saltear: solo desde la selección, no con el encuentro empezado")

static func _flow(check: Callable) -> void:
	# Primer rival del juego: no hay visita ganada, así que la tienda queda cerrada.
	var game = game_with("cash")
	var cash: int = game.cash
	var next_target: int = game.level_encounters[1].target
	check.call(game.skip_encounter() and game.phase == "perk" and game.rival == 0 and game.cash == cash and game.pending_reward.is_empty() and game.payout.is_empty(), "Saltear: no cobra ni da la recompensa del rival")
	check.call(valid(game) == "" and not game.play_next() and not game.open_shop(), "Saltear: con la ventaja pendiente no se juega ni se compra (%s)" % valid(game))
	check.call(game.claim_cash_perk() and game.cash == cash + SkipPerks.CASH and game.phase == "lobby" and not game.claim_cash_perk() and game.cash == cash + SkipPerks.CASH, "Saltear: la plata se cobra una sola vez")
	check.call(game.shop_closed and not game.shop_available() and not game.open_shop() and game.lobby_next_index() == 1 and valid(game) == "", "Saltear: sin visita ganada la tienda sigue cerrada (%s)" % valid(game))
	check.call(game.campaign_route()[0].status == "Salteado" and game.skipped_encounters == [game.level_encounters[0].id] and game.completed_encounters == game.skipped_encounters, "Saltear: el recorrido lo marca como salteado")
	check.call(game.play_next() and game.phase == "play" and game.rival == 1 and game.target() == next_target and game.points == 0 and not game.shop_closed, "Saltear: se juega el siguiente rival")
	# Con una visita ganada y sin usar, saltear la conserva.
	var shopper = campaign_game(33)
	win(shopper)
	shopper.cash = 30
	var rng_state: int = shopper.rng.state
	check.call(shopper.skip_encounter() and shopper.rival == 1 and shopper.rng.state == rng_state, "Saltear: no toca el azar de los dados ni de la tienda")
	while shopper.phase == "perk":
		if not shopper.skip_perk(): shopper.claim_cash_perk()
	check.call(shopper.phase == "lobby" and shopper.shop_available() and shopper.open_shop() and valid(shopper) == "", "Saltear: la visita ganada y sin usar sigue disponible (%s)" % valid(shopper))
	check.call(shopper.exit_shop() and not shopper.open_shop() and valid(shopper) == "", "Saltear: usada esa visita, no hay otra (%s)" % valid(shopper))
	check.call(shopper.play_next() and shopper.rival == 2 and shopper.shop_state.is_empty() and valid(shopper) == "", "Saltear: al jugar se descarta la tienda, como siempre")
	# Saltear el primer rival del nivel siguiente desde la selección del jefe vencido.
	win(shopper)
	check.call(shopper.lobby_next_index() == -1 and shopper.can_skip(), "Saltear: se puede con el primer rival del nivel siguiente")
	var expected: String = shopper.skip_perk_preview()
	check.call(shopper.skip_encounter() and shopper.level_index == 1 and shopper.rival == 0 and shopper.pending_perk.kind == expected and shopper.shop_closed and valid(shopper) == "", "Saltear: entra al nivel siguiente con la ventaja anunciada y la tienda ya usada sigue cerrada (%s)" % valid(shopper))
	var used = campaign_game(33)
	win(used)
	used.open_shop()
	used.exit_shop()
	check.call(used.skip_encounter() and used.shop_closed and valid(used) == "", "Saltear: después de salir de la tienda, saltear no la reabre (%s)" % valid(used))
	# Salteando todos los rivales y ganando los jefes se recorre la campaña entera con el progreso coherente.
	var route = campaign_game(34)
	var broken := ""
	var skips := 0
	for step in range(40):
		if route.phase == "won": break
		if route.can_skip():
			if not route.skip_encounter(): break
			skips += 1
			while route.phase == "perk":
				if not route.skip_perk(): route.claim_cash_perk()
		else: win(route)
		if route.phase != "won" and valid(route) != "":
			broken = valid(route)
			break
	check.call(route.phase == "won" and skips == 14 and broken == "", "Saltear: 14 rivales salteados y los jefes ganados llegan al final (%s, %d, %s)" % [route.phase, skips, broken])

static func _perks(check: Callable) -> void:
	# Dos paquetes de stickers, uno detrás del otro.
	var stickers = game_with("stickers")
	stickers.skip_encounter()
	var first_pack: Array = stickers.pending_sticker_pack.items.duplicate()
	check.call(first_pack.size() == 3 and valid(stickers) == "", "Ventaja stickers: tres para elegir (%s)" % valid(stickers))
	check.call(stickers.choose_sticker(first_pack[0]) and stickers.phase == "perk" and stickers.pending_perk.step == 1 and stickers.cup.stickers == {first_pack[0]: 1}, "Ventaja stickers: al elegir se abre el segundo paquete")
	var second_pack: Array = stickers.pending_sticker_pack.items.duplicate()
	check.call(stickers.choose_sticker(second_pack[0]) and stickers.phase == "lobby" and stickers.pending_sticker_pack.is_empty() and Array(stickers.cup.stickers.values()).reduce(func(sum, level): return sum + level, 0) == 2, "Ventaja stickers: dos elegidos y vuelve a la selección")
	var one = game_with("stickers")
	one.skip_encounter()
	check.call(one.skip_perk() and one.phase == "perk" and one.skip_perk() and one.phase == "lobby" and one.cup.stickers.is_empty(), "Ventaja stickers: se puede dejar cada paquete")
	# Una medalla al azar.
	var medal = game_with("medal")
	medal.skip_encounter()
	var gift: String = medal.pending_coin_pack.items[0]
	check.call(medal.pending_coin_pack.items.size() == 1 and gift in Coins.PASSIVES and medal.passives.is_empty() and valid(medal) == "", "Ventaja medalla: una al azar, a la vista antes de tomarla (%s)" % valid(medal))
	var cash: int = medal.cash
	check.call(medal.choose_coin(gift) and medal.passives == [gift] and medal.phase == "lobby" and medal.cash == cash and valid(medal) == "", "Ventaja medalla: entra gratis y vuelve a la selección")
	var full = game_with("medal")
	var owned: Array = ["full", "straight", "poker", "even", "odd"].filter(func(id): return id != gift)
	for id in ["generala", "pair_mult", "trio_mult", "sixes", "twopair_mult"]:
		if owned.size() < 5 and id != gift: owned.append(id)
	full.passives = owned.slice(0, 5)
	full.skip_encounter()
	var incoming: String = full.pending_coin_pack.items[0]
	var out: int = full.coin_inventory.equipped[0].instance_id
	check.call(incoming not in owned and not full.choose_coin(incoming) and full.choose_coin(incoming, out) and incoming in full.passives and full.passives.size() == 5 and full.cash > cash and full.phase == "lobby", "Ventaja medalla: sin lugar se elige cuál reemplazar y paga la reventa")
	var left = game_with("medal")
	left.skip_encounter()
	check.call(left.skip_perk() and left.phase == "lobby" and left.passives.is_empty() and left.pending_coin_pack.is_empty(), "Ventaja medalla: se puede dejar")
	# Dos monedas de un uso entre cinco, y entran las dos.
	var uses = game_with("uses")
	uses.skip_encounter()
	var items: Array = uses.pending_coin_pack.items.duplicate()
	var distinct: Dictionary = {}
	for id in items: distinct[id] = true
	check.call(uses.coin_inventory.consumable_capacity == 2 and items.size() == 5 and distinct.size() == 5 and items.all(func(id): return id in Coins.CONSUMABLES) and valid(uses) == "", "Ventaja un uso: cinco distintas y dos ranuras base (%s)" % valid(uses))
	check.call(uses.choose_coin(items[0]) and uses.phase == "perk" and valid(uses) == "" and uses.choose_coin(items[3]) and uses.phase == "lobby" and Coins.ids(uses.coin_inventory.consumables) == [items[0], items[3]], "Ventaja un uso: elige dos y vuelve a la selección")
	# Dos mejoras de dados entre cinco.
	var dice = game_with("dice")
	dice.skip_encounter()
	var choices: Array = dice.pending_reward.choices.duplicate(true)
	var kinds: Array = choices.map(func(c): return c.kind)
	var effects: Dictionary = {}
	for choice in choices: effects[str([choice.kind, choice.effect])] = true
	check.call(choices.size() == 5 and effects.size() == 5 and "global" in kinds and "face" in kinds and dice.pending_reward.picks_left == 2 and valid(dice) == "", "Ventaja dados: cinco opciones distintas, con mejoras y cambios de cara (%s)" % valid(dice))
	for pick in range(2):
		var index: int = kinds.find("global") if pick == 0 else dice.pending_reward.choices.map(func(c): return c.kind).find("face")
		dice.choose_reward(index)
		var offer: Dictionary = dice.pending_reward.offer
		if offer.kind == "face": dice.set_reward_target({"die_id": 1, "face_index": 0 if offer.effect.number != 1 else 1})
		var taken: Dictionary = dice.take_reward()
		if pick == 0: check.call(taken.ok and dice.phase == "perk" and dice.pending_reward.picks_left == 1 and dice.pending_reward.choices.size() == 4 and offer not in dice.pending_reward.choices and valid(dice) == "", "Ventaja dados: después de la primera quedan cuatro y falta una (%s)" % valid(dice))
		else: check.call(taken.ok and dice.phase == "lobby" and dice.pending_reward.is_empty() and not dice.global_points.is_empty() and dice.dice[1].faces != [1, 2, 3, 4, 5, 6] and valid(dice) == "", "Ventaja dados: con la segunda se aplican ambas y vuelve a la selección")
	var half = game_with("dice")
	half.skip_encounter()
	half.choose_reward(0)
	check.call(half.skip_reward() and half.phase == "lobby" and half.pending_reward.is_empty() and half.global_points.is_empty(), "Ventaja dados: se puede dejar lo que falta")

static func _save(check: Callable) -> void:
	for kind in SkipPerks.WEIGHTS:
		var game = game_with(kind)
		game.skip_encounter()
		var store := Store.new("res://test-results/skip/%s-%d.json" % [kind, Time.get_ticks_usec()])
		var started: Dictionary = store.start(SaveTests.payload(game))
		var again = store.restore_game(store.inspect().data) if started.ok else null
		check.call(again != null and again.snapshot() == game.snapshot(), "Saltear: la ventaja «%s» pendiente se guarda exacta (%s)" % [kind, started.message])
	# Un guardado anterior (v13, una sola ranura de un uso) se continúa con dos.
	var old = campaign_game(36)
	win(old)
	old.open_shop()
	var data: Dictionary = SaveTests.payload(old)
	for key in ["skipped_encounters", "shop_closed", "pending_perk"]: data.game.erase(key)
	data.game.coin_inventory.consumable_capacity = 1
	var bytes := var_to_bytes(data)
	var path: String = ProjectSettings.globalize_path("res://test-results/skip/v13-%d.json" % Time.get_ticks_usec())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"format": Store.FORMAT, "version": 13, "sha256": bytes.hex_encode().sha256_text(), "payload": Marshalls.raw_to_base64(bytes)}))
	file.close()
	var loaded: Dictionary = Store.new(path).read_file(path)
	check.call(loaded.ok and loaded.data.game.coin_inventory.consumable_capacity == 2 and loaded.data.game.skipped_encounters == [] and loaded.data.game.rng_state == data.game.rng_state, "Saltear: un guardado v13 se continúa con la segunda ranura (%s)" % loaded.message)

static func _find(scene, name: String):
	return scene.ui.find_child(name, true, false)

static func _screens(scene, check: Callable) -> void:
	var previous = scene.game
	scene.detail.hide()
	scene.confirmation.hide()
	var windows := {"cash": "SkipCash", "stickers": "StickerChoice", "medal": "CoinChoice", "uses": "CoinChoice", "dice": "RewardChoice"}
	for kind in windows:
		scene.game = game_with(kind)
		scene.render()
		var skip = _find(scene, "Skip")
		check.call(skip != null and not skip.disabled and _find(scene, "SkipPerk").text.contains(SkipPerks.NAMES[kind]), "Pantalla saltear (%s): el premio se lee debajo del botón" % kind)
		skip.pressed.emit()
		check.call(scene.game.phase == "perk" and _find(scene, windows[kind]) != null and not scene.background.shop_mode and _find(scene, "PlayNext") != null, "Pantalla saltear (%s): se abre su ventana sobre la selección" % kind)
		check.call(not UI.text_in(scene.ui, "Cerrar panel"), "Pantalla saltear (%s): no se puede dejar pendiente" % kind)
		match kind:
			"cash": Flow.click_named(scene, "TakeCash")
			"stickers":
				for pack in range(2):
					check.call(UI.text_in(_find(scene, "StickerChoice"), "paquete %d de 2" % (pack + 1)), "Pantalla saltear: paquete %d de 2" % (pack + 1))
					Flow.click_named(scene, "Sticker_" + scene.game.pending_sticker_pack.items[0])
			"medal": Flow.click_named(scene, "PackCoin_" + scene.game.pending_coin_pack.items[0])
			"uses":
				Flow.click_named(scene, "PackCoin_" + scene.game.pending_coin_pack.items[0])
				check.call(UI.text_in(_find(scene, "CoinChoice"), "falta 1 elección"), "Pantalla saltear: queda una moneda por elegir")
				Flow.click_named(scene, "PackCoin_" + scene.game.pending_coin_pack.items[1])
				check.call(_find(scene, "ConsumableCoin") != null and _find(scene, "ConsumableCoin_1") != null, "Pantalla saltear: las dos monedas quedan en la mesa")
			"dice":
				check.call(range(5).all(func(i): return _find(scene, "RewardOption_%d" % i) != null) and _find(scene, "TakeReward").disabled, "Pantalla saltear: cinco mejoras a la vista")
				for pick in range(2):
					var index: int = scene.game.pending_reward.choices.map(func(c): return c.kind).find("global")
					if index < 0: index = 0
					Flow.click_named(scene, "RewardOption_%d" % index)
					if scene.game.pending_reward.offer.kind == "face":
						Flow.click_named(scene, "RewardDie_0")
						Flow.click_named(scene, "RewardFace_%d" % (0 if scene.game.pending_reward.offer.effect.number != 1 else 1))
					Flow.click_named(scene, "TakeReward")
		check.call(scene.game.phase == "lobby" and _find(scene, windows[kind]) == null and _find(scene, "OpenShop").disabled and UI.text_in(scene.ui, "un encuentro"), "Pantalla saltear (%s): termina en la selección con la tienda cerrada" % kind)
		check.call(_find(scene, "Skip") != null and not _find(scene, "Skip").disabled, "Pantalla saltear (%s): el segundo rival también se puede saltear" % kind)
	# «Dejar»: cada ventana tiene su salida.
	for kind in ["stickers", "medal", "uses", "dice"]:
		scene.game = game_with(kind)
		scene.render()
		_find(scene, "Skip").pressed.emit()
		for attempt in range(2):
			if scene.game.phase != "perk": break
			Flow.click_named(scene, "SkipReward" if kind == "dice" else "PackClose")
		check.call(scene.game.phase == "lobby", "Pantalla saltear (%s): se puede dejar" % kind)
	# El jefe no se saltea.
	var boss = campaign_game(37)
	win(boss)
	win(boss)
	scene.game = boss
	scene.render()
	check.call(_find(scene, "Skip").disabled and _find(scene, "SkipPerk") == null and _find(scene, "Skip").tooltip_text.contains("rivales"), "Pantalla saltear: contra el jefe queda en gris y sin premio")
	scene.game = previous
	scene.render()
