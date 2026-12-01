extends Control
## Animaciones de las sinergias en la mesa (tema 7, bocetos aprobados el 01/12/2026, tools/art/bocetos-sinergias/
## anim_elementos.py). Cada elemento tiene su chispa (mismo dado) y su conexión (entre dados del grupo armado):
## - fuego: brasas que suben / una mecha que se quema de un dado al otro;
## - agua: gotas que caen y salpican / una corriente en onda;
## - electricidad: un rayito en una esquina / un arco quebrado;
## - tierra: piedritas que rebotan con polvo / una raíz que crece por el paño;
## - viento: un remolino alrededor del dado / ráfagas en curva.
## El material pone el acento (el punto de salida de la conexión, alguna chispa, la cola del remolino).
## Todo se dibuja en la grilla de 2 px del pixel art. Con «Reducir movimiento», velocidad 0 o «Reducir destellos» queda
## quieto: un contorno punteado en el dado y una línea de puntos entre los dos. Solo presentación: no toca la partida
## y su azar es propio (no consume el de la jugada).

const PX := 2.0
const FPS := 14.3
const N := 36
const HEX := {"steel": "b8c4d4", "copper": "e89a5c", "gold": "f0c850", "wood": "b97a3c", "white": "fff6dc",
	"fire": "ff8e30", "fire_hi": "ffe24f", "fire_lo": "d9452b", "fire_ash": "5a2a22",
	"water": "52bcf2", "water_hi": "c8eeff", "water_lo": "3a9ae0",
	"electricity": "ffe24f", "elec_hi": "fffbe0",
	"earth": "f0c07a", "earth_lo": "a8743c", "earth_dust": "c9b08a",
	"wind": "b8f5d8", "wind_hi": "ffffff", "wind_lo": "62b894"}

## Nodos de los dados de la mesa por índice (main.table_dice).
var dice_nodes: Dictionary = {}
## Mismo dado: {índice: [elemento, material]}.
var same: Dictionary = {}
## Entre dados: [[índice del primero, índice del segundo, elemento, material]].
var links: Array = []
var animated := true
var elapsed := 0.0

func _ready() -> void:
	name = "SynergyFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 40

func _process(delta: float) -> void:
	if same.is_empty() and links.is_empty(): return
	if animated: elapsed += delta
	queue_redraw()

func _draw() -> void:
	var f := int(elapsed * FPS)
	for index in same:
		var info := _die(index)
		if info.is_empty(): continue
		var element: String = same[index][0]
		var material: String = same[index][1]
		if not animated: _calm_die(info, element, material)
		else: call("_same_" + element, info, material, f, int(index))
	for n in links.size():
		var link: Array = links[n]
		var a := _die(link[0])
		var b := _die(link[1])
		if a.is_empty() or b.is_empty(): continue
		var ends := _ends(a, b)
		if not animated: _calm_link(ends, link[2], link[3])
		else: call("_link_" + str(link[2]), ends, link[3], f, n)

# ---------------------------------------------------------------- utilidades

func color(key: String, alpha := 1.0) -> Color:
	var c := Color(HEX[key])
	c.a = alpha
	return c

## Centro, medio lado y giro del dado, en coordenadas lógicas (½ de la pantalla).
func _die(index) -> Dictionary:
	var node = dice_nodes.get(index)
	if node == null or not is_instance_valid(node) or not node.is_visible_in_tree(): return {}
	var t: Transform2D = node.get_global_transform()
	var c: Vector2 = (t * (node.size / 2.0) - global_position) / PX
	return {"c": c, "h": node.size.x * t.get_scale().x / 2.0 / PX, "rot": t.get_rotation()}

func px(at: Vector2, c: Color, s := 1) -> void:
	draw_rect(Rect2(Vector2(floorf(at.x), floorf(at.y)) * PX, Vector2(s, s) * PX), c)

## Punto con halo tenue alrededor.
func glow(at: Vector2, c: Color, s := 1, halo := 0.36) -> void:
	var soft := c
	soft.a = minf(c.a, halo)
	draw_rect(Rect2((Vector2(floorf(at.x), floorf(at.y)) - Vector2.ONE) * PX, Vector2(s + 2, s + 2) * PX), soft)
	px(at, c, s)

func line(a: Vector2, b: Vector2, c: Color, halo := false) -> void:
	var n := maxi(1, int(a.distance_to(b)))
	for k in range(n + 1):
		var p := a.lerp(b, float(k) / n)
		if halo: glow(p, c)
		else: px(p, c)

func corners(info: Dictionary, pad := 0.0) -> Array:
	var h: float = info.h + pad
	var result: Array = []
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		result.append(info.c + (s * h).rotated(info.rot))
	return result

func on_perimeter(c: Array, t: float) -> Vector2:
	t = fposmod(t, 1.0)
	var side := int(t * 4.0)
	return (c[side] as Vector2).lerp(c[(side + 1) % 4], t * 4.0 - side)

## Recorrido de la conexión entre dos dados. Separados: del borde de uno al del otro, casi recto. Juntos (en la fila del
## grupo armado quedan pegados): un arco que sale de arriba de uno y baja arriba del otro, para que se vea.
## {"p", "q", "k" (punto de control de la curva), "n" (normal), "len" (largo aproximado)}.
func _ends(a: Dictionary, b: Dictionary) -> Dictionary:
	var gap: float = a.c.distance_to(b.c) - a.h - b.h
	if gap < 12.0:
		var top_a: Vector2 = a.c + Vector2(0, -a.h - 1.0)
		var top_b: Vector2 = b.c + Vector2(0, -b.h - 1.0)
		var lift := maxf(7.0, top_a.distance_to(top_b) * 0.25)
		return {"p": top_a, "q": top_b, "k": (top_a + top_b) / 2.0 + Vector2(0, -lift * 2.0), "n": Vector2(0, -1), "len": top_a.distance_to(top_b) + lift * 1.2}
	var dir: Vector2 = (b.c - a.c).normalized()
	var p: Vector2 = a.c + dir * (a.h + 1.0)
	var q: Vector2 = b.c - dir * (b.h + 1.0)
	return {"p": p, "q": q, "k": (p + q) / 2.0, "n": Vector2(-dir.y, dir.x), "len": p.distance_to(q)}

## Punto del recorrido en `t` (0 → 1): curva cuadrática por el punto de control.
func along(e: Dictionary, t: float) -> Vector2:
	var u := 1.0 - t
	return e.p * u * u + e.k * 2.0 * u * t + e.q * t * t

## Azar propio y repetible (no toca el de la jugada).
func rnd(a: int, b: int, c := 0) -> float:
	return float(hash([a, b, c]) & 0xffff) / 65535.0

# ---------------------------------------------------------------- mismo dado

func _same_fire(info: Dictionary, material: String, f: int, seed: int) -> void:
	var c := corners(info)
	for k in 16:
		var t0 := int(rnd(seed, k) * N)
		var side := rnd(seed, k, 1) * 0.25 if rnd(seed, k, 2) < 0.7 else rnd(seed, k, 1)
		var p := on_perimeter(c, side)
		var speed := 0.6 + rnd(seed, k, 3) * 0.5
		var phase := rnd(seed, k, 4) * 6.28
		var age := posmod(f - t0, N)
		if age > 11: continue
		var at := Vector2(p.x + sin(phase + age * 0.7) * 1.5, p.y - age * speed * 1.7)
		if k == 3 and age < 4:
			glow(at, color(material))
			continue
		var key := "white" if age < 2 else "fire_hi" if age < 4 else "fire" if age < 7 else "fire_lo" if age < 10 else "fire_ash"
		if age < 8 and (age + int(phase * 3)) % 5 != 0: glow(at, color(key), 2 if age < 6 else 1, 0.47)
		else: px(at, color(key))

func _same_water(info: Dictionary, material: String, f: int, seed: int) -> void:
	var c := corners(info)
	for k in 3:
		var t0 := (k * 12 + seed * 6) % N
		var p := on_perimeter(c, 0.5 + rnd(seed, k) * 0.25)
		var age := posmod(f - t0, N)
		if age < 4:
			px(p + Vector2(0, 1), color("water_hi"), 2)
			if age > 1: px(p + Vector2(0, 3), color("water"), 2)
		elif age < 9:
			var y := p.y + 2 + pow(age - 4, 2) * 0.9
			glow(Vector2(p.x, y), color("water"), 2, 0.47)
			px(Vector2(p.x, y - 1), color("water_hi"), 2)
		elif age < 15:
			var s := age - 9
			var ground := p.y + 2 + 25 * 0.9
			for side in [-1, 1]:
				glow(Vector2(p.x + side * (2 + s * 1.3), ground - 4 + s * 0.5 + s * s * 0.2), color("water_hi" if s < 2 else "water"), 2 if s < 3 else 1)
			var radius := 3.0 + s * 2.0
			for a in range(0, 360, 30):
				px(Vector2(p.x + cos(deg_to_rad(a)) * radius, ground + sin(deg_to_rad(a)) * radius * 0.35), color("water_hi" if s < 2 else "water", (230 - s * 30) / 255.0))
			if s == 0: px(Vector2(p.x - 1, ground - 1), color(material), 2)

func _same_electricity(info: Dictionary, material: String, f: int, seed: int) -> void:
	var c := corners(info, 1)
	var phase := posmod(f + seed * 9, 9)
	var cycle := (f + seed * 9) / 9
	if phase < 3:
		var ci := int(rnd(seed, cycle) * 4) % 4
		var a := on_perimeter(c, ci / 4.0 - 0.08)
		var b := on_perimeter(c, ci / 4.0 + 0.08)
		var out: Vector2 = ((c[ci] as Vector2) - info.c).normalized()
		var pts: Array = [a]
		for k in range(1, 5):
			var t := k / 5.0
			pts.append(a.lerp(b, t) + out * (7.0 * sin(t * PI) + (2.5 if k % 2 else -2.5)))
		pts.append(b)
		for i in pts.size() - 1:
			if phase < 2: line(pts[i], pts[i + 1], color("electricity"), true)
			line(pts[i], pts[i + 1], color("elec_hi") if phase < 2 else color("electricity", 0.55))
		if phase == 0: glow(c[ci], color(material), 2)
	else:
		for k in 2: px(on_perimeter(c, rnd(seed, cycle * 7 + phase, k)), color("electricity", 0.86))

func _same_earth(info: Dictionary, material: String, f: int, seed: int) -> void:
	var c := corners(info)
	for k in 6:
		var t0 := (k * 9 + seed * 4) % N
		var side := 2 if k % 2 == 0 else 3
		var start: Vector2 = c[side]
		var dir := -1.0 if side == 3 else 1.0
		var speed := 0.8 + rnd(seed, k) * 0.5
		var key := material if k == 1 else "earth"
		var age := posmod(f - t0, N)
		if age > 16: continue
		var at: Vector2
		if age < 8: at = Vector2(start.x + dir * age * speed * 1.2, start.y - 5 * sin(age / 8.0 * PI))
		else:
			var s := age - 8
			at = Vector2(start.x + dir * (8 * speed * 1.2 + s * speed * 0.6), start.y - 2 * sin(mini(s, 5) / 5.0 * PI))
		px(at + Vector2.ONE, color("earth_lo"), 2)
		px(at, color(key), 2)
		if age >= 8 and age <= 11:
			var s := age - 8
			for dx in [-2 - s * 1.5, 2 + s * 1.5, -1 - s, 1 + s]:
				glow(Vector2(at.x + dx, start.y - s * 0.8), color("earth_dust", (230 - s * 50) / 255.0), 1, 0.27)

func _same_wind(info: Dictionary, material: String, f: int, seed: int) -> void:
	for s in 2:
		var head := float(f) / N * TAU + s * PI + seed
		var radius: float = info.h + 4 + 2 * sin(float(f) / N * TAU * 2 + s)
		for k in 14:
			var a := head - k * 0.09
			var at: Vector2 = info.c + Vector2(cos(a) * radius, sin(a) * radius * 0.8 - k * 0.15)
			var key := "wind_hi" if k < 2 else "wind" if k < 8 else "wind_lo" if k < 12 else material
			px(at, color(key), 2 if k < 2 else 1)

# ---------------------------------------------------------------- entre dados

func _link_fire(e: Dictionary, material: String, f: int, n: int) -> void:
	var at := func(t: float) -> Vector2: return along(e, t) + e.n * sin(t * 9.0) * 1.2
	var cycle := posmod(f + n * 10, N)
	var head := cycle / float(N - 8)
	for k in 60:
		var t := k / 60.0
		var p: Vector2 = at.call(t)
		if t < head - 0.18: px(p, color("fire_ash", 0.8))
		elif t < head: glow(p, color("fire_lo" if t < head - 0.08 else "fire"), 1, 0.31)
		elif k % 3 == 0: px(p, color(material, 0.47))
	if head <= 1.0:
		var p: Vector2 = at.call(head)
		var flick := 1 if f % 2 else 0
		glow(p + Vector2(-1, -1), color("fire"), 3, 0.47)
		glow(p + Vector2(-1 + flick, -3), color("fire_hi"), 2, 0.47)
		px(p + Vector2(-flick, -5), color("fire"))
		px(p + Vector2(0, -6 - flick), color("fire_lo"))
		px(p + Vector2(0, -1), color("white"))
		for k in 3:
			var age := posmod(f + k * 3, 7)
			var q: Vector2 = at.call(maxf(0.0, head - k * 0.05))
			glow(q + Vector2(sin(f + k) * 1.5, -4 - age * 1.5), color("fire_hi" if age < 3 else "fire_lo"), 1, 0.35)
	else:
		var s := cycle - (N - 8)
		for k in 5:
			var ang := -PI / 2 + (k - 2) * 0.45
			glow(e.q + Vector2(cos(ang), sin(ang)) * (2 + s * 1.5), color("fire_hi" if s < 3 else "fire"))

func _link_water(e: Dictionary, material: String, f: int, n: int) -> void:
	var length: float = e.len
	for k in int(length) + 1:
		var t := k / length
		var wave := sin(k * 0.35 - f * 0.7 + n)
		var p: Vector2 = along(e, t) + e.n * wave * 2.5 * sin(t * PI)
		var key := "water_hi" if wave > 0.85 else "water" if wave > -0.3 else "water_lo"
		px(p, color(key))
		px(p + Vector2(0, 1), color("water_lo"))
		if wave > 0.7: glow(p + Vector2(0, -1), color("water_hi"), 1, 0.43)
	glow(e.p - Vector2.ONE, color(material), 2)
	var hop := posmod(f + n * 7, 12)
	if hop < 6: px(e.q + Vector2((hop - 3) * 0.5, -4 * sin(hop / 6.0 * PI) - 1), color("water_hi"))

func _link_electricity(e: Dictionary, material: String, f: int, n: int) -> void:
	var length: float = e.len
	var segments := maxi(4, int(length / 8.0))
	var pts: Array = [e.p]
	for k in range(1, segments):
		var t := float(k) / segments
		var off := (rnd(n, f / 3, k) * 7.0 - 3.5) * sin(t * PI)
		pts.append(along(e, t) + e.n * off)
	pts.append(e.q)
	var dim := posmod(f, 9) >= 7
	for i in pts.size() - 1:
		line(pts[i], pts[i + 1], color("electricity", 0.47 if dim else 1.0), true)
		line(pts[i], pts[i + 1], color("elec_hi", 0.43 if dim else 1.0))
	glow(e.p - Vector2.ONE, color(material), 2)

func _link_earth(e: Dictionary, material: String, f: int, n: int) -> void:
	var length: float = e.len
	var path: Array = []
	var off := 0.0
	for k in int(length) + 1:
		if k % 4 == 0: off = clampf(off + (int(rnd(n, k) * 3) - 1), -2.5, 2.5)
		var t := k / length
		path.append(along(e, t) + e.n * off * sin(t * PI) * 1.4)
	var cycle := posmod(f + n * 8, N)
	var grow := minf(1.0, cycle / 14.0)
	var fade := 1.0 if cycle < 30 else maxf(0.0, 1.0 - (cycle - 30) * 40 / 255.0)
	var shown := int(path.size() * grow)
	for i in shown:
		px(path[i], color("earth_lo", fade))
		px(path[i] + Vector2(0, 1), color("earth_lo", fade))
		if i % 2 == 0: px(path[i] + Vector2(0, -1), color("earth", fade))
	if shown > 0 and shown < path.size(): glow(path[shown - 1], color("earth"), 1, 0.39)
	for sprout in [[0.35, 1.0], [0.62, -1.0]]:
		var i := int(path.size() * sprout[0])
		if shown > i:
			for k in mini(4, (shown - i) / 3):
				px(path[i] + e.n * sprout[1] * (k + 1) + Vector2(k * 0.6, -k * 0.4), color("earth_lo" if k < 3 else "earth", fade))
	glow(e.p - Vector2.ONE, color(material, fade), 2)
	if grow >= 1.0 and cycle < 24:
		for k in 3: px(e.q + Vector2((k - 1) * 2, 1 + (cycle - 14) * 0.3), color("earth_dust", 0.78))

func _link_wind(e: Dictionary, material: String, f: int, n: int) -> void:
	for s in 4:
		var lane: float = [-1.0, 0.0, 1.0, 0.0][s]
		var head := posmod(f + s * 9 + n * 4, N) / float(N) * 1.3 - 0.15
		for k in 13:
			var t := head - k * 0.02
			if t < 0.0 or t > 1.0: continue
			var p: Vector2 = along(e, t) + e.n * (6 * sin(t * PI) + lane * 3)
			if t > 0.9:
				var curl := (t - 0.9) * 40
				p += Vector2(cos(curl) * 1.5, -sin(curl) * 1.5)
			var key := "wind_hi" if k < 2 else "wind" if k < 8 else "wind_lo"
			px(p, color(key), 2 if k < 2 else 1)
	glow(e.p - Vector2.ONE, color(material), 2)

# ---------------------------------------------------------------- quietas (Reducir destellos / movimiento)

func _calm_die(info: Dictionary, element: String, material: String) -> void:
	var c := corners(info, 1.5)
	for k in 80:
		if (k / 4) % 2 == 0: px(on_perimeter(c, k / 80.0), color(element if k < 40 else material))

func _calm_link(e: Dictionary, element: String, material: String) -> void:
	var count := maxi(1, int(e.len / 5.0))
	for k in count + 1:
		var t := float(k) / count
		px(along(e, t), color(material if t < 0.5 else element))
