extends Control
## Ícono de un logro (tema 4, 30/11/2026): medalla con borde de oro colgada de una cinta celeste y blanca. Hoja
## logros-v1.png, celdas de 32 × 46 px lógicos en el orden de IDS (tools/art/make_logros_v1.py). Se dibuja centrado a
## escala entera. Un logro que falta se ve en silueta oscura (`earned = false`).
## Una prueba compara IDS con Achievements.ids(): un logro nuevo hace fallar la suite hasta que tenga celda.
const SHEET = preload("res://assets/art/pixel-v3/logros-v1.png")
const COLUMNS := 10
const CELL := Vector2(32, 46)
const IDS = [
	"level_3", "level_5", "level_7", "atheist", "endless_14", "endless_21", "level_1_bosses", "level_2_bosses",
	"level_3_bosses", "level_4_bosses", "level_5_bosses", "level_6_bosses", "level_7_bosses", "all_bosses",
	"seed_classic", "seed_elements", "seed_materials", "seed_electrician", "seed_mixed", "five_fire", "five_water",
	"five_electricity", "five_earth", "five_wind", "five_steel", "five_copper", "five_gold", "five_wood",
	"sixes_generala", "served_generala", "full_notebook", "synergy_first", "synergy_steel", "synergy_copper",
	"synergy_gold", "synergy_wood", "synergy_fire", "synergy_water", "synergy_electricity", "synergy_earth",
	"synergy_wind", "synergy_three", "synergy_all", "mastery_pair", "mastery_twopair", "mastery_trio",
	"mastery_straight", "mastery_full", "mastery_poker", "mastery_generala", "mastery_all", "losses_10", "skull_7",
	"tutorial_completed"]
## Silueta de lo que todavía no se consiguió: el dibujo queda oscuro, sin color.
const LOCKED_TINT := Color(0.16, 0.17, 0.22, 0.95)

var achievement_id := "level_3"
var earned := true

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

static func region(id: String) -> Rect2:
	var index: int = IDS.find(id)
	return Rect2(Vector2(index % COLUMNS, int(index / float(COLUMNS))) * CELL, CELL)

## Centrado, a la escala entera más grande que entra en el rectángulo.
static func drawn_rect(area: Vector2) -> Rect2:
	var factor := maxf(1.0, floorf(minf(area.x / CELL.x, area.y / CELL.y)))
	var drawn := CELL * factor
	return Rect2(((area - drawn) / 2.0).round(), drawn)

func _draw() -> void:
	if achievement_id not in IDS: return
	draw_texture_rect_region(SHEET, drawn_rect(size), region(achievement_id), Color.WHITE if earned else LOCKED_TINT)
