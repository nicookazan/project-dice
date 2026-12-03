extends RefCounted
## Cambios de tienda y premios del 04/12/2026: precios, caras en componentes, gemas en tandas y medalla de jefe.
const Game = preload("res://scripts/game.gd")
const VP = preload("res://scripts/validation_profile.gd")
const Saves = preload("res://scripts/save_validator.gd")
const Campaign = preload("res://scripts/campaign.gd")

static func run(check: Callable) -> void:
	var counts := {}
	for s in 40:
		var g = Game.new()
		g.begin_campaign(s, [], "classic"); VP.apply(g)
		var ids: Array = []
		for lv in 7:
			g.level_index = lv; g.rival = 0
			ids.append(g._bagged_gem(g.shop_tables.gems).effect.id)
		var u := {}
		for i in ids.slice(0, 4): u[i] = true
		var v := {}
		for i in ids.slice(4): v[i] = true
		check.call(u.size() == 4 and v.size() == 3, "Gemas: cada tanda de cuatro premios trae las cuatro, sin repetir " + str(ids))
		var d: int = ids.count("diamond")
		counts[d] = int(counts.get(d, 0)) + 1
	check.call(counts.keys().all(func(d): return d in [1, 2]), "Gemas: en los siete premios salen uno o dos diamantes")
	var g = Game.new()
	g.begin_campaign(11, [], "classic"); VP.apply(g)
	for die in g.dice: die.shell = "ruby"
	g.coin_inventory.equipped = []
	for i in 5: g.coin_inventory.equipped.append(preload("res://scripts/coins.gd").instance(["flat_mult","served","leftovers","interest","first_roll"][i], i + 1))
	g.coin_instance_sequence = 5
	var draw := RandomNumberGenerator.new(); draw.seed = 4
	var medal: Dictionary = g._draw_reward_medal(draw)
	check.call(medal.kind == "coin", "Premio de jefe: " + "medalla " + medal.effect.coin_id)
	g.pending_reward = {"section": "components", "offer": {}, "choices": [medal], "target": {}, "source": "boss"}
	g.phase = "bonus"
	check.call(Saves.reward(g.pending_reward, g.sticker_catalog), "Premio de jefe: " + "valida sin elegir")
	check.call(g.choose_reward(0) and g.pending_reward.section == "coins", "Premio de jefe: " + "elige medalla")
	check.call(Saves.reward(g.pending_reward, g.sticker_catalog), "Premio de jefe: " + "valida elegida")
	check.call(not g.reward_preview().ok, "Premio de jefe: " + "sin lugar pide reemplazo")
	check.call(g.set_reward_target({"replace": 2}), "Premio de jefe: " + "marca la que sale")
	var plan: Dictionary = g.reward_preview()
	check.call(plan.ok, "Premio de jefe: " + "preview " + plan.message)
	var cash: int = g.cash
	g._apply_changes(plan.changes)
	check.call(g.coin_inventory.equipped.size() == 5 and g.cash > cash, "Premio de jefe: " + "reemplaza y paga reventa")
	var faces := 0
	var total := 0
	for i in 400:
		var r = g._generated_shop(); g.rng.state = r.rng_state; g.shop_offer_sequence = r.sequence
		for o in r.state.components.slots:
			if o.is_empty(): continue
			total += 1
			if o.kind == "face": faces += 1
	check.call(absf(float(faces) / float(total) - 0.2) < 0.05, "Tienda: una de cada cinco ofertas de componentes es un cambio de cara")
	var shop = Game.new()
	shop.begin_campaign(5, [], "classic"); VP.apply(shop)
	check.call(shop.shop_tables.components.filter(func(o): return o.kind in ["material", "element"]).all(func(o): return o.price == 5) and shop.shop_tables.stickers.all(func(o): return o.price == (6 if o.kind == "pack" else 4)), "Tienda: componentes $5, stickers $4 y paquete $6")
	check.call(Campaign.NORMAL_REWARD == 6 and preload("res://scripts/gems.gd").RISKS.diamond == 0.7, "Balance 04/12: el rival paga $6 y el diamante se rompe 70 %")
