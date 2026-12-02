extends Button

## Zona clicable no rectangular (en coordenadas del botón); vacía = el rectángulo entero.
var hit_polygon := PackedVector2Array()

func _has_point(point: Vector2) -> bool:
	if hit_polygon.is_empty(): return Rect2(Vector2.ZERO, size).has_point(point)
	return Geometry2D.is_point_in_polygon(point, hit_polygon)

func _get_tooltip(_at_position: Vector2) -> String:
	return "" # The shared fixed description panel reads tooltip_text.

func _make_custom_tooltip(text: String) -> Object:
	if text.strip_edges().is_empty(): return null
	return preload("res://scripts/item_tooltip.gd").content(text)
