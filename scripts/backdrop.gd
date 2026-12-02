extends Control
const ART = preload("res://assets/art/club-table-v2.png")
const SHOP_ART = preload("res://assets/art/shop-table-v1.png")
## Tienda con las secciones de la opción B (D20, 25/11/2026): `tools/art/make_tienda_secciones.gd` a partir de `tienda-v3.png`.
const SELLER_ART = preload("res://assets/art/pixel-v3/tienda-secciones-v4.png")
## El vendedor es una nube con una mano (TX7, make_vendedor_nube.py): la tienda se dibuja sin vendedor y encima van la nube
## animada (40 cuadros del video del autor, 4 por segundo, en bucle; coordenadas lógicas de 720×450 → pantalla ×2) y la
## mano original, quieta, delante de la nube. Hoy solo se usa el primer cuadro (sin volutas) con un vaivén suave; el resto del atlas queda sin usar.
const VENDOR_CLOUD = preload("res://assets/art/pixel-v3/vendedor-nube-v4.png")
const VENDOR_HAND = preload("res://assets/art/pixel-v3/vendedor-mano-v4.png")
const VENDOR_CLOUD_FRAME := Vector2i(270, 138)
const VENDOR_CLOUD_COLS := 8
const VENDOR_CLOUD_FRAMES := 40
const VENDOR_CLOUD_ORIGIN := Vector2(0, 163)
const VENDOR_CLOUD_SECONDS := 0.25
const VENDOR_HAND_ORIGIN := Vector2(142, 200)
## La mano sube y baja con la nube y no hace nada más: cuánto se corre (px lógicos) el borde de abajo del cuerpo de la
## nube en cada cuadro. La imprime tools/art/make_vendedor_nube.py.
const VENDOR_HAND_DY := [0, 0, 0, -1, -1, -1, -1, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0, 0, -1, -1, -1, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, -1, -1, -1, 0, 0, 0, 0, 1]
const EXTERIORS = preload("res://assets/art/pixel-v3/exteriores-v3.png")
const TABLE_PROPS = preload("res://assets/art/environment-v2/mesa-proporciones-v3.png")
const CLEAN_TABLE = preload("res://assets/art/environment-v2/mesa-libreta-frontal-v1.png")
const CUP_TABLE_ART = preload("res://assets/art/environment-v2/vaso-cuero-negro-mesa-v2.png")
const CUP_SHOP_ART = preload("res://assets/art/environment-v2/vaso-cuero-negro-tienda-v1.png")
const TABLE_V3 = preload("res://assets/art/pixel-v3/mesa-v3.png")
const SALON_V3 = preload("res://assets/art/pixel-v3/salon-v3.png")
const MULLIONS_V3 = preload("res://assets/art/pixel-v3/parteluces-v3.png")
const THERMOS_TABLE_V3 = preload("res://assets/art/pixel-v3/termo-mesa-v3.png")
const MATE_V3 = preload("res://assets/art/pixel-v3/mate-v3.png")
const Cups = preload("res://scripts/cups.gd")
## Las tres estrellas del cuadro de la copa (salón) se prenden con un clic y, con las tres prendidas, salta el confeti
## (`copa_stars_complete`; lo dibuja main.gd). Estilo A de los bocetos: el cuadro trae las estrellas apagadas (bronce) y
## `copa-estrellas-v4.png` las encendidas (make_salon.py: una fila por estrella, dos cuadros con y sin destellos).
const COPA_STARS = preload("res://assets/art/pixel-v3/copa-estrellas-v4.png")
const COPA_STAR_ORIGINS := [Vector2(544, 61), Vector2(554, 59), Vector2(563, 61)]
const COPA_STAR_CELL := 13
const COPA_STAR_BLINK_SECONDS := 0.35
const COPA_STAR_HIT := 36.0
const CLOUD_V3 = preload("res://assets/art/pixel-v3/nube-v3.png")
const HAND_V3 = preload("res://assets/art/pixel-v3/mano-v3.png")
const BOSS_HANDS = preload("res://assets/art/pixel-v3/manos-jefes-v3.png")
const BossCatalog = preload("res://scripts/boss_catalog.gd")
const HandClips = preload("res://scripts/boss_hand_clips.gd")
## Animación al clic de los guardianes (make_guardianes_clic_v4.py): una fila por guardián, 16 cuadros de 124×100.
const GUARDIAN_CLIC = preload("res://assets/art/pixel-v3/guardianes/guardianes-clic-v4.png")
const GUARDIAN_SIZE := Vector2(124, 100)
## El ojo solar parpadea y mira a los lados cada tanto mientras está en reposo (16 cuadros de 110 ms y una pausa).
const EYE_IDLE = preload("res://assets/art/pixel-v3/guardianes/guardian-ojo-reposo-v4.png")
const EYE_IDLE_FRAMES := 16
const EYE_IDLE_SECONDS := 0.11
const EYE_IDLE_PAUSE := 3.0
## La figura de luz en reposo: las esferas respiran y titilan estrellas (24 cuadros de 120 ms, en bucle, sin pausa) y
## flota un poco más alto y más lento que los otros guardianes.
const FIGURE_IDLE = preload("res://assets/art/pixel-v3/guardianes/guardian-figura-reposo-v4.png")
const FIGURE_IDLE_FRAMES := 24
const FIGURE_IDLE_SECONDS := 0.12
const GUARDIAN_ART := [preload("res://assets/art/pixel-v3/guardianes/guardian-ojo-v3.png"), preload("res://assets/art/pixel-v3/guardianes/guardian-figura-v3.png"), preload("res://assets/art/pixel-v3/guardianes/guardian-dado-v3.png")]
const HAND_FRAMES := 8
const HAND_SIZE := Vector2i(61, 53)
const HAND_FRAME_SECONDS := 0.11
const StickerArt = preload("res://scripts/sticker_art.gd")
const StickerDefinitions = preload("res://scripts/stickers.gd")
const BarProps = preload("res://scripts/bar_props.gd")
const WindowFx = preload("res://scripts/window_fx.gd")
const SeedFinale = preload("res://scripts/seed_finale.gd")
## Final de La Semilla: «beaten» (guardián vencido, todavía vivo y sin grietas) o «matrix» (encuentro contra La Semilla).
## Las animaciones de muerte y derrumbe las pide main.gd con `play_finale` y avisan al terminar.
signal finale_finished(anim: String)
var finale := SeedFinale.new()
var finale_stage := ""
## Guardián del nivel (0–2) aunque el encuentro en curso sea La Semilla: es el que muere al salir de la mano.
var finale_guardian := -1
## Sifones, bandera y termo que reaccionan al clic (animaciones de presentación).
signal copa_stars_complete
var copa_lit: Array[bool] = [false, false, false]
var copa_hits: Array[Control] = []
var props := BarProps.new()
## Fondos animados de las ventanas (TX2): textura aparte que solo existe con movimiento y en ambientes animados.
var window_fx: SubViewport
var fx_key := ""
var pour_layer: Control
## Mientras el vaso tira se dibuja aparte (CupThrow): el del fondo se oculta.
var cup_hidden := false
## Vaso de la jugada (tema 5): anima con el reloj del fondo (quieto sin movimiento) y con «Reducir destellos» usa su
## versión tranquila.
var cup_kind := "classic"
var cup_calm := false
var last_shop_mode := false
var stickers: Dictionary = {}
const THERMOS_ORIGIN = Vector2(1203, 168)
const THERMOS_RECT = Rect2(1203, 170, 144, 225)
const SHOP_THERMOS_RECT = Rect2(65, 525, 145, 330)
const CUP_RECT = Rect2(1260, 400, 145, 180)
## Zona clickeable de la mano del fondo (con el vaivén) y del triángulo de Dios.
const HAND_RECT = Rect2(624, 31, 122, 112)
const GOD_RECT = Rect2(567, 25, 200, 170)
const CUP_MOUTH = Vector2(1330, 425)
## Don Cebador te cambia el termo (25/11/2026): el tuyo queda inclinado junto a su mano, donde estaba el suyo (capa de
## atrás de su mano, cuadro 0), y el suyo, sin stickers, queda en la mesa mientras dura el jefe (solo presentación).
const THERMOS_SIZE := Vector2(144, 350)
const THERMOS_TABLE_CENTER := Vector2(1203, 168) + Vector2(72, 175)
const THERMOS_SWAP_CENTER := Vector2(791, 122)
const THERMOS_SWAP_ROTATION := -0.47
const THERMOS_SWAP_SCALE := 0.37
const SWAP_ARC := 70.0
const SWAP_BOSS := "l2_cebador"
const STOLEN_THERMOS_RECT := Rect2(744, 52, 96, 144)
const THERMOS_FLIGHT_SECONDS := 2.6
var thermos_stolen := false
var thermos_t := 0.0
var thermos_configured := false
## Fila de la hoja de manos de jefe (-1: la mano común).
var hand_row := -1
## Id del jefe cuya mano v4 (con animación propia) se dibuja; "" = la mano de la hoja anterior (El Gótico, la común).
var hand_boss := ""
## Guardián de Dios (-1: sin figura, queda el triángulo provisional).
var guardian := -1
var shop_mode := false
## Menú inicial (D20): sin mano en la ventana (queda la nube) y sin estrellas de la copa para tocar.
var menu_mode := false
## Menú y selección de encuentro (D20): del fondo solo responde el mate; las estrellas de la copa no.
var quiet := false
const WINDOWS = [Rect2(470, 0, 47, 217), Rect2(534, 0, 378, 219), Rect2(952, 0, 92, 215), Rect2(1198, 43, 73, 177)]
var environment_id := "dia"
var actor := "common"
var level := 0
var motion := true
var speed := 1
var elapsed := 0.0

func configure(profile: Dictionary, preferences: Dictionary) -> void:
	var stolen: bool = profile.get("thermos_stolen", false)
	motion = not preferences.reduced_motion and preferences.speed != 0
	# Primera lectura (carga a mitad del jefe) o movimiento apagado: directo a la posición final.
	if not thermos_configured or not motion: thermos_t = 1.0 if stolen else 0.0
	thermos_stolen = stolen
	thermos_configured = true
	environment_id = profile.environment
	cup_kind = profile.get("cup", "classic")
	cup_calm = bool(preferences.get("reduced_flashes", false))
	actor = profile.actor
	guardian = BossCatalog.guardian(profile.get("boss_id", "")) if actor == "god" else -1
	# Todos los encuentros de un nivel (rivales y jefe) muestran la mano del jefe del nivel; Dios y los niveles sin jefe, la común.
	hand_row = BossCatalog.hand_row(profile.get("boss_id", "")) if actor != "god" else -1
	hand_boss = profile.get("boss_id", "") if actor != "god" and HandClips.CLIPS.has(profile.get("boss_id", "")) else ""
	level = profile.level
	finale_stage = profile.get("finale", "")
	if finale_stage != "": finale.setup(int(profile.get("seed", 0)))
	finale_guardian = BossCatalog.guardian(profile.get("guardian_id", ""))
	motion = not preferences.reduced_motion and preferences.speed != 0
	speed = preferences.speed
	props.motion = motion
	props.speed = speed
	_configure_window_fx(profile)
	# Las animaciones solo existen sobre la mesa y con movimiento: cualquier otro cambio las corta.
	if shop_mode != last_shop_mode or not motion: props.stop_all()
	# Al salir de la tienda (rival nuevo) las estrellas de la copa se apagan para poder repetir el juego.
	if last_shop_mode and not shop_mode: reset_copa_stars()
	last_shop_mode = shop_mode
	for hit in copa_hits: hit.visible = not shop_mode and not quiet and finale_stage != "matrix"
	queue_redraw()
	if is_instance_valid(pour_layer): pour_layer.queue_redraw()

## Activa, cambia o apaga el fondo animado. Sin movimiento (o en la tienda, o en «cierre») se ve el cuadro fijo de siempre.
func _configure_window_fx(profile: Dictionary) -> void:
	if not (motion and not shop_mode and WindowFx.is_animated(environment_id)):
		fx_key = ""
		if window_fx != null: window_fx.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var gothic: bool = WindowFx.is_gothic(profile)
	if window_fx == null:
		window_fx = WindowFx.new()
		add_child(window_fx)
	var key := "%s:%s" % [environment_id, gothic]
	if key != fx_key:
		window_fx.setup(environment_id, gothic)
		fx_key = key
	window_fx.render_target_update_mode = SubViewport.UPDATE_ALWAYS

## Arranca una animación del final («death» o «collapse»); `finale_finished` avisa cuando termina.
func play_finale(anim: String) -> void:
	finale.start(anim)
	if anim == "ending": finale.ending_tick = int(elapsed / SeedFinale.FRAME)
	queue_redraw()

func _process(delta: float) -> void:
	if finale.anim != "":
		var name := finale.anim
		if finale.step(delta * maxf(speed, 1)): finale_finished.emit(name)
		queue_redraw()
	if props.any_busy():
		props.step(delta)
		queue_redraw()
		pour_layer.queue_redraw()
	var goal := 1.0 if thermos_stolen else 0.0
	if motion and thermos_t != goal:
		thermos_t = move_toward(thermos_t, goal, delta * speed / THERMOS_FLIGHT_SECONDS)
		queue_redraw()
	if motion:
		elapsed += delta * speed
		if fx_key != "": window_fx.update_time(elapsed)
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# El termo que cruza por delante del mate y su chorro se dibujan encima de los dados de la mesa.
	pour_layer = Control.new()
	pour_layer.name = "PourLayer"
	pour_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pour_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pour_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pour_layer.z_index = 5
	pour_layer.draw.connect(_draw_pour_layer)
	add_child(pour_layer)
	for i in COPA_STAR_ORIGINS.size():
		var hit := Control.new()
		hit.name = "CopaStar%d" % i
		var center: Vector2 = (COPA_STAR_ORIGINS[i] + Vector2(COPA_STAR_CELL, COPA_STAR_CELL) / 2.0) * 2.0
		hit.position = center - Vector2(COPA_STAR_HIT, COPA_STAR_HIT) / 2.0
		hit.size = Vector2(COPA_STAR_HIT, COPA_STAR_HIT)
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.visible = not shop_mode
		hit.gui_input.connect(_on_copa_star_input.bind(i))
		add_child(hit)
		copa_hits.append(hit)

func _on_copa_star_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: light_copa_star(index)

## Prende la estrella `index`; al prender la tercera avisa una sola vez.
func light_copa_star(index: int) -> void:
	if copa_lit[index]: return
	copa_lit[index] = true
	queue_redraw()
	if copa_lit.all(func(on: bool): return on): copa_stars_complete.emit()

func reset_copa_stars() -> void:
	for i in copa_lit.size(): copa_lit[i] = false
	queue_redraw()

func _draw_copa_stars() -> void:
	var frame := int(elapsed / COPA_STAR_BLINK_SECONDS) % 2 if motion else 0
	var cell := Vector2(COPA_STAR_CELL, COPA_STAR_CELL)
	for i in COPA_STAR_ORIGINS.size():
		if copa_lit[i]: draw_texture_rect_region(COPA_STARS, Rect2(COPA_STAR_ORIGINS[i] * 2.0, cell * 2.0), Rect2(Vector2(frame, i) * cell, cell))

func _draw_pour_layer() -> void:
	var f := props.frame("thermos")
	if f < 0 or shop_mode: return
	props.draw_pour_effects(pour_layer, f)
	var pose := BarProps.thermos_pose(f)
	if pose.over: BarProps.draw_thermos(pour_layer, pose.center, pose.rotation, stickers)

## Cuadro del parpadeo del ojo solar en el instante `t` (segundos de presentación): parpadea y mira, y descansa
## EYE_IDLE_PAUSE segundos con el dibujo de siempre (cuadro 0).
static func eye_idle_frame(t: float) -> int:
	var blink := EYE_IDLE_FRAMES * EYE_IDLE_SECONDS
	var at := fmod(maxf(t, 0.0), blink + EYE_IDLE_PAUSE)
	return int(at / EYE_IDLE_SECONDS) if at < blink else 0

## Cuadro del reposo de la figura de luz en el instante `t`: un bucle continuo.
static func figure_idle_frame(t: float) -> int:
	return int(fmod(maxf(t, 0.0), FIGURE_IDLE_FRAMES * FIGURE_IDLE_SECONDS) / FIGURE_IDLE_SECONDS)

## Cuánto sube y baja el guardián `g` (en pantalla, pasos de 2 px): la figura de luz flota más alto y más despacio.
static func guardian_bob(g: int, t: float) -> float:
	if g == 1: return 2.0 * roundf(sin(t * 0.8) * 3.0)
	return 2.0 * roundf(sin(t * 1.1) * 1.5)

func draw_recovered_figure(outline: Array, offset: Vector2, texture: Texture2D = ART) -> void:
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var texture_size := Vector2(texture.get_width(), texture.get_height())
	for source_point in outline:
		uv.append(source_point / texture_size)
		points.append(source_point * Vector2(1440, 900) / texture_size + offset)
	draw_polygon(points, PackedColorArray([Color.WHITE]), uv, texture)

## Ventana de la tienda (boceto aprobado 01/12/2026): en la pared vacía, a la izquierda de la nube, con el exterior del
## nivel en curso. El nivel 4 («cierre») la muestra con los tablones puestos. Mismos paneles que las ventanas del salón.
const SHOP_WINDOW := Vector2(196, 120)
func _draw_shop_window() -> void:
	var at := SHOP_WINDOW
	draw_rect(Rect2(at + Vector2(4, 14), Vector2(300, 196)), Color(0, 0, 0, 0.28))
	draw_rect(Rect2(at, Vector2(300, 184)), Color("140b05"))
	draw_rect(Rect2(at + Vector2(4, 4), Vector2(292, 176)), Color("6a4222"))
	draw_rect(Rect2(at + Vector2(7, 7), Vector2(286, 170)), Color("3b2210"))
	var glass := Rect2(at + Vector2(14, 14), Vector2(272, 156))
	if environment_id == "cierre":
		draw_rect(glass, Color("261b19"))
		for y in range(int(glass.position.y), int(glass.end.y), 25):
			draw_rect(Rect2(glass.position.x, y, glass.size.x, minf(22, glass.end.y - y)), Color("654936"))
	else:
		var panels := {"dia": 0, "tarde": 1, "noche": 2, "espacio": 3, "agujero_negro": 4, "cielo": 5}
		var cell := Vector2(EXTERIORS.get_size()) / Vector2(2, 3)
		var index: int = panels.get(environment_id, 0)
		var origin := Vector2(index % 2, int(index / 2.0)) * cell
		draw_texture_rect_region(EXTERIORS, glass, Rect2(origin + Vector2(125, 15), glass.size / 2.0))
	draw_rect(Rect2(glass.position, Vector2(272, 156)), Color("140b05"), false, 2.0)
	# Parteluces y alféizar.
	draw_rect(Rect2(at + Vector2(146, 14), Vector2(8, 156)), Color("3b2210"))
	draw_rect(Rect2(at + Vector2(146, 14), Vector2(2, 156)), Color("6a4222"))
	draw_rect(Rect2(at + Vector2(14, 86), Vector2(272, 7)), Color("3b2210"))
	draw_rect(Rect2(at + Vector2(14, 86), Vector2(272, 2)), Color("6a4222"))
	draw_rect(Rect2(at + Vector2(-8, 180), Vector2(316, 14)), Color("7a4a22"))
	draw_rect(Rect2(at + Vector2(-8, 180), Vector2(316, 3)), Color("b27632"))
	draw_rect(Rect2(at + Vector2(-8, 194), Vector2(316, 5)), Color("2a170b"))

func _draw() -> void:
	if shop_mode:
		# The salesman and his case replace the entire playing table and props.
		draw_texture_rect(SELLER_ART, Rect2(0, 0, 1440, 900), false)
		# El fondo trae el puño del vendedor viejo (x 112-168, y 270-350 lógicos) en la boiserie; al subir la nube quedaría a la vista.
		# Los tablones se repiten cada 28 px: se tapa con los dos de la izquierda.
		draw_texture_rect_region(SELLER_ART, Rect2(224, 540, 112, 160), Rect2(Vector2(56, 270) * Vector2(SELLER_ART.get_size()) / Vector2(720, 450), Vector2(56, 80) * Vector2(SELLER_ART.get_size()) / Vector2(720, 450)))
		# Solo la nube (cuadro 0, sin volutas ni estelas) y la mano, que suben y bajan juntas, apenas.
		var bob := 2.0 * roundf(sin(elapsed * 1.1) * 1.5) if motion else 0.0
		draw_texture_rect_region(VENDOR_CLOUD, Rect2(VENDOR_CLOUD_ORIGIN * 2.0 + Vector2(0, bob), Vector2(VENDOR_CLOUD_FRAME) * 2.0), Rect2(Vector2.ZERO, Vector2(VENDOR_CLOUD_FRAME)))
		draw_texture_rect(VENDOR_HAND, Rect2(VENDOR_HAND_ORIGIN * 2.0 + Vector2(0, bob), VENDOR_HAND.get_size() * 2.0), false)
		props.draw_flag(self, "shop_flag")
		_draw_shop_window()
		return
	var shake := finale.shake()
	if shake != Vector2.ZERO: draw_set_transform(shake)
	draw_texture_rect(ART if shop_mode else CLEAN_TABLE, Rect2(0, 0, 1440, 900), false)
	if shop_mode:
		# Reuse the original club/hand above the table; only the shop table changes.
		var source_size := Vector2(SHOP_ART.get_width(), SHOP_ART.get_height())
		draw_texture_rect_region(SHOP_ART, Rect2(0, 278, 1440, 622), Rect2(Vector2(0, 278) * source_size / Vector2(1440, 900), Vector2(1440, 622) * source_size / Vector2(1440, 900)))
	# Consume only the edited cup areas; preserve the existing room and props.
	var cup_art: Texture2D = CUP_SHOP_ART if shop_mode else CUP_TABLE_ART
	var cup_patch := Rect2(50, 640, 280, 235) if shop_mode else Rect2(1100, 330, 320, 260)
	var cup_scale := Vector2(cup_art.get_size()) / Vector2(1440, 900)
	if shop_mode: draw_texture_rect_region(cup_art, cup_patch, Rect2(cup_patch.position * cup_scale, cup_patch.size * cup_scale))
	# Pixel-v3 club room (walls, lamps, pictures, chairs); windows are drawn over it.
	else: draw_texture_rect(SALON_V3, Rect2(0, 0, 1440, 300), false)
	# La Semilla: el bar ya no está. Negro con la Matrix detrás de la mesa, el termo, el mate y el vaso.
	if finale_stage in ["matrix", "ending"] and finale.anim not in ["death", "collapse"]:
		draw_rect(Rect2(0, 0, 1440, 900), Color.BLACK)
		if finale.anim == "ending":
			# Victoria: la Matrix se apaga y la mesa se parte hacia abajo.
			finale.draw_matrix(self, int(elapsed / SeedFinale.FRAME), 1.0, motion, finale.ending_tick)
			_draw_falling_table()
			finale.draw_dust(self)
		elif finale_stage == "matrix":
			finale.draw_matrix(self, int(elapsed / SeedFinale.FRAME), 1.0, motion)
			_draw_table_and_props()
			draw_rect(Rect2(0, 836, 1440, 64), Color.BLACK)
		return
	if not shop_mode: _draw_copa_stars()
	var panels := {"dia": 0, "tarde": 1, "noche": 2, "espacio": 3, "agujero_negro": 4, "cielo": 5}
	var cell := Vector2(EXTERIORS.get_size()) / Vector2(2, 3)
	var index: int = panels.get(environment_id, 0)
	var origin := Vector2(index % 2, int(index / 2.0)) * cell
	# All apertures look onto the same panorama; stars/clouds do not repeat.
	var panorama := Rect2(470, 0, 801, 220)
	for window in WINDOWS:
		if environment_id == "cierre":
			draw_rect(window, Color("261b19"))
			for y in range(int(window.position.y), int(window.end.y), 25):
				draw_rect(Rect2(window.position.x, y, window.size.x, minf(22, window.end.y - y)), Color("654936"))
		else:
			# Pixel-v3 panels are 401×110 logical px: every logical pixel lands on a 2×2 block of the window.
			var source := Rect2(origin + (window.position - panorama.position) / 2.0, window.size / 2.0)
			# Con el fondo animado el panel vive en su propia textura (402×111, origen en 0,0); si no, se recorta de la hoja.
			if fx_key != "": draw_texture_rect_region(window_fx.get_texture(), window, Rect2((window.position - panorama.position) / 2.0, window.size / 2.0))
			else: draw_texture_rect_region(EXTERIORS, window, source)
	# Wooden mullions over the glass (not over the boarded-up "cierre" windows); hand and cloud stay in front.
	if not shop_mode and environment_id != "cierre": draw_texture_rect(MULLIONS_V3, Rect2(0, 0, 1440, 300), false)
	if not shop_mode:
		props.draw_flag(self)
		props.draw_soda(self, "soda_left")
		props.draw_soda(self, "soda_right")
	if not shop_mode and finale.anim == "collapse": finale.draw_collapse(self)
	_draw_table_and_props()
	if not shop_mode and finale.anim == "collapse":
		finale.draw_dust(self)
		if finale.frame() >= 26.0: draw_rect(Rect2(0, 836, 1440, 64), Color.BLACK)
	if finale.anim == "death":
		finale.draw_death(self, finale_guardian)
		return
	# En La Semilla el guardián ya murió: no queda nadie en el cielo. Vencido, sigue ahí hasta salir de la mano.
	if finale_stage in ["matrix", "ending"]: return
	_draw_actor()

## Mesa (madera, paño, frente), termo, mate y vaso: lo único que queda en pie en el final de La Semilla.
func _draw_table_and_props() -> void:
	# Pixel-v3 table (wood, felt, front, floor) over the old plate; the room above it stays.
	if not shop_mode: draw_texture_rect(TABLE_V3, Rect2(0, 272, 1440, 628), false)
	# Only replace the prop strip: all dice areas, the hand and the original
	# room remain sourced from the existing plates. Keep the shop cup below it.
	var props_points := PackedVector2Array([Vector2(0, 137), Vector2(360, 137), Vector2(360, 520), Vector2(322, 715), Vector2(0, 715)]) if shop_mode else PackedVector2Array([Vector2(0, 137), Vector2(360, 137), Vector2(360, 680), Vector2(0, 680)])
	var props_uv := PackedVector2Array()
	for point in props_points: props_uv.append(point / Vector2(1440, 900))
	if shop_mode: draw_polygon(props_points, PackedColorArray([Color.WHITE]), props_uv, TABLE_PROPS)
	if shop_mode:
		# Restore the shop's leather cup without its former oversized notebook.
		draw_recovered_figure([Vector2(184, 719), Vector2(218, 726), Vector2(254, 734), Vector2(286, 748), Vector2(310, 767), Vector2(331, 792), Vector2(347, 825), Vector2(349, 868), Vector2(337, 903), Vector2(312, 932), Vector2(278, 950), Vector2(240, 950), Vector2(205, 940), Vector2(169, 928), Vector2(130, 915), Vector2(103, 901), Vector2(83, 875), Vector2(79, 844), Vector2(84, 809), Vector2(95, 779), Vector2(112, 754), Vector2(133, 738), Vector2(154, 726)], Vector2.ZERO, CUP_SHOP_ART)
	# Thermos with its stickers, then the mate and the dice cup in front of it.
	# Mientras ceba el mate se dibuja aparte: debajo del mate al subir y bajar, y por delante mientras cruza y vierte.
	var pour_frame := props.frame("thermos")
	var pour: Dictionary = BarProps.thermos_pose(pour_frame) if pour_frame >= 0 else {}
	if pour_frame >= 0 and not pour.over: BarProps.draw_thermos(self, pour.center, pour.rotation, stickers)
	var lift := smoothstep(0.0, 1.0, thermos_t)
	var thermos_bob := 2.0 * roundf(sin(elapsed * 1.3) * 1.5) if motion and thermos_t >= 1.0 else 0.0
	var sway := 2.0 * roundf(sin(thermos_t * TAU * 2.0) * 3.0) if motion and thermos_t > 0.0 and thermos_t < 1.0 else 0.0
	if pour_frame < 0:
		# Cambio de termos con Don Cebador: el suyo (sin stickers) baja a la mesa y el tuyo sube a su lado, cada uno por
		# un arco contrario para que se crucen. Sin cambio (lift 0) solo se dibuja el tuyo en la mesa.
		var arc := sin(lift * PI) * SWAP_ARC
		if lift > 0.0: _draw_thermos_pose(THERMOS_SWAP_CENTER.lerp(THERMOS_TABLE_CENTER, lift) + Vector2(-sway, arc), lerpf(THERMOS_SWAP_ROTATION, 0.0, lift), lerpf(THERMOS_SWAP_SCALE, 1.0, lift), {})
		_draw_thermos_pose(THERMOS_TABLE_CENTER.lerp(THERMOS_SWAP_CENTER, lift) + Vector2(sway, thermos_bob - arc), lerpf(0.0, THERMOS_SWAP_ROTATION, lift), lerpf(1.0, THERMOS_SWAP_SCALE, lift), stickers)
		draw_set_transform(finale.shake(), 0.0, Vector2.ONE)
	draw_texture_rect(MATE_V3, Rect2(1088, 310, 136, 236), false)
	if not cup_hidden: draw_cup(Vector2(1280, 426))

## Victoria contra La Semilla: la mesa en seis franjas que caen por separado; el mate, el termo y el vaso caen con la
## franja en la que están apoyados.
func _draw_falling_table() -> void:
	var strip := 1440.0 / SeedFinale.TABLE_STRIPS
	for i in SeedFinale.TABLE_STRIPS:
		var drop := finale.strip_drop(i) * 2.0
		if drop > 900.0: continue
		draw_texture_rect_region(TABLE_V3, Rect2(i * strip, 272 + drop, strip, 628), Rect2(i * strip / 2.0, 0, strip / 2.0, 314))
	var mate_drop := finale.strip_drop(int(1088 / strip)) * 2.0
	var right_drop := finale.strip_drop(int(1280 / strip)) * 2.0
	draw_set_transform(THERMOS_ORIGIN + finale.shake() + Vector2(0, right_drop), 0.0, Vector2.ONE)
	draw_texture_rect(THERMOS_TABLE_V3, Rect2(Vector2.ZERO, Vector2(144, 350)), false)
	for id in StickerDefinitions.NAMES:
		if stickers.has(id): StickerArt.draw_on_thermos(self, Vector2.ZERO, id, 86.0, 46.0, int(stickers[id]))
	draw_set_transform(finale.shake(), 0.0, Vector2.ONE)
	draw_texture_rect(MATE_V3, Rect2(1088, 310 + mate_drop, 136, 236), false)
	if not cup_hidden: draw_cup(Vector2(1280, 426 + right_drop))

## El vaso quieto sobre la mesa, con el cuadro del momento de su hoja.
func draw_cup(at: Vector2) -> void:
	var shown := Cups.frame(cup_kind, elapsed, motion, cup_calm)
	draw_texture_rect_region(shown.texture, Rect2(at, Cups.FRAME * 2.0), shown.region)

## La mano del jefe (o el guardián de Dios) en el cielo.
func _draw_actor() -> void:
	if menu_mode:
		draw_texture_rect(CLOUD_V3, Rect2(552, 0, 262, 40), false)
		return
	# God remains a provisional silhouette; ordinary hands retain existing art.
	var center := Vector2(667, 105 + (sin(elapsed * 1.1) * 3 if motion else 0))
	if actor == "god" and guardian >= 0:
		# Pixel-v3: 124×100 logical px on 2×2 blocks, centered where the triangle was; the bob moves in 2 px steps.
		var god_bob := guardian_bob(guardian, elapsed) if motion else 0.0
		var clic := props.frame("guardian")
		var at := Rect2(center.x - 124, 5 + god_bob, 248, 200)
		# Reposo animado: el ojo parpadea cada tanto y la figura respira; el dado cósmico queda quieto.
		var idle_sheet: Texture2D = null
		var idle := 0
		if motion and guardian == 0: idle_sheet = EYE_IDLE; idle = eye_idle_frame(elapsed)
		elif motion and guardian == 1: idle_sheet = FIGURE_IDLE; idle = figure_idle_frame(elapsed)
		if clic > 0: draw_texture_rect_region(GUARDIAN_CLIC, at, Rect2(Vector2(clic, guardian) * GUARDIAN_SIZE, GUARDIAN_SIZE))
		elif idle > 0: draw_texture_rect_region(idle_sheet, at, Rect2(Vector2(idle, 0) * GUARDIAN_SIZE, GUARDIAN_SIZE))
		else: draw_texture_rect(GUARDIAN_ART[guardian], at, false)
		return
	if actor == "god":
		draw_colored_polygon(PackedVector2Array([center + Vector2(0, -35), center + Vector2(-53, 29), center + Vector2(53, 29)]), Color("eac16c"))
		draw_circle(center + Vector2(0, 7), 18, Color("f6eed4"))
		draw_circle(center + Vector2(0, 7), 9, Color("302532"))
		return
	# Pixel-v3 cloud and hand: logical pixels land on 2x2 blocks, so the bob moves in 2 px steps and the
	# fingers drum through an 8-frame cycle (frame 0 when motion is reduced or off).
	var bob := 2.0 * roundf(sin(elapsed * 1.1) * 1.5) if motion else 0.0
	var frame := int(elapsed / HAND_FRAME_SECONDS) % HAND_FRAMES if motion else 0
	if hand_boss != "":
		var clip_frame := props.hand_clip_frame(hand_boss)
		var clip_dy := 0.0 if clip_frame > 0 else bob
		# El termo de Don Cebador (capa de atrás) deja de dibujarse mientras está cambiado: lo dibuja `_draw_thermos_pose`.
		if not (hand_boss == SWAP_BOSS and thermos_t > 0.0): props.draw_hand_clip(self, hand_boss, true, clip_frame, clip_dy)
		draw_texture_rect(CLOUD_V3, Rect2(552, 0, 262, 40), false)
		props.draw_hand_clip(self, hand_boss, false, clip_frame, clip_dy)
		return
	draw_texture_rect(CLOUD_V3, Rect2(552, 0, 262, 40), false)
	if props.busy("hand"): props.draw_hand_gesture(self, hand_row)
	elif hand_row >= 0: draw_texture_rect_region(BOSS_HANDS, Rect2(624, 34 + bob, 122, 106), Rect2(frame * HAND_SIZE.x, hand_row * HAND_SIZE.y, HAND_SIZE.x, HAND_SIZE.y))
	else: draw_texture_rect_region(HAND_V3, Rect2(624, 34 + bob, 122, 106), Rect2(frame * 61, 0, 61, 53))


## Un termo de la mesa (144 × 350) con centro, giro y escala; `with_stickers` vacío dibuja el de Don Cebador, liso.
func _draw_thermos_pose(center: Vector2, rotation: float, scale: float, with_stickers: Dictionary) -> void:
	draw_set_transform(center + finale.shake(), rotation, Vector2.ONE * scale)
	var top_left := -THERMOS_SIZE / 2.0
	draw_texture_rect(THERMOS_TABLE_V3, Rect2(top_left, THERMOS_SIZE), false)
	# Cada sticker va en su lugar fijo del termo (el mismo esquema que en la tienda).
	for id in StickerDefinitions.NAMES:
		if with_stickers.has(id): StickerArt.draw_on_thermos(self, top_left, id, 86.0, 46.0, int(with_stickers[id]))
