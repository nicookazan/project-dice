extends Control
## Un vaso dibujado solo (pantalla «Elegí un vaso»): el cuadro animado de su hoja a tamaño de juego (×2), o su silueta
## oscura si está bloqueado. Solo presentación: usa su propio reloj, nunca el azar de la jugada.
const Cups = preload("res://scripts/cups.gd")

var cup_id := "classic"
var locked := false
var animated := true
var calm := false
var seconds := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Cups.FRAME * 2.0
	size = Cups.FRAME * 2.0

func _process(delta: float) -> void:
	if animated and not locked and Cups.animated(cup_id):
		seconds += delta
		queue_redraw()

func _draw() -> void:
	var shown := Cups.frame(cup_id, seconds, animated and not locked, calm)
	var tint := Color(0.09, 0.08, 0.09, 0.92) if locked else Color.WHITE
	draw_texture_rect_region(shown.texture, Rect2(Vector2.ZERO, Cups.FRAME * 2.0), shown.region, tint)
