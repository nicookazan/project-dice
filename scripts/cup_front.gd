extends Control
## Pared delantera del vaso de la jugada (tema 5): el cuadro del momento de su hoja, a tamaño de juego (×2), para que
## los dados que entran (CupEntry) o se sacuden (CupThrow) queden detrás. Sigue el reloj del fondo: `clock` al crearse
## y avanza solo si `running` (en la tirada lo mueve CupThrow cuadro por cuadro). Solo presentación.
const Cups = preload("res://scripts/cups.gd")

var cup_id := "classic"
var clock := 0.0
var animated := true
var calm := false
var running := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Cups.FRAME * 2.0

## `cup`: {"kind", "clock", "animated", "calm"} (lo arma main.gd con el vaso de la jugada y el reloj del fondo).
func configure(cup: Dictionary) -> void:
	cup_id = cup.get("kind", "classic")
	clock = float(cup.get("clock", 0.0))
	animated = bool(cup.get("animated", true))
	calm = bool(cup.get("calm", false))
	queue_redraw()

func _process(delta: float) -> void:
	if running and animated and Cups.animated(cup_id):
		clock += delta
		queue_redraw()

func _draw() -> void:
	var shown := Cups.front_frame(cup_id, clock, animated, calm)
	draw_texture_rect_region(shown.texture, Rect2(Vector2.ZERO, Cups.FRAME * 2.0), shown.region)
