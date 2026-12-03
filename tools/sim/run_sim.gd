extends SceneTree
## Simulación de campañas completas sin interfaz. Uso (ver docs/BALANCE-SIMULACION.md):
##   godot --headless --path . --script res://tools/sim/run_sim.gd -- --profile=competente --from=0 --count=50 --out=test-results/sim/competente-0.jsonl
## Opciones: --cup=classic|barrel|patched|embers|coil  --unlock=none|all  --version=etiqueta
##   --targets=m1,m2,...,m7   multiplica los objetivos de cada nivel (rivales y jefes); La Semilla sigue al jefe final.
##   --reward=x               multiplica la recompensa base de cada encuentro (la de los rivales y la de los jefes).
const Game = preload("res://scripts/game.gd")
const Coins = preload("res://scripts/coins.gd")
const Campaign = preload("res://scripts/campaign.gd")
const ValidationProfile = preload("res://scripts/validation_profile.gd")
const Bot = preload("res://tools/sim/bot.gd")

func _initialize() -> void:
	var args := _arguments()
	var profile_name: String = args.get("profile", "competente")
	if not Bot.PROFILES.has(profile_name):
		printerr("Perfil desconocido: " + profile_name)
		quit(2)
		return
	var from := int(args.get("from", "0"))
	var count := int(args.get("count", "10"))
	var cup: String = args.get("cup", "classic")
	var unlock: String = args.get("unlock", "none")
	var multipliers: Array = []
	for part in String(args.get("targets", "")).split(",", false): multipliers.append(float(part))
	var reward_factor := float(args.get("reward", "1"))
	var boss_multipliers: Array = []
	for part in String(args.get("bosses", "")).split(",", false): boss_multipliers.append(float(part))
	var out_path: String = args.get("out", "test-results/sim/%s-%d.jsonl" % [profile_name, from])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_path).get_base_dir())
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	if file == null:
		printerr("No se pudo abrir " + out_path)
		quit(2)
		return
	var started := Time.get_ticks_msec()
	for seed_value in range(from, from + count):
		var record := simulate(seed_value, Bot.PROFILES[profile_name], cup, unlock, multipliers, reward_factor, boss_multipliers)
		record["version"] = args.get("version", "base")
		file.store_line(JSON.stringify(record))
		file.flush()
	file.close()
	print("SIM %s desde %d x%d en %.1f s -> %s" % [profile_name, from, count, (Time.get_ticks_msec() - started) / 1000.0, out_path])
	quit(0)

func _arguments() -> Dictionary:
	var result: Dictionary = {}
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--") and "=" in argument:
			var parts: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
			result[parts[0]] = parts[1]
	return result

## Una campaña completa con una semilla. Devuelve el registro (resultado, encuentros, compras y armado final).
static func simulate(seed_value: int, profile: Dictionary, cup: String, unlock: String, multipliers: Array = [], reward_factor := 1.0, boss_multipliers: Array = []) -> Dictionary:
	var started := Time.get_ticks_msec()
	var game := Game.new()
	game.development_bosses = false
	game.begin_campaign(seed_value, scaled_levels(multipliers, reward_factor), cup)
	ValidationProfile.apply(game)
	game.unlocked_coins = Coins.LOCKED.duplicate() if unlock == "all" else []
	var bot := Bot.new()
	bot.setup(game, profile, seed_value)
	while bot.step(): pass
	var won: bool = game.phase == "won"
	var played: int = bot.encounters.size()
	return {"profile": profile.name, "seed": seed_value, "cup": cup, "unlock": unlock, "result": "won" if won else ("lost" if game.phase == "lost" else "stuck:" + game.phase),
		"level_reached": game.level_index + 1, "encounters_won": bot.encounters.filter(func(e): return e.won).size(), "encounters": bot.encounters, "purchases": bot.purchases,
		"build": bot.build_summary(), "shops": bot.shops, "swaps": bot.swaps, "uses": bot.uses, "steps": bot.steps, "ms": Time.get_ticks_msec() - started}

## Campaña con los objetivos escalados por nivel (vacío = datos del juego tal cual).
static func scaled_levels(multipliers: Array, reward_factor: float, boss_multipliers: Array = []) -> Array:
	if multipliers.is_empty() and reward_factor == 1.0 and boss_multipliers.is_empty(): return []
	var levels: Array = Campaign.prototype()
	for index in range(levels.size()):
		var factor: float = float(multipliers[index]) if index < multipliers.size() else 1.0
		var level: Dictionary = levels[index]
		level.targets = level.targets.map(func(value): return maxi(1, int(floor(value * factor + 0.5))))
		var boss_factor: float = float(boss_multipliers[index]) if index < boss_multipliers.size() else 1.0
		for candidate in level.candidates:
			candidate.target = maxi(1, int(floor(candidate.target * factor * boss_factor + 0.5)))
			candidate.base_reward = maxi(1, int(floor(candidate.base_reward * reward_factor + 0.5)))
	return levels
