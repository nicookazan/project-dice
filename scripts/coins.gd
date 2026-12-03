extends RefCounted
## Data-driven coin catalog. Powers are declarative `effects` evaluated by coin_effects.gd;
## adding a coin means adding a row here, never a branch in rules.gd or game.gd.
const PASSIVES = [
	"full", "straight", "generala", "poker", "even", "odd",
	"pair_mult", "twopair_mult", "trio_mult",
	"pair_pts", "twopair_pts", "trio_pts", "straight_pts", "full_pts", "poker_pts", "generala_pts",
	"flat_mult", "spent", "gold", "extra_roll_perm", "free_renewal",
	"metal", "elemental", "gems", "straight4", "wildcard", "free_reroll", "pair_double",
	"num_1", "num_2", "num_3", "num_4", "num_5", "num_6", "sixes",
	"first_roll", "unused_rolls", "last_roll", "second_hand", "thermos", "collection", "interest",
	"pocket", "pocket_small", "discount", "tempered_gem", "jeweler",
	"veteran", "accumulated", "streak", "bosshunter",
	"reserve_roll", "collector", "level_veteran", "served", "leftovers", "extra_hand", "vendor_gift",
	"fire_brazier", "water_sudestada", "earth_terruno", "wind_pampero", "electric_storm",
	"iron_forge", "copper_wire", "gold_fever", "wood_quebracho", "aces", "lucky_number", "long_brew", "yerba",
	"fans", "counterpower", "on_credit", "all_or_nothing",
	"napa", "eternal_brewer", "full_moon", "the_house", "orbit", "instant", "all_seeing_eye",
	"icon_debut", "icon_elements", "icon_materials", "icon_electrician", "icon_mixed",
	"syn_affinity", "syn_forge", "syn_cable", "syn_goldsmith", "syn_carpenter", "syn_stove", "syn_cistern", "syn_rod", "syn_furrow", "syn_whirl", "syn_chain", "syn_alchemist",
	"mastery_pair", "mastery_twopair", "mastery_trio", "mastery_straight", "mastery_full", "mastery_poker", "mastery_generala", "skull"]
## Monedas que se pueden tener varias veces (una copia por ranura). El resto de las pasivas es de una sola copia.
const STACKABLE = ["vendor_gift"]
## Monedas bloqueadas: no salen en la tienda ni en las ventajas hasta que la partida guardada las desbloquea con un logro
## (ver achievements.gd): Regalo del vendedor, las dos legendarias viejas, las 7 legendarias por nivel, las 5 icónicas y,
## desde el 01/12/2026, las 13 medallas que muestran los logros de jefes, elementos, materiales y combinaciones.
const LOCKED = ["vendor_gift", "extra_roll_perm", "extra_hand",
	"napa", "eternal_brewer", "full_moon", "the_house", "orbit", "instant", "all_seeing_eye",
	"icon_debut", "icon_elements", "icon_materials", "icon_electrician", "icon_mixed",
	"bosshunter", "fire_brazier", "water_sudestada", "electric_storm", "earth_terruno", "wind_pampero",
	"iron_forge", "copper_wire", "gold_fever", "wood_quebracho", "sixes", "served", "collection",
	"syn_affinity", "syn_forge", "syn_cable", "syn_goldsmith", "syn_carpenter", "syn_stove", "syn_cistern", "syn_rod", "syn_furrow", "syn_whirl", "syn_chain", "syn_alchemist",
	"mastery_pair", "mastery_twopair", "mastery_trio", "mastery_straight", "mastery_full", "mastery_poker", "mastery_generala", "skull"]
const CONSUMABLES = ["boost", "roll", "boost_25", "boost_36", "double_mult", "free_renewal_use", "repair_gem", "free_reroll_use",
	"mult_plus2", "points_bag", "two_rolls", "quick_cash", "visit_discount", "repair_all", "even_boost",
	"reroll_all", "flip_die", "boss_shield",
	"downpour", "clod", "file_up", "tip", "infusion", "lent_sticker", "wild_once", "double_or_nothing", "set_six", "second_chance"]
## Medallas raras que el premio de jefe puede dar repetidas (04/12/2026): solo las que suman puntos o mult y no guardan
## estado. Las que multiplican o cambian reglas no se repiten.
const REPEATABLE_REWARD = ["flat_mult", "first_roll", "unused_rolls", "last_roll", "second_hand", "served", "leftovers",
	"interest", "copper_wire", "lucky_number", "on_credit"]
const RARITIES = ["common", "rare", "epic", "legendary", "iconic"]
const RARITY_NAMES = {"common": "Común", "rare": "Rara", "epic": "Épica", "legendary": "Legendaria", "iconic": "Icónica"}
## [price, resale] by rarity.
const PASSIVE_PRICES = {"common": [4, 2], "rare": [6, 3], "epic": [9, 4], "legendary": [14, 7], "iconic": [18, 9]}
const CONSUMABLE_PRICES = {"common": [2, 1], "rare": [3, 1], "epic": [5, 2]}
const EVENTS = ["hand_scored", "hand_combo", "hand_plain", "encounter_won", "boss_won"]
const BASE_SHARED := 5
const BASE_CONSUMABLE := 2
const SHORT = {
	"pair_mult": "P+", "twopair_mult": "DP+", "trio_mult": "T+",
	"pair_pts": "P", "twopair_pts": "DP", "trio_pts": "T", "straight_pts": "E", "full_pts": "F", "poker_pts": "PK", "generala_pts": "G",
	"flat_mult": "+1x", "spent": "40", "gold": "$", "extra_roll_perm": "+T", "free_renewal": "R0",
	"metal": "Me", "elemental": "El", "gems": "Ge", "straight4": "E4", "wildcard": "?1", "free_reroll": "R1", "pair_double": "P2",
	"num_1": "1", "num_2": "2", "num_3": "3", "num_4": "4", "num_5": "5", "num_6": "6", "sixes": "6x",
	"first_roll": "1T", "unused_rolls": "TS", "last_roll": "UT", "second_hand": "M2", "thermos": "Te", "collection": "Co", "interest": "In",
	"pocket": "B+", "pocket_small": "b+", "discount": "-%", "tempered_gem": "GT", "jeweler": "Jo",
	"veteran": "Ve", "accumulated": "Ac", "streak": "Ra", "bosshunter": "Cz",
	"reserve_roll": "TR", "collector": "Cb", "level_veteran": "VN", "served": "Sv", "leftovers": "So", "extra_hand": "M3", "vendor_gift": "-$",
	"boost_25": "25", "boost_36": "36", "double_mult": "x2", "free_renewal_use": "R0", "repair_gem": "Rp", "free_reroll_use": "R1",
	"mult_plus2": "+2", "points_bag": "Bp", "two_rolls": "T2", "quick_cash": "$5", "visit_discount": "-V", "repair_all": "RT", "even_boost": "246",
	"reroll_all": "R*", "flip_die": "VD", "boss_shield": "EJ",
	"fire_brazier": "Fu", "water_sudestada": "Ag", "earth_terruno": "Ti", "wind_pampero": "Vi", "electric_storm": "Ek",
	"iron_forge": "Fe", "copper_wire": "Cu", "gold_fever": "Au", "wood_quebracho": "Ma", "aces": "1x", "lucky_number": "?#",
	"long_brew": "St", "yerba": "Yb", "fans": "Hi", "counterpower": "CP", "on_credit": "Fi", "all_or_nothing": "TN",
	"napa": "½$", "eternal_brewer": "CE", "full_moon": "LL", "the_house": "x½", "orbit": "Or", "instant": "In", "all_seeing_eye": "Oj",
	"icon_debut": "I1", "icon_elements": "I2", "icon_materials": "I3", "icon_electrician": "I4", "icon_mixed": "I5",
	"syn_affinity": "Af", "syn_forge": "Fr", "syn_cable": "Cp", "syn_goldsmith": "Ob", "syn_carpenter": "Ca", "syn_stove": "Fg",
	"syn_cistern": "Al", "syn_rod": "Pr", "syn_furrow": "Su", "syn_whirl": "Re", "syn_chain": "RC", "syn_alchemist": "Aq",
	"mastery_pair": "Yu", "mastery_twopair": "Es", "mastery_trio": "3d", "mastery_straight": "Ef", "mastery_full": "CL", "mastery_poker": "MM", "mastery_generala": "[]", "skull": "Ca",
	"downpour": "Ch", "clod": "Tr", "file_up": "+1", "tip": "Pr", "infusion": "If", "lent_sticker": "S+", "wild_once": "?1",
	"double_or_nothing": "DN", "set_six": "→6", "second_chance": "+M"}

## Per coin: code, name, description, rarity, family, effects (+ optional overrides).
const DATA = {
	"full": {"code": "C01", "name": "Full", "description": "+1 al multiplicador de cada full.", "rarity": "common", "family": "category", "scope": "category", "effect": "category_multiplier", "amount": 1,
		"effects": [{"kind": "category_mult", "categories": ["Full"], "amount": 1}]},
	"straight": {"code": "C02", "name": "Escalera", "description": "+1 al multiplicador de cada escalera.", "rarity": "common", "family": "category", "scope": "category", "effect": "category_multiplier", "amount": 1,
		"effects": [{"kind": "category_mult", "categories": ["Escalera"], "amount": 1}]},
	"generala": {"code": "C03", "name": "Generala", "description": "+1 al multiplicador de cada generala. No evita la prohibición del jefe.", "rarity": "common", "family": "category", "scope": "category", "effect": "category_multiplier", "amount": 1,
		"effects": [{"kind": "category_mult", "categories": ["Generala"], "amount": 1}]},
	"poker": {"code": "C04", "name": "Póker", "description": "+1 al multiplicador de cada póker.", "rarity": "common", "family": "category", "scope": "category", "effect": "category_multiplier", "amount": 1,
		"effects": [{"kind": "category_mult", "categories": ["Póker"], "amount": 1}]},
	"even": {"code": "C05", "name": "Pares", "description": "+2 puntos por cada dado par, incluidos los sobrantes.", "rarity": "common", "family": "die", "scope": "own_points", "effect": "even_points", "amount": 2,
		"effects": [{"kind": "die_points_if", "filter": {"parity": "even"}, "amount": 2}]},
	"odd": {"code": "C06", "name": "Impares", "description": "+2 puntos por cada dado impar, incluidos los sobrantes.", "rarity": "common", "family": "die", "scope": "own_points", "effect": "odd_points", "amount": 2,
		"effects": [{"kind": "die_points_if", "filter": {"parity": "odd"}, "amount": 2}]},
	"pair_mult": {"code": "C07", "name": "Par +", "description": "+1 al multiplicador de cada par.", "rarity": "common", "family": "category",
		"effects": [{"kind": "category_mult", "categories": ["Par"], "amount": 1}]},
	"twopair_mult": {"code": "C08", "name": "Doble par +", "description": "+1 al multiplicador de cada doble par.", "rarity": "common", "family": "category",
		"effects": [{"kind": "category_mult", "categories": ["Doble par"], "amount": 1}]},
	"trio_mult": {"code": "C09", "name": "Trío +", "description": "+1 al multiplicador de cada trío.", "rarity": "common", "family": "category",
		"effects": [{"kind": "category_mult", "categories": ["Trío"], "amount": 1}]},
	"pair_pts": {"code": "C10", "name": "Puntos de par", "description": "+10 puntos al anotar un par.", "rarity": "common", "family": "points",
		"effects": [{"kind": "category_points", "categories": ["Par"], "amount": 10}]},
	"twopair_pts": {"code": "C11", "name": "Puntos de doble par", "description": "+14 puntos al anotar un doble par.", "rarity": "common", "family": "points",
		"effects": [{"kind": "category_points", "categories": ["Doble par"], "amount": 14}]},
	"trio_pts": {"code": "C12", "name": "Puntos de trío", "description": "+12 puntos al anotar un trío.", "rarity": "common", "family": "points",
		"effects": [{"kind": "category_points", "categories": ["Trío"], "amount": 12}]},
	"straight_pts": {"code": "C13", "name": "Puntos de escalera", "description": "+16 puntos al anotar una escalera.", "rarity": "common", "family": "points",
		"effects": [{"kind": "category_points", "categories": ["Escalera"], "amount": 16}]},
	"full_pts": {"code": "C14", "name": "Puntos de full", "description": "+18 puntos al anotar un full.", "rarity": "common", "family": "points",
		"effects": [{"kind": "category_points", "categories": ["Full"], "amount": 18}]},
	"poker_pts": {"code": "C15", "name": "Puntos de póker", "description": "+22 puntos al anotar un póker.", "rarity": "common", "family": "points",
		"effects": [{"kind": "category_points", "categories": ["Póker"], "amount": 22}]},
	"generala_pts": {"code": "C16", "name": "Puntos de generala", "description": "+30 puntos al anotar una generala.", "rarity": "common", "family": "points",
		"effects": [{"kind": "category_points", "categories": ["Generala"], "amount": 30}]},
	"flat_mult": {"code": "C17", "name": "+1 mult", "description": "+1 al multiplicador de cada combinación de la mano.", "rarity": "rare", "family": "general",
		"effects": [{"kind": "flat_group_mult", "amount": 1}]},
	"spent": {"code": "C18", "name": "Medalla gastada", "description": "Entra con +40 puntos de mano. Cada dado que tirás le resta 1; a 0 se rompe. La primera tirada tras comprarla es gratis.", "rarity": "rare", "family": "general",
		"state": {"strength": 40, "grace": true},
		"effects": [{"kind": "hand_points", "per": "state", "key": "strength", "amount": 1}, {"kind": "wear", "key": "strength"}]},
	"gold": {"code": "C19", "name": "Medalla de oro", "description": "Permite comprar hasta quedar en -$10. Se vende por $1.", "rarity": "rare", "family": "economy", "price": 10, "resale": 1,
		"effects": [{"kind": "credit", "amount": 10}]},
	"extra_roll_perm": {"code": "C20", "name": "Tirada permanente", "description": "+1 tirada por mano (4 en vez de 3).", "rarity": "legendary", "family": "general",
		"effects": [{"kind": "extra_rolls", "amount": 1}]},
	"free_renewal": {"code": "C21", "name": "Renovación gratis", "description": "La primera renovación de cada visita a la tienda es gratis.", "rarity": "rare", "family": "economy",
		"effects": [{"kind": "free_renewals", "amount": 1}]},
	"metal": {"code": "C22", "name": "Dados de metal", "description": "Por cada dado de metal: +1 punto y +0,5 mult si está en una combinación.", "rarity": "common", "family": "die_type",
		"effects": [{"kind": "die_points_if", "filter": {"material": ["steel", "copper", "gold"]}, "amount": 1}, {"kind": "die_mult_if", "filter": {"material": ["steel", "copper", "gold"]}, "amount": 0.5}]},
	"elemental": {"code": "C23", "name": "Dados elementales", "description": "Por cada dado con elemento: +1 punto y +0,5 mult si está en una combinación.", "rarity": "common", "family": "die_type",
		"effects": [{"kind": "die_points_if", "filter": {"element": "any"}, "amount": 1}, {"kind": "die_mult_if", "filter": {"element": "any"}, "amount": 0.5}]},
	"gems": {"code": "C24", "name": "Gemas", "description": "Por cada dado con gema: +1 punto y +0,5 mult si está en una combinación.", "rarity": "common", "family": "die_type",
		"effects": [{"kind": "die_points_if", "filter": {"shell": "any"}, "amount": 1}, {"kind": "die_mult_if", "filter": {"shell": "any"}, "amount": 0.5}]},
	"straight4": {"code": "C25", "name": "Escaleras de 4", "description": "La escalera se arma con 4 dados (1234, 2345, 3456, 4561); el quinto queda como sobrante.", "rarity": "epic", "family": "rule",
		"effects": [{"kind": "rule", "rule": "straight4"}]},
	"wildcard": {"code": "C26", "name": "Comodín", "description": "El dado que sale 1 funciona como comodín en un grupo y vale el número que imita.", "rarity": "epic", "family": "rule",
		"effects": [{"kind": "rule", "rule": "wildcard"}]},
	"free_reroll": {"code": "C27", "name": "Relanzo libre", "description": "Una vez por mano, relanzar un solo dado no gasta tirada.", "rarity": "epic", "family": "rule",
		"effects": [{"kind": "rule", "rule": "free_reroll"}]},
	"pair_double": {"code": "C28", "name": "Par doble", "description": "Experimental: un par también cuenta como doble par para las medallas.", "rarity": "rare", "family": "rule",
		"effects": [{"kind": "rule", "rule": "pair_double"}]},
	"num_1": {"code": "C29", "name": "Uno", "description": "+5 puntos por cada dado que salga 1.", "rarity": "common", "family": "number",
		"effects": [{"kind": "die_points_if", "filter": {"numbers": [1]}, "amount": 5}]},
	"num_2": {"code": "C30", "name": "Dos", "description": "+5 puntos por cada dado que salga 2.", "rarity": "common", "family": "number",
		"effects": [{"kind": "die_points_if", "filter": {"numbers": [2]}, "amount": 5}]},
	"num_3": {"code": "C31", "name": "Tres", "description": "+5 puntos por cada dado que salga 3.", "rarity": "common", "family": "number",
		"effects": [{"kind": "die_points_if", "filter": {"numbers": [3]}, "amount": 5}]},
	"num_4": {"code": "C32", "name": "Cuatro", "description": "+5 puntos por cada dado que salga 4.", "rarity": "common", "family": "number",
		"effects": [{"kind": "die_points_if", "filter": {"numbers": [4]}, "amount": 5}]},
	"num_5": {"code": "C33", "name": "Cinco", "description": "+5 puntos por cada dado que salga 5.", "rarity": "common", "family": "number",
		"effects": [{"kind": "die_points_if", "filter": {"numbers": [5]}, "amount": 5}]},
	"num_6": {"code": "C34", "name": "Seis", "description": "+5 puntos por cada dado que salga 6.", "rarity": "common", "family": "number",
		"effects": [{"kind": "die_points_if", "filter": {"numbers": [6]}, "amount": 5}]},
	"sixes": {"code": "C35", "name": "Seises", "description": "+1 mult por cada 6 que esté en una combinación.", "rarity": "common", "family": "number",
		"effects": [{"kind": "die_mult_if", "filter": {"numbers": [6]}, "amount": 1}]},
	"first_roll": {"code": "C36", "name": "Primera tirada", "description": "+1 mult si anotás en la primera tirada de la mano.", "rarity": "rare", "family": "rhythm",
		"effects": [{"kind": "cond_mult", "when": "first_roll", "amount": 1}]},
	"unused_rolls": {"code": "C37", "name": "Tiradas sin usar", "description": "+5 puntos de mano por cada tirada que no usaste.", "rarity": "rare", "family": "rhythm",
		"effects": [{"kind": "hand_points", "per": "unused_rolls", "amount": 5}]},
	"last_roll": {"code": "C38", "name": "Última tirada", "description": "+20 puntos de mano si anotás gastando la última tirada.", "rarity": "rare", "family": "rhythm",
		"effects": [{"kind": "hand_points", "per": "last_roll", "amount": 20}]},
	"second_hand": {"code": "C39", "name": "Segunda mano", "description": "+1 mult en la segunda mano del encuentro.", "rarity": "rare", "family": "position",
		"effects": [{"kind": "cond_mult", "when": "second_hand", "amount": 1}]},
	"thermos": {"code": "C40", "name": "Termo", "description": "+0,5 mult por cada nivel de sticker en el termo.", "rarity": "rare", "family": "position",
		"effects": [{"kind": "scaled_mult", "per": "sticker_levels", "amount": 0.5}]},
	"collection": {"code": "C41", "name": "Colección", "description": "+1 mult por cada medalla equipada, incluida esta.", "rarity": "rare", "family": "position",
		"effects": [{"kind": "scaled_mult", "per": "equipped", "amount": 1}]},
	"interest": {"code": "C42", "name": "Interés", "description": "+1 punto de mano por cada $5 de saldo.", "rarity": "rare", "family": "position",
		"effects": [{"kind": "hand_points", "per": "cash_fifth", "amount": 1}]},
	"pocket": {"code": "C43", "name": "Bolsillo", "description": "Capacidad de medallas +2 (ocupa una; neto +1).", "rarity": "rare", "family": "infra",
		"effects": [{"kind": "slots", "passive": 2, "consumable": 0}]},
	"pocket_small": {"code": "C44", "name": "Bolsillo chico", "description": "Capacidad de monedas de un uso +1 (ocupa una ranura de medallas).", "rarity": "rare", "family": "infra",
		"effects": [{"kind": "slots", "passive": 0, "consumable": 1}]},
	"discount": {"code": "C45", "name": "Descuento", "description": "Ofertas y renovaciones de la tienda -20 %.", "rarity": "rare", "family": "infra",
		"effects": [{"kind": "discount", "amount": 0.2}]},
	"tempered_gem": {"code": "C46", "name": "Gema templada", "description": "La primera rotura de cada gema se ignora.", "rarity": "rare", "family": "gem",
		"effects": [{"kind": "gem", "rule": "save_first_break"}]},
	"jeweler": {"code": "C47", "name": "Joyero", "description": "Reparar gemas cuesta la mitad.", "rarity": "common", "family": "gem",
		"effects": [{"kind": "gem", "rule": "repair_half"}]},
	"veteran": {"code": "C48", "name": "Veterana", "description": "+0,5 mult permanente por cada encuentro ganado con ella equipada.", "rarity": "rare", "family": "growth",
		"state": {"wins": 0},
		"effects": [{"kind": "state_mult", "key": "wins", "amount": 0.5}, {"kind": "grow", "key": "wins", "on": "encounter_won", "amount": 1}]},
	"accumulated": {"code": "C49", "name": "Acumulada", "description": "+3 puntos de mano permanentes por cada mano anotada con ella equipada.", "rarity": "common", "family": "growth",
		"state": {"hands": 0},
		"effects": [{"kind": "hand_points", "per": "state", "key": "hands", "amount": 3}, {"kind": "grow", "key": "hands", "on": "hand_scored", "amount": 1}]},
	"streak": {"code": "C50", "name": "Racha", "description": "+0,5 mult por cada mano seguida con combinación; se pierde al anotar sin combinación.", "rarity": "rare", "family": "growth",
		"state": {"streak": 0},
		"effects": [{"kind": "state_mult", "key": "streak", "amount": 0.5}, {"kind": "grow", "key": "streak", "on": "hand_combo", "amount": 1}, {"kind": "grow", "key": "streak", "on": "hand_plain", "reset": true}]},
	"bosshunter": {"code": "C51", "name": "Cazajefes", "description": "+1 mult permanente por cada jefe vencido con ella equipada.", "rarity": "epic", "family": "growth",
		"state": {"bosses": 0},
		"effects": [{"kind": "state_mult", "key": "bosses", "amount": 1}, {"kind": "grow", "key": "bosses", "on": "boss_won", "amount": 1}]},
	"reserve_roll": {"code": "C53", "name": "Tirada de reserva", "description": "+1 tirada en la primera mano de cada encuentro.", "rarity": "rare", "family": "general",
		"effects": [{"kind": "extra_rolls_first", "amount": 1}]},
	"collector": {"code": "C54", "name": "Cobrador", "description": "+$1 al ganar cada encuentro.", "rarity": "rare", "family": "general",
		"effects": [{"kind": "encounter_cash", "amount": 1}]},
	"level_veteran": {"code": "C55", "name": "Veterano de nivel", "description": "+0,25 mult por cada nivel de campaña alcanzado.", "rarity": "rare", "family": "general",
		"effects": [{"kind": "scaled_mult", "per": "campaign_level", "amount": 0.25}]},
	"served": {"code": "C56", "name": "Servida", "description": "+2 mult si anotás en la primera tirada de la mano.", "rarity": "rare", "family": "general",
		"effects": [{"kind": "cond_mult", "when": "first_roll", "amount": 2}]},
	"leftovers": {"code": "C57", "name": "Sobrantes", "description": "+2 puntos de mano por cada dado que quede fuera de una combinación.", "rarity": "rare", "family": "general",
		"effects": [{"kind": "hand_points", "per": "leftover_dice", "amount": 2}]},
	"extra_hand": {"code": "C52", "name": "Mano extra", "description": "3 manos por encuentro en vez de 2.", "rarity": "legendary", "family": "general",
		"effects": [{"kind": "extra_hands", "amount": 1}]},
	"boost": {"code": "U01", "name": "Impulso 1 y 4", "description": "+3 puntos por cada 1 y 4 hasta terminar este encuentro. Se consume.", "rarity": "common", "family": "use", "scope": "own_points", "effect": "boost", "amount": 3, "duration": "encounter", "contexts": ["play"],
		"effects": [{"kind": "impulse", "numbers": [1, 4], "amount": 3}]},
	"roll": {"code": "U02", "name": "Una tirada más", "description": "+1 tirada disponible en la mano actual. Se consume.", "rarity": "common", "family": "use", "scope": "roll_budget", "effect": "extra_roll", "amount": 1, "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_extra_roll", "amount": 1}]},
	"boost_25": {"code": "U03", "name": "Impulso 2 y 5", "description": "+3 puntos por cada 2 y 5 hasta terminar este encuentro. Se consume.", "rarity": "common", "family": "use", "scope": "own_points", "effect": "impulse", "amount": 3, "duration": "encounter", "contexts": ["play"],
		"effects": [{"kind": "impulse", "numbers": [2, 5], "amount": 3}]},
	"boost_36": {"code": "U04", "name": "Impulso 3 y 6", "description": "+3 puntos por cada 3 y 6 hasta terminar este encuentro. Se consume.", "rarity": "common", "family": "use", "scope": "own_points", "effect": "impulse", "amount": 3, "duration": "encounter", "contexts": ["play"],
		"effects": [{"kind": "impulse", "numbers": [3, 6], "amount": 3}]},
	"double_mult": {"code": "U05", "name": "Doble mult", "description": "Duplica el multiplicador de cada combinación de la mano actual. Se consume.", "rarity": "rare", "family": "use", "scope": "multiplier", "effect": "double_mult", "amount": 2, "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_double_mult", "amount": 2}]},
	"free_renewal_use": {"code": "U06", "name": "Renovación gratis", "description": "Una renovación de la tienda sin costo. Se consume.", "rarity": "common", "family": "use", "scope": "economy", "effect": "free_renewal", "amount": 1, "duration": "encounter", "contexts": ["shop"],
		"effects": [{"kind": "use_free_renewal", "amount": 1}]},
	"repair_gem": {"code": "U07", "name": "Reparar gema", "description": "Repara gratis la gema de mayor costo que elijas en la fase de reparación. Se consume.", "rarity": "common", "family": "use", "scope": "gem", "effect": "repair_gem", "amount": 1, "duration": "encounter", "contexts": ["repair"],
		"effects": [{"kind": "use_repair_free", "amount": 1}]},
	"free_reroll_use": {"code": "U08", "name": "Relanzo libre", "description": "Relanzar un solo dado no gasta tirada (una vez). Se consume.", "rarity": "common", "family": "use", "scope": "roll_budget", "effect": "free_reroll", "amount": 1, "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_free_reroll", "amount": 1}]},
	"mult_plus2": {"code": "U10", "name": "Mult +2", "description": "+2 al multiplicador de cada combinación de la mano actual, antes de Doble mult. Se acumula. Se consume.", "rarity": "rare", "family": "use", "scope": "multiplier", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_hand_mult", "amount": 2}]},
	"points_bag": {"code": "U11", "name": "Bolsa de puntos", "description": "+20 puntos planos a la mano actual, fuera de todo multiplicador. Se acumula. Se consume.", "rarity": "common", "family": "use", "scope": "hand", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_hand_points", "amount": 20}]},
	"two_rolls": {"code": "U13", "name": "Dos tiradas más", "description": "+2 tiradas disponibles en la mano actual. Se consume.", "rarity": "epic", "family": "use", "scope": "roll_budget", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_extra_roll", "amount": 2}]},
	"quick_cash": {"code": "U15", "name": "Plata rápida", "description": "+$5 al instante. Solo se usa durante el encuentro, no en la tienda. Se consume.", "rarity": "common", "family": "use", "scope": "economy", "duration": "instant", "contexts": ["play"],
		"effects": [{"kind": "use_cash", "amount": 5}]},
	"visit_discount": {"code": "U16", "name": "Descuento de visita", "description": "Ofertas, renovaciones y paquetes -50 % hasta salir de esta visita; se multiplica con Descuento. No aplica a reparaciones. Se consume.", "rarity": "rare", "family": "use", "scope": "economy", "duration": "visit", "contexts": ["shop"],
		"effects": [{"kind": "use_visit_discount", "amount": 0.5}]},
	"repair_all": {"code": "U17", "name": "Reparar todas", "description": "Repara gratis todas las carcasas rotas en la fase de reparación. Se consume.", "rarity": "epic", "family": "use", "scope": "gem", "duration": "encounter", "contexts": ["repair"],
		"effects": [{"kind": "use_repair_all", "amount": 1}]},
	"even_boost": {"code": "U18", "name": "Impulso par", "description": "+2 puntos por cada 2, 4 y 6 hasta terminar este encuentro. Se acumula con otros impulsos. Se consume.", "rarity": "common", "family": "use", "scope": "own_points", "duration": "encounter", "contexts": ["play"],
		"effects": [{"kind": "impulse", "numbers": [2, 4, 6], "amount": 2}]},
	"reroll_all": {"code": "U09", "name": "Relanzo total", "description": "Relanzás los cinco dados sin gastar tirada: deshace todos los grupos, también los bloqueados. Requiere haber tirado. Cuenta como tirada hecha. Se consume.", "rarity": "rare", "family": "use", "scope": "roll_budget", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_reroll_all", "amount": 1}]},
	"flip_die": {"code": "U12", "name": "Voltear dado", "description": "Elegí un dado suelto ya tirado: pasa a la cara opuesta. No afecta dados fijados por un jefe. Se consume al elegir el dado.", "rarity": "rare", "family": "use", "scope": "die", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_flip_die", "amount": 1}]},
	"boss_shield": {"code": "U14", "name": "Escudo de jefe", "description": "Apaga el poder del jefe durante la mano actual. Solo contra un jefe. Aparece una sola vez por partida. Se consume.", "rarity": "rare", "family": "use", "scope": "boss", "duration": "hand", "contexts": ["play"], "once_per_run": true,
		"effects": [{"kind": "use_boss_shield", "amount": 1}]},
	# C58 va al final: el orden de DATA fija las celdas de las hojas de arte (coin_art.gd) y esta no tiene celda en la de fichas.
	"vendor_gift": {"code": "C58", "name": "El regalo del vendedor", "description": "Las medallas y monedas sueltas de la tienda cuestan $1 menos (mínimo $1). Se acumula: cada copia resta otro $1. No abarata los paquetes ni las renovaciones.", "rarity": "rare", "family": "economy",
		"effects": [{"kind": "coin_discount_flat", "amount": 1}]},
	# Segunda tanda (30/11/2026, tema 1 de «Pendientes para terminar»): solo existen como medallas (sin celda en la hoja de
	# fichas). Elementos y materiales puntuales, números, stickers, jefes y riesgo; después las legendarias por nivel y las icónicas.
	"fire_brazier": {"code": "C59", "name": "Brasero", "description": "+1 mult por cada dado de fuego en la combinación.", "rarity": "common", "family": "element",
		"effects": [{"kind": "die_mult_if", "filter": {"element_is": ["fire"]}, "amount": 1}]},
	"water_sudestada": {"code": "C60", "name": "Sudestada", "description": "El agua suma su +5 con cualquier número, no solo con 1, 2 o 3.", "rarity": "rare", "family": "element",
		"effects": [{"kind": "rule", "rule": "water_any"}]},
	"earth_terruno": {"code": "C61", "name": "Terruño", "description": "La tierra gana +1 más por cada otro dado conservado al relanzar (3 en vez de 2).", "rarity": "common", "family": "element",
		"effects": [{"kind": "earth_gain", "amount": 1}]},
	"wind_pampero": {"code": "C62", "name": "Pampero", "description": "El viento no se reinicia entre manos: conserva lo acumulado hasta terminar el encuentro.", "rarity": "rare", "family": "element",
		"effects": [{"kind": "rule", "rule": "wind_keeps"}]},
	"electric_storm": {"code": "C63", "name": "Tormenta", "description": "Cada dado con electricidad suma +1 mult por cada otro dado con electricidad en la misma combinación.", "rarity": "epic", "family": "element",
		"effects": [{"kind": "electric_link", "amount": 1}]},
	"iron_forge": {"code": "C64", "name": "Herrería", "description": "+4 puntos por cada dado de hierro.", "rarity": "common", "family": "material",
		"effects": [{"kind": "die_points_if", "filter": {"material_is": ["steel"]}, "amount": 4}]},
	"copper_wire": {"code": "C65", "name": "Alambre de cobre", "description": "+1 mult por cada dado de cobre en la combinación.", "rarity": "rare", "family": "material",
		"effects": [{"kind": "die_mult_if", "filter": {"material_is": ["copper"]}, "amount": 1}]},
	"gold_fever": {"code": "C66", "name": "Fiebre del oro", "description": "Al ganar un encuentro, +$1 por cada dado de oro.", "rarity": "rare", "family": "material",
		"effects": [{"kind": "encounter_cash_per_die", "filter": {"material_is": ["gold"]}, "amount": 1}]},
	"wood_quebracho": {"code": "C67", "name": "Quebracho", "description": "La madera no olvida entre manos: lo que recuerda se conserva hasta terminar el encuentro.", "rarity": "epic", "family": "material",
		"effects": [{"kind": "rule", "rule": "wood_keeps"}]},
	"aces": {"code": "C68", "name": "Ases", "description": "+1 mult por cada 1 en la combinación.", "rarity": "common", "family": "number",
		"effects": [{"kind": "die_mult_if", "filter": {"numbers": [1]}, "amount": 1}]},
	"lucky_number": {"code": "C69", "name": "Número de la suerte", "description": "Al empezar cada encuentro sale un número del 1 al 6. Cada dado con ese número en la combinación suma +1,5 mult.", "rarity": "rare", "family": "number",
		"effects": [{"kind": "die_mult_if", "filter": {"lucky": true}, "amount": 1.5}]},
	"long_brew": {"code": "C70", "name": "Cebada larga", "description": "+4 puntos por cada nivel del sticker de la categoría que anotás.", "rarity": "common", "family": "sticker",
		"effects": [{"kind": "sticker_points", "amount": 4}]},
	"yerba": {"code": "C71", "name": "Yerba", "description": "Cada 3 manos anotadas con la misma categoría, su sticker del termo sube un nivel (si no tenía, recibe el nivel 1).", "rarity": "epic", "family": "sticker",
		"effects": [{"kind": "sticker_growth", "every": 3}],
		"state": {"pair_loose": 0, "trio": 0, "straight": 0, "full": 0, "poker": 0, "generala": 0}},
	"fans": {"code": "C72", "name": "Hinchada", "description": "Contra un jefe, +1 mult a la combinación.", "rarity": "common", "family": "boss",
		"effects": [{"kind": "cond_mult", "when": "boss", "amount": 1}]},
	"counterpower": {"code": "C73", "name": "Contrapoder", "description": "En la primera mano de cada encuentro con jefe, su poder queda apagado.", "rarity": "epic", "family": "boss",
		"effects": [{"kind": "boss_first_hand_off", "amount": 1}]},
	"on_credit": {"code": "C74", "name": "Fiado", "description": "+2 mult a la combinación. Cada mano anotada te cobra $2 (si no tenés, no cobra).", "rarity": "rare", "family": "risk",
		"effects": [{"kind": "flat_group_mult", "amount": 2}, {"kind": "hand_cost", "amount": 2}]},
	"all_or_nothing": {"code": "C75", "name": "Todo o nada", "description": "Si anotás escalera, full, póker o generala, la mano vale el doble. Con cualquier otra categoría, vale la mitad.", "rarity": "epic", "family": "risk",
		"effects": [{"kind": "gamble", "categories": ["Escalera", "Full", "Póker", "Generala"], "win": 2.0, "lose": 0.5}]},
	"napa": {"code": "C76", "name": "Ñapa", "description": "Las medallas y monedas sueltas de la tienda cuestan la mitad.", "rarity": "legendary", "family": "economy",
		"effects": [{"kind": "coin_discount_rate", "amount": 0.5}]},
	"eternal_brewer": {"code": "C77", "name": "Cebador eterno", "description": "Los stickers del termo cuentan el doble de niveles.", "rarity": "legendary", "family": "sticker",
		"effects": [{"kind": "rule", "rule": "sticker_double"}]},
	"full_moon": {"code": "C78", "name": "Luna llena", "description": "Cada 6 suma +6 puntos (vale 12) y +1 mult si está en la combinación.", "rarity": "legendary", "family": "number",
		"effects": [{"kind": "die_points_if", "filter": {"numbers": [6]}, "amount": 6}, {"kind": "die_mult_if", "filter": {"numbers": [6]}, "amount": 1}]},
	"the_house": {"code": "C79", "name": "La casa", "description": "La mano vale ×1,5.", "rarity": "legendary", "family": "general",
		"effects": [{"kind": "hand_factor", "amount": 1.5}]},
	"orbit": {"code": "C80", "name": "Órbita", "description": "+0,5 mult por cada categoría distinta que anotaste en la partida.", "rarity": "legendary", "family": "growth",
		"effects": [{"kind": "scaled_mult", "per": "run_categories", "amount": 0.5}]},
	"instant": {"code": "C81", "name": "Instante", "description": "Las tiradas que no usás en una mano pasan a la mano siguiente del mismo encuentro.", "rarity": "legendary", "family": "rhythm",
		"effects": [{"kind": "carry_rolls", "key": "saved", "amount": 1}], "state": {"saved": 0}},
	"all_seeing_eye": {"code": "C82", "name": "Ojo que todo lo ve", "description": "Ningún jefe puede prohibir la generala, y la generala vale el doble de mult.", "rarity": "legendary", "family": "rule",
		"effects": [{"kind": "rule", "rule": "generala_free"}, {"kind": "category_factor", "categories": ["Generala"], "amount": 2.0}]},
	# Icónicas (una por vaso): nombres provisionales hasta que el autor traiga las referencias. Como mucho una equipada.
	"icon_debut": {"code": "C83", "name": "Obelisco", "description": "Icónica (vaso de cuero). El mult de la combinación se eleva al cuadrado.", "rarity": "iconic", "family": "iconic",
		"effects": [{"kind": "mult_square"}]},
	"icon_elements": {"code": "C84", "name": "Asado", "description": "Icónica (Brasas). El efecto de cada elemento cuenta tres veces.", "rarity": "iconic", "family": "iconic",
		"effects": [{"kind": "component_factor", "target": "element", "factor": 3}]},
	"icon_materials": {"code": "C85", "name": "Copa del mundo", "description": "Icónica (Barril). El efecto de cada material cuenta tres veces.", "rarity": "iconic", "family": "iconic",
		"effects": [{"kind": "component_factor", "target": "material", "factor": 3}]},
	"icon_electrician": {"code": "C86", "name": "Tango", "description": "Icónica (Bobina). +1 mult y +0,5× mult por cada gema, material y elemento de los dados de la combinación.", "rarity": "iconic", "family": "iconic",
		"effects": [{"kind": "modifier_mult", "amount": 1, "factor": 0.5}]},
	"icon_mixed": {"code": "C87", "name": "Mate", "description": "Icónica (Remendado). +1× mult por cada elemento distinto y cada material distinto en la combinación.", "rarity": "iconic", "family": "iconic",
		"effects": [{"kind": "variety_factor", "factor": 1}]},
	# Medallas de sinergia (tema 7, 01/12/2026): bloqueadas; cada una la desbloquea un logro de sinergias.
	"syn_affinity": {"code": "C88", "name": "Afinidad", "description": "+3 puntos por cada sinergia activa en la combinación.", "rarity": "common", "family": "synergy",
		"effects": [{"kind": "synergy_points", "amount": 3}]},
	"syn_forge": {"code": "C89", "name": "Fragua", "description": "Las sinergias entre dados del hierro (Temple y Veta) se activan con un solo dado.", "rarity": "rare", "family": "synergy",
		"effects": [{"kind": "rule", "rule": "solo_steel"}]},
	"syn_cable": {"code": "C90", "name": "Cable pelado", "description": "Las sinergias entre dados del cobre (Soldadura y Descarga a tierra) se activan con un solo dado.", "rarity": "rare", "family": "synergy",
		"effects": [{"kind": "rule", "rule": "solo_copper"}]},
	"syn_goldsmith": {"code": "C91", "name": "Orfebre", "description": "Las sinergias entre dados del oro (Batea y Yacimiento) se activan con un solo dado.", "rarity": "rare", "family": "synergy",
		"effects": [{"kind": "rule", "rule": "solo_gold"}]},
	"syn_carpenter": {"code": "C92", "name": "Carpintero", "description": "Las sinergias entre dados de la madera (Riego y Rayo) se activan con un solo dado.", "rarity": "rare", "family": "synergy",
		"effects": [{"kind": "rule", "rule": "solo_wood"}]},
	"syn_stove": {"code": "C93", "name": "Fogón", "description": "En un dado con sinergia de fuego, el fuego se activa con cualquier número.", "rarity": "common", "family": "synergy",
		"effects": [{"kind": "rule", "rule": "fire_any_syn"}]},
	"syn_cistern": {"code": "C94", "name": "Aljibe", "description": "En un dado con sinergia de agua, el agua se activa con cualquier número.", "rarity": "common", "family": "synergy",
		"effects": [{"kind": "rule", "rule": "water_any_syn"}]},
	"syn_rod": {"code": "C95", "name": "Pararrayos", "description": "En un dado con sinergia de electricidad, la electricidad cuenta una coincidencia de más.", "rarity": "rare", "family": "synergy",
		"effects": [{"kind": "rule", "rule": "elec_extra_syn"}]},
	"syn_furrow": {"code": "C96", "name": "Surco", "description": "Las sinergias entre dados de la tierra cuentan también los dados sobrantes para armar la pareja.", "rarity": "common", "family": "synergy",
		"effects": [{"kind": "rule", "rule": "earth_leftover_syn"}]},
	"syn_whirl": {"code": "C97", "name": "Remolino", "description": "En un dado con sinergia de viento, cada relanzamiento propio cuenta dos veces.", "rarity": "rare", "family": "synergy",
		"effects": [{"kind": "rule", "rule": "wind_double_syn"}]},
	"syn_chain": {"code": "C98", "name": "Reacción en cadena", "description": "Con 3 o más sinergias activas en la combinación, ×1,5 mult.", "rarity": "epic", "family": "synergy",
		"effects": [{"kind": "synergy_factor", "minimum": 3, "factor": 1.5}]},
	"syn_alchemist": {"code": "C99", "name": "Alquimista", "description": "+1 mult por cada sinergia activa en la combinación.", "rarity": "epic", "family": "synergy",
		"effects": [{"kind": "synergy_mult", "amount": 1}]},
	# Maestría (tema 8, 02/12/2026): una por grupo, bloqueada hasta anotar 50 veces ese grupo en la partida guardada.
	# Cada una potencia algo que ninguna otra medalla tocaba. Montos provisionales (tema 6).
	"mastery_pair": {"code": "C100", "name": "Yunta", "description": "La recompensa de cada rival ofrece 3 opciones en vez de 2.", "rarity": "epic", "family": "mastery",
		"effects": [{"kind": "reward_options", "amount": 1}]},
	"mastery_twopair": {"code": "C101", "name": "Espejo", "description": "Las mejoras de número de los dados de la combinación cuentan el doble.", "rarity": "epic", "family": "mastery",
		"effects": [{"kind": "number_factor", "amount": 1}]},
	"mastery_trio": {"code": "C102", "name": "Tercero en discordia", "description": "Al saltear un rival, la ventaja se cobra dos veces.", "rarity": "epic", "family": "mastery",
		"effects": [{"kind": "skip_rounds", "amount": 1}]},
	"mastery_straight": {"code": "C103", "name": "Escalafón", "description": "El cobro por exceso de puntos vale el doble y no tiene tope.", "rarity": "epic", "family": "mastery",
		"effects": [{"kind": "excess_factor", "amount": 1}]},
	"mastery_full": {"code": "C104", "name": "Casa llena", "description": "Cada mano sin usar paga $5 en vez de $2 al cobrar.", "rarity": "epic", "family": "mastery",
		"effects": [{"kind": "unused_hand_cash", "amount": 3}]},
	"mastery_poker": {"code": "C105", "name": "Mazo marcado", "description": "Los paquetes de stickers traen una opción más para elegir.", "rarity": "epic", "family": "mastery",
		"effects": [{"kind": "pack_options", "amount": 1}]},
	"mastery_generala": {"code": "C106", "name": "Medalla en blanco", "description": "Tocala en la mesa: copia al azar una de tus medallas (no icónica) y queda convertida en ella.", "rarity": "epic", "family": "mastery",
		"effects": [{"kind": "blank_copy", "amount": 1}]},
	# Calavera (tema 8): se desbloquea al perder 10 partidas.
	"skull": {"code": "C107", "name": "Calavera", "description": "Si un encuentro se termina sin llegar al objetivo, se rompe y te da una mano más.", "rarity": "rare", "family": "risk",
		"effects": [{"kind": "survive", "amount": 1}]},
	# Monedas de un uso de la segunda tanda.
	"downpour": {"code": "U19", "name": "Chaparrón", "description": "En esta mano, el agua suma su +5 con cualquier número. Se consume.", "rarity": "common", "family": "use", "scope": "element", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_hand_flag", "flag": "water_any"}]},
	"clod": {"code": "U20", "name": "Terrón", "description": "En esta mano, la tierra gana el doble en cada relanzamiento. Usala antes de relanzar. Se consume.", "rarity": "common", "family": "use", "scope": "element", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_hand_flag", "flag": "earth_double"}]},
	"file_up": {"code": "U21", "name": "Lima", "description": "Elegí un dado suelto ya tirado: su número sube 1 (el 6 queda en 6). Se consume al elegir el dado.", "rarity": "common", "family": "use", "scope": "die", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_face_up", "amount": 1}]},
	"tip": {"code": "U22", "name": "Propina", "description": "+$1 por cada medalla equipada. Solo durante el encuentro. Se consume.", "rarity": "common", "family": "use", "scope": "economy", "duration": "instant", "contexts": ["play"],
		"effects": [{"kind": "use_cash_per_medal", "amount": 1}]},
	"infusion": {"code": "U23", "name": "Infusión", "description": "Elegí un dado sin elemento: gana un elemento al azar para siempre. Se consume al elegir el dado.", "rarity": "rare", "family": "use", "scope": "die", "duration": "run", "contexts": ["play"],
		"effects": [{"kind": "use_add_element", "amount": 1}]},
	"lent_sticker": {"code": "U24", "name": "Sticker prestado", "description": "En esta mano, el sticker de la categoría que anotes cuenta un nivel más (si no tenés, cuenta como nivel 1). Se consume.", "rarity": "rare", "family": "use", "scope": "sticker", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_hand_flag", "flag": "sticker_plus"}]},
	"wild_once": {"code": "U25", "name": "Comodín de un uso", "description": "En esta mano, el dado que sale 1 funciona como comodín. Se consume.", "rarity": "rare", "family": "use", "scope": "rule", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_hand_flag", "flag": "wildcard"}]},
	"double_or_nothing": {"code": "U26", "name": "Doble o nada", "description": "En esta mano: si anotás full, póker o generala, vale el doble; si no, vale la mitad. Se consume.", "rarity": "rare", "family": "use", "scope": "hand", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_hand_flag", "flag": "double_or_nothing"}]},
	"set_six": {"code": "U27", "name": "Al seis", "description": "Elegí un dado suelto ya tirado: pasa a 6. No afecta dados fijados por un jefe. Se consume al elegir el dado.", "rarity": "epic", "family": "use", "scope": "die", "duration": "hand", "contexts": ["play"],
		"effects": [{"kind": "use_set_face", "amount": 6}]},
	"second_chance": {"code": "U28", "name": "Segunda oportunidad", "description": "+1 mano en este encuentro. Aparece una sola vez por partida. Se consume.", "rarity": "epic", "family": "use", "scope": "hand", "duration": "encounter", "contexts": ["play"], "once_per_run": true,
		"effects": [{"kind": "use_extra_hand", "amount": 1}]}
}

## Hand flags de las monedas de un uso que se comportan como una regla durante la mano (Comodín de un uso, Chaparrón…).
const HAND_FLAGS = ["water_any", "earth_double", "sticker_plus", "wildcard", "double_or_nothing"]
## Categorías que ganan con Doble o nada (U26).
const DOUBLE_OR_NOTHING_WINS = ["Full", "Póker", "Generala"]

static func definition(id: String) -> Dictionary:
	if not DATA.has(id): return {}
	var source: Dictionary = DATA[id]
	var result: Dictionary = source.duplicate(true)
	var consumable: bool = source.code.begins_with("U")
	var prices: Array = (CONSUMABLE_PRICES if consumable else PASSIVE_PRICES)[source.rarity]
	result.type = "consumable" if consumable else "passive"
	result.scope = source.get("scope", "hand")
	result.trigger = "use" if consumable else "score"
	result.duration = source.get("duration", "equipped")
	result.effect = source.get("effect", source.effects[0].kind)
	result.amount = source.get("amount", source.effects[0].get("amount", 0))
	result.price = source.get("price", prices[0])
	result.resale = source.get("resale", prices[1])
	result.use_contexts = source.get("contexts", []).duplicate()
	result.id = id
	result.provisional_economy = true
	return result

## Monedas que aparecen una sola vez por partida (cuenta al generarse la oferta).
static func once_per_run(id: String) -> bool:
	return DATA.get(id, {}).get("once_per_run", false)

static func stackable(id: String) -> bool:
	return id in STACKABLE

static func locked(id: String) -> bool:
	return id in LOCKED

## Monedas que piden elegir un dado al usarse.
static func targeted(id: String) -> bool:
	return not effects(id).is_empty() and effects(id)[0].kind in ["use_flip_die", "use_face_up", "use_add_element", "use_set_face"]

## Icónicas: como mucho una equipada (30/11/2026).
static func iconic(id: String) -> bool:
	return rarity_of(id) == "iconic"

static func _iconic_conflict(equipped_ids: Array, incoming_id: String) -> bool:
	return iconic(incoming_id) and equipped_ids.any(func(other): return iconic(other))

static func catalog() -> Dictionary:
	var result: Dictionary = {}
	for id in DATA: result[id] = definition(id)
	return result

## «medalla» (pasiva, queda equipada) o «moneda» (de un uso). Es el nombre que ve quien juega; el código las llama coin.
static func noun(id: String) -> String:
	return "moneda" if id in CONSUMABLES else "medalla"

## Qué quedaría sin lugar al sacar esta pieza: solo Bolsillo chico quita ranuras de monedas de un uso.
static func overflow_noun(id: String) -> String:
	return "monedas" if id == "pocket_small" else "medallas"

static func rarity_of(id: String) -> String:
	return DATA.get(id, {}).get("rarity", "common")

static func effects(id: String) -> Array:
	return DATA.get(id, {}).get("effects", [])

static func initial_state(id: String) -> Dictionary:
	return DATA.get(id, {}).get("state", {}).duplicate(true)

static func valid_state(id: String, state: Variant) -> bool:
	# Shape and ranges only: same keys as the definition's initial state.
	if not state is Dictionary: return false
	var base := initial_state(id)
	if state.size() != base.size(): return false
	for key in base:
		if not state.has(key) or typeof(state[key]) != typeof(base[key]): return false
		if base[key] is int and (state[key] < 0 or state[key] > 1000000): return false
	return true

static func empty_inventory() -> Dictionary:
	return {"equipped": [], "consumables": [], "shared_capacity": BASE_SHARED, "consumable_capacity": BASE_CONSUMABLE}

static func capacity(equipped_ids: Array) -> Dictionary:
	var shared := BASE_SHARED
	var stored := BASE_CONSUMABLE
	for id in equipped_ids:
		for effect in effects(id):
			if effect.kind == "slots":
				shared += int(effect.passive)
				stored += int(effect.consumable)
	return {"shared": shared, "consumable": stored}

static func refresh_capacity(inventory: Dictionary) -> void:
	var limits := capacity(ids(inventory.equipped))
	inventory.shared_capacity = limits.shared
	inventory.consumable_capacity = limits.consumable

static func instance(id: String, serial: int) -> Dictionary:
	return {"instance_id": serial, "coin_id": id, "state": initial_state(id)}

static func ids(instances: Array) -> Array:
	var result: Array = []
	for item in instances: result.append(item.coin_id)
	return result

static func can_store(inventory: Dictionary, id: String) -> bool:
	var data := definition(id)
	if data.is_empty(): return false
	if data.type in ["passive", "active"]:
		return inventory.equipped.size() < inventory.shared_capacity and (stackable(id) or id not in ids(inventory.equipped)) and not _iconic_conflict(ids(inventory.equipped), id)
	return data.type == "consumable" and inventory.consumables.size() < inventory.consumable_capacity

static func can_remove(inventory: Dictionary, id: String) -> bool:
	# A slot coin cannot be sold while the remaining coins would overflow its capacity.
	var remaining := ids(inventory.equipped)
	if id in remaining: remaining.erase(id)
	var limits := capacity(remaining)
	var passives_after: int = remaining.size()
	return passives_after <= limits.shared and inventory.consumables.size() <= limits.consumable

## Reemplazo del paquete: sale la moneda `instance_id` y entra `incoming_id`, del mismo tipo (pasiva por pasiva, de un uso por de un uso).
## La capacidad se calcula con la moneda que entra: Bolsillo y Bolsillo chico no salen si quedarían más monedas que ranuras.
static func can_replace(inventory: Dictionary, instance_id: int, incoming_id: String) -> bool:
	var incoming := definition(incoming_id)
	if incoming.is_empty(): return false
	var passive: bool = incoming.type in ["passive", "active"]
	var equipped: Array = inventory.equipped.duplicate()
	var consumables: Array = inventory.consumables.duplicate()
	var source: Array = equipped if passive else consumables
	var found := false
	for i in range(source.size()):
		if source[i].instance_id == instance_id:
			source.remove_at(i)
			found = true
			break
	if not found: return false
	if passive:
		if incoming_id in ids(equipped) and not stackable(incoming_id): return false
		if _iconic_conflict(ids(equipped), incoming_id): return false
		equipped.append(instance(incoming_id, 0))
	else: consumables.append(instance(incoming_id, 0))
	var limits := capacity(ids(equipped))
	return equipped.size() <= limits.shared and consumables.size() <= limits.consumable

static func can_use(id: String, context: String) -> bool:
	var data := definition(id)
	return not data.is_empty() and context in data.use_contexts

static func state_of(instances: Array) -> Dictionary:
	var result: Dictionary = {}
	for item in instances: result[item.coin_id] = item.state
	return result

static func advance(instances: Array, event: String) -> void:
	# Counters advance when the event closes and pay from the next one. Boss suspension never blocks them.
	for item in instances:
		for effect in effects(item.coin_id):
			if effect.kind != "grow" or effect.on != event: continue
			if effect.get("reset", false): item.state[effect.key] = 0
			else: item.state[effect.key] = int(item.state[effect.key]) + int(effect.amount)
