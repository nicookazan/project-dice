# Logros y desbloqueos (tema 4)

Contrato del 30/11/2026. Plan y decisiones (rondas 1–4) en Notion: [4. desbloqueos](https://app.notion.com/p/428c28142b55807fbad0c94c751f4aed), dentro de [Pendientes para terminar](https://app.notion.com/p/428c28142b558021b898c49350114a05). Código: `scripts/achievements.gd` (datos y reglas), `scripts/profile_store.gd` (partida guardada v2), `scripts/game.gd` (`progress_facts`), `scripts/main.gd` (`flush_progress`, «Desbloquear todo»), `scripts/start_menu.gd` (aviso y Colecciones), `scripts/achievement_shelf.gd` (vitrina), `scripts/achievement_art.gd` (íconos).

## Qué está bloqueado

De entrada está todo menos estas 28 (`Coins.LOCKED`). Desbloquear una medalla la suma al pozo de la tienda (y a las ventajas por saltear) **desde la jugada siguiente**; nunca se regala.

| Medalla | Se desbloquea con |
| --- | --- |
| C76 Ñapa … C82 Ojo que todo lo ve (legendarias por nivel) | «Nivel N completo»: haber vencido a los 3 jefes del nivel N, sumando jugadas (en el 7, las tres formas de Dios) |
| C20 Tirada permanente | «Nivel 5»: llegar al nivel 5 |
| C52 Mano extra | «Ateo»: vencer a Dios (cualquiera de sus formas) |
| C83 Obelisco, C84 Asado, C85 Copa del mundo, C86 Tango, C87 Mate (icónicas) | Vencer a La Semilla con el vaso de cuero, las Brasas, el Barril, la Bobina y el Remendado. La misma victoria desbloquea el vaso siguiente de la cadena (tema 5, [VASOS.md](VASOS.md)) |
| Regalo del vendedor | Terminar el tutorial (ya existía) |
| Cazajefes, Brasero, Sudestada, Tormenta, Terruño, Pampero, Herrería, Alambre de cobre, Fiebre del oro, Quebracho, Seises, Servida, Colección | Desde el 01/12/2026, el logro cuyo ícono las muestra: Cazador de guardianes; Cinco de fuego, agua, electricidad, tierra y viento; Cinco de hierro, cobre, oro y madera; Generala de seises; Servida; Libreta llena |

Todos los desbloqueos son **por partida guardada**: cada una de las tres ranuras tiene los suyos.

## Logros (30)

Ids estables en inglés (para mapearlos a Steam más adelante); orden de la vitrina en `Achievements.GROUPS`.

- **Progreso**: Nivel 3, Nivel 5, Nivel 7 (llegar a ese nivel; llegar a uno da los anteriores), Ateo.
- **Jefes**: Nivel 1 completo … Nivel 7 completo, Cazador de guardianes (los 21).
- **La Semilla**: uno por vaso (`seed_classic` … `seed_mixed`). Cada uno da la icónica de su vaso y libera el vaso siguiente: cuero → Barril → Remendado → Brasas → Bobina (`Cups.unlocked_by_achievement`; el vaso no va en `unlocks`). La vitrina y el aviso del menú lo dicen («Nuevo vaso: …»).
- **Elementos** (5) y **materiales** (4): anotar escalera, full o generala con los 5 dados del mismo elemento o material (los cinco en la misma combinación).
- **Combinaciones**: Generala de seises, Servida (generala en la primera tirada), Libreta llena (las 7 categorías en una misma partida).
- **Tutorial**: Tutorial completado.

Cada logro desbloquea la medalla que muestra su ícono (pedido del autor, 01/12/2026); solo Nivel 3 y Nivel 7 no desbloquean nada y quedan en la vitrina.

## Cuándo se registra

- La jugada anota **hechos** en `Game.progress_facts` (no se guardan con la jugada): nivel alcanzado (al entrar a un nivel), jefe vencido (id del catálogo), La Semilla vencida (con el vaso) y cada mano anotada (`Achievements.hand_fact`).
- `Main.flush_progress()` (al principio de cada `render`) los pasa enseguida a la partida guardada con `ProfileStore.record_progress`: **en el momento**, no al terminar la jugada. Si después se cierra el juego, no se pierde nada.
- No suman: la jugada debug, la de semilla elegida, el tutorial (que da solo su logro al terminar) y una partida con «Desbloquear todo».
- Los jefes vencidos siguiendo después de La Semilla (modo sin fin, tema 2) también cuentan; seguir no da otro vaso ni otra icónica.
- «Ir a otro nivel» pasa a ser solo de la jugada debug (que no suma nada); se saca de la versión final junto con ella.

## Aviso y vitrina

- **Aviso** al volver al menú inicial (`StartMenu.unlock_notice`): lo conseguido desde la última vez (clave `unseen`), con el ícono del logro y la medalla que entra a la tienda; hasta 5 filas y «Y N más». «Seguir» lo da por visto. Como se guarda, también aparece si el juego se cerró antes. El logro del tutorial no se repite ahí (ya tiene su ventana).
- **Colecciones → Logros**: vitrina con los 30 logros en tres estantes; lo conseguido en color, lo que falta en silueta. La ficha dice grupo, condición, progreso de jefes (por ejemplo «Falta (1/3)») y qué desbloquea.
- **Colecciones → Medallas y monedas**: las bloqueadas se ven en silueta y la ficha dice «Bloqueada: …» con el logro y el progreso; las ya desbloqueadas, «Desbloqueada».

## «Desbloquear todo»

Botón en cada ranura del panel de progreso (Opciones → progreso), con dos confirmaciones. Pone `unlock_all` en sí: todo lo bloqueado entra a la tienda de esa partida guardada y desde ahí no suma logros ni jefes vencidos. **Irreversible**: solo se deshace borrando esa partida. No toca las otras ranuras. Una ranura vacía no lo ofrece.

## Partida guardada v2

Ver [PARTIDAS-GUARDADAS](PARTIDAS-GUARDADAS.md#versión-2-tema-4-30112026). Claves nuevas: `bosses_defeated`, `unseen`, `unlock_all`. Las partidas v1 se convierten al leerlas y se reescriben en v2 al guardar.

## Arte

- Íconos de logros: `assets/art/pixel-v3/logros-v1.png` (`tools/art/make_logros_v1.py`): la medalla con la que tiene que ver cada logro, con borde de oro y colgada de una cinta celeste y blanca; los de nivel llevan el número.
- Icónicas: nuevos dibujos en `tools/art/bocetos-formas/glifos.py` (obelisco, asado a la parrilla, copa del mundo, bandoneón y mate) sobre el Sol de Mayo de siempre. En `medallas-v1.png` solo cambiaron esas 5 celdas (comprobado píxel por píxel). El reparto entre vasos es una propuesta del 30/11 a confirmar por el autor.

## Brillo de las icónicas (01/12/2026)

Las 5 icónicas tienen una animación leve: una franja de luz diagonal las cruza cada 3,2 segundos (tarda 0,9), en píxeles enteros del arte, y cada una arranca en otro momento para que no brillen juntas (`scripts/iconic_shine.gdshader`, aplicado en `CoinArt`). No brillan en silueta (bloqueadas en Colecciones) ni con «Movimiento reducido». Revisión: `tests/iconicas_brillo_review.gd`.

## Pruebas

`tests/achievements_tests.gd` (datos, hechos de la jugada, registro inmediato, exclusiones, migración v1, tienda sin bloqueadas, aviso, vitrina, estante, «Desbloquear todo»). Capturas: `godot --path . --script res://tests/logros_review.gd` → `test-results/logros/`.

## Pendiente

- Reparto de icónicas por vaso confirmado y vasos implementados el 01/12/2026 ([VASOS.md](VASOS.md)).
- Logros de sinergias (tema 7).
- Balance (tema 6): cuánto cuesta en la práctica cada legendaria.

## Logros de sinergias (01/12/2026, tema 7)

12 logros más (42 en total) en el grupo «Sinergias», cada uno desbloquea una medalla de sinergia (C88–C99): la primera sinergia, las 5 de cada material, las 4 de cada elemento, tres en una misma combinación y las 20. La partida guardada suma la clave opcional `synergies_seen` (sin cambiar la versión). La vitrina pasa a dos páginas. Ver [SINERGIAS.md](SINERGIAS.md).

## Maestría, derrotas y modo sin fin (tema 8, 2 de diciembre de 2026)

Doce logros nuevos (54 en total). Grupo nuevo «Maestría» en la vitrina, que muestra el avance de los que cuentan («41/50»).

| Logro | Condición | Desbloquea |
| --- | --- | --- |
| Pares, Dobles, Tríos, Escaleras, Full, Póker y Generalas de memoria | Anotar 50 veces ese grupo, sumando partidas (`{"kind": "uses"}`) | Yunta, Espejo, Tercero en discordia, Escalafón, Casa llena, Mazo marcado, Medalla en blanco |
| Maestro | Los siete de memoria (`all_mastery`) | Nada (vitrina) |
| Duro de matar | Perder 10 partidas: jugadas menos ganadas (`losses`) | Calavera |
| Siete vidas | Salvarse 7 veces con la calavera, sumando partidas (`skull_saves`) | Nada |
| Más allá / Sin fin | Llegar al nivel 14 / 21 después de La Semilla (`endless_level`, grupo Progreso) | Nada |

- Los de perfil (`uses`, `all_mastery`, `losses`, `skull_saves`) se miran con los datos de la partida guardada: `Achievements.earned_by_profile`, desde `record_progress` y `record_run`. Una partida vieja que ya tiene 10 derrotas desbloquea la Calavera en el próximo registro.
- Cuentan las manos de la campaña, de los vasos y del modo sin fin (ahí la mano solo suma su grupo, sin otros logros). No cuentan la jugada debug, la de semilla elegida ni el tutorial. Con «Desbloquear todo» se cuentan los grupos y las salvadas, pero no se suman logros.
- Íconos en `logros-v1.png` (`tools/art/make_logros_v1.py`): cada uno muestra la medalla que desbloquea; Maestro, la estrella en escarapela; los de la calavera, la calavera; los del modo sin fin, el número del nivel.
