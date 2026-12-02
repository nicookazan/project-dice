extends Control
## One illustration shared by shop offers, pack contents and the thermos.
## Pixel art (TX8, D17): the glossy decal (style 0) up to level 9 and the golden rim (style 1) from level 10.
## Since 28/11/2026 every category has its own silhouette («con onda»: pill, triangle, ramp, banner, shield, star).
## stickers-grande-v5.png: 6 × 2 cells of 64×64 logical px (row = style), always drawn at an integer scale.
## On the thermos each column is compressed along the cylinder and shaded in three flat steps, never smooth gradients.
const SHEET = preload("res://assets/art/pixel-v3/stickers-grande-v5.png")
const GOLD_FROM_LEVEL := 10
const IDS = ["pair_loose", "trio", "straight", "full", "poker", "generala"]
const CELL := 64
## Logical px that fill the requested rect (the size every screen was laid out for): the longest silhouettes stick out
## a few px per side instead of being squeezed.
const FOOTPRINT := 52
## On the thermos every sticker has its own fixed spot, as if stuck on by hand: once earned it is pasted there and
## never moves when more arrive. Center in thermos space (144 px wide, axis 86) and tilt in degrees counterclockwise;
## the tilt is baked into stickers-termo-v5.png (tools/art/make_stickers_v5.py reads these spots and checks that no
## silhouette covers another).
const THERMOS_SHEET = preload("res://assets/art/pixel-v3/stickers-termo-v5.png")
const THERMOS_CELL := 31
const THERMOS_SPOTS = {
	"pair_loose": [Vector2(64, 122), -8.0], "trio": [Vector2(108, 134), 15.0], "straight": [Vector2(62, 168), 4.0],
	"full": [Vector2(104, 184), -14.0], "poker": [Vector2(68, 214), 18.0], "generala": [Vector2(108, 232), -5.0]}
var sticker_id := "trio"
var level := 1

## 0 = glossy decal (levels 1 to 9), 1 = golden rim (level 10 and up).
static func style_for_level(level_value: int) -> int:
	return 1 if level_value >= GOLD_FROM_LEVEL else 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

static func surface_point(point: Vector2, axis: float, radius: float) -> Vector2:
	if radius <= 0: return point
	var angle := (point.x - axis) / radius
	return Vector2(axis + sin(angle) * radius, point.y)

static func _snap(value: float) -> float:
	return roundf(value / 2.0) * 2.0

## The sticker's 38×38 core on the thermos on the thermos (thermos space), used for hit areas and the paste flight.
static func thermos_rect(id: String) -> Rect2:
	var spot: Array = THERMOS_SPOTS.get(id, THERMOS_SPOTS.trio)
	return Rect2(spot[0] - Vector2(19, 19), Vector2(38, 38))

## Tilt in radians for a Control (clockwise positive), matching the baked art.
static func thermos_tilt(id: String) -> float:
	var spot: Array = THERMOS_SPOTS.get(id, THERMOS_SPOTS.trio)
	return deg_to_rad(-spot[1])

## Draws the tilted sticker at its fixed spot on a thermos whose top-left is `origin`, compressing columns along the
## cylinder like draw_sticker. Snapping is relative to the thermos so every logical pixel lands on its 2×2 grid.
static func draw_on_thermos(canvas: CanvasItem, origin: Vector2, id: String, axis := 86.0, radius := 46.0, level_value := 1) -> void:
	var index: int = IDS.find(id)
	if index < 0: index = 1
	var spot: Array = THERMOS_SPOTS.get(id, THERMOS_SPOTS.trio)
	var side := THERMOS_CELL * 2.0
	var style := style_for_level(level_value)
	var top := _snap(spot[0].y - side / 2.0)
	var left0: float = spot[0].x - side / 2.0
	for column in range(THERMOS_CELL):
		var left := left0 + column * 2.0
		var x0 := _snap(surface_point(Vector2(left, 0), axis, radius).x)
		var x1 := _snap(surface_point(Vector2(left + 2.0, 0), axis, radius).x)
		if x1 <= x0: continue
		var angle := absf(((left + 1.0) - axis) / radius)
		var shade := 1.0
		if angle > 0.95: shade = 0.62
		elif angle > 0.65: shade = 0.8
		canvas.draw_texture_rect_region(THERMOS_SHEET, Rect2(origin + Vector2(x0, top), Vector2(x1 - x0, side)), Rect2(index * THERMOS_CELL + column, style * THERMOS_CELL, 1, THERMOS_CELL), Color(shade, shade, shade))

## Thermos space (the ring textures and the thermos art share it).
const THERMOS_SPACE := Vector2i(144, 350)
const RING_GOLD := Color8(255, 224, 120)

## Gold outline (2 px, following the silhouette) of the sticker exactly as draw_on_thermos lays it on the thermos,
## in thermos space. Built from stickers-termo-v5.png, so it always matches the current shapes and tilts.
static func thermos_ring(id: String, level_value := 1, axis := 86.0, radius := 46.0) -> Image:
	var sheet := THERMOS_SHEET.get_image()
	if sheet.is_compressed(): sheet.decompress()
	var index: int = IDS.find(id)
	if index < 0: index = 1
	var spot: Array = THERMOS_SPOTS.get(id, THERMOS_SPOTS.trio)
	var side := THERMOS_CELL * 2.0
	var style := style_for_level(level_value)
	var top := int(_snap(spot[0].y - side / 2.0))
	var left0: float = spot[0].x - side / 2.0
	var w := THERMOS_SPACE.x
	var h := THERMOS_SPACE.y
	var mask := PackedByteArray()
	mask.resize(w * h)
	for column in range(THERMOS_CELL):
		var left := left0 + column * 2.0
		var x0 := int(_snap(surface_point(Vector2(left, 0), axis, radius).x))
		var x1 := int(_snap(surface_point(Vector2(left + 2.0, 0), axis, radius).x))
		if x1 <= x0: continue
		for row in range(THERMOS_CELL):
			if sheet.get_pixel(index * THERMOS_CELL + column, style * THERMOS_CELL + row).a <= 0.0: continue
			for y in range(top + row * 2, top + row * 2 + 2):
				for x in range(x0, x1):
					if x >= 0 and x < w and y >= 0 and y < h: mask[y * w + x] = 1
	# Two steps of a cross-shaped dilation (same as the other rings of the bar), minus the sticker itself.
	var grown := mask
	for step in 2:
		var next := grown.duplicate()
		for y in h:
			for x in w:
				if grown[y * w + x] == 1: continue
				if (x > 0 and grown[y * w + x - 1] == 1) or (x < w - 1 and grown[y * w + x + 1] == 1) or (y > 0 and grown[(y - 1) * w + x] == 1) or (y < h - 1 and grown[(y + 1) * w + x] == 1): next[y * w + x] = 1
		grown = next
	var ring := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for i in w * h:
		if grown[i] == 1 and mask[i] == 0: ring.set_pixel(i % w, i / w, RING_GOLD)
	return ring

## Where the whole cell lands for a requested rect: centered, at the integer scale closest to FOOTPRINT filling it.
static func big_rect(rect: Rect2) -> Rect2:
	var factor := maxf(1.0, roundf(minf(rect.size.x, rect.size.y) / FOOTPRINT))
	var side := Vector2.ONE * CELL * factor
	return Rect2((rect.get_center() - side / 2.0).round(), side)

static func draw_sticker(canvas: CanvasItem, rect: Rect2, id: String, level_value := 1) -> void:
	var index: int = IDS.find(id)
	if index < 0: index = 1
	canvas.draw_texture_rect_region(SHEET, big_rect(rect), Rect2(index * CELL, style_for_level(level_value) * CELL, CELL, CELL))

func _draw() -> void:
	draw_sticker(self, Rect2(Vector2.ZERO, size), sticker_id, level)
