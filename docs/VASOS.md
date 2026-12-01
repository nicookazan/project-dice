# Vasos (tema 5)

Contrato del sistema de vasos. Plan y decisiones: [5. vasos nuevos](https://app.notion.com/p/429c28142b55808b89f0f73b01043f46) (rondas 1–5, 01/12/2026). Bocetos aprobados: https://claude.ai/artifact/TSRSPd51HGTPs1y921Ezb7.

## Qué es un vaso

- Se elige antes de empezar una jugada de campaña. Cambia **solo cómo arrancan los cinco dados**; el resto de las reglas es igual.
- No hay dificultad aparte: alcanzan los vasos.
- El tutorial siempre se juega con el vaso de cuero.
- **Tienda y recompensas (01/12/2026, pedido del autor):** con los cuatro vasos que arrancan con mejoras (todos menos el de cuero) la sección de **componentes de la tienda queda cerrada** toda la jugada (el paño oscurecido con su perspectiva y la palabra DESHABILITADA en letra pixel, `tienda-componentes-deshabilitada-v1.png` de `tools/art/make_tienda_deshabilitada_v1.py`; sin ofertas ni renovar) y **los jefes no dan gema** de recompensa. Los rivales siguen dando su mejora de número. La tienda se sortea igual que con el de cuero y después se vacían los lugares de componentes: las demás secciones y el azar no cambian (`Cups.components_shop`, `Game.components_closed`).

## Los cinco vasos

| Id | Nombre | Cómo arrancan los 5 dados | Se desbloquea | Icónica |
| --- | --- | --- | --- | --- |
| `classic` | Cuero | Sin mejoras (como siempre) | De entrada | C83 Obelisco |
| `materials` | Barril | Cada uno con un material al azar: hierro, cobre, oro o madera | La Semilla con el de cuero | C85 Copa del mundo |
| `mixed` | Remendado | Cada uno con **una sola** mejora al azar: una gema, un material o un elemento | La Semilla con el Barril | C87 Mate |
| `elements` | Brasas | Cada uno con un elemento al azar | La Semilla con el Remendado | C84 Asado |
| `electrician` | Bobina | Los cinco con electricidad y cada uno con un metal al azar: hierro, cobre u oro | La Semilla con las Brasas | C86 Tango |

## Sorteo del arranque

- `Cups.apply_start(dice, id, run_seed)`, llamado por `Game.begin_campaign(seed, definitions, cup_id)` sobre los dados recién creados.
- **Tope de repetidos (5.11):** como mucho 2 dados con la misma mejora. Cada opción entra `MAX_REPEATS` (2) veces en una bolsa y se saca sin reponer. La electricidad fija de la Bobina no cuenta.
- **Remendado:** para cada dado se sortea primero el tipo (gema, material o elemento, con igual chance) y después la mejora de la bolsa de ese tipo.
- **Azar propio:** el generador del arranque se siembra con `hash("cup:<id>:<semilla>")`; el `rng` de la jugada no se toca. Con el vaso de cuero la jugada sale idéntica a la de antes, y elegir otro vaso no cambia jefes, tienda ni recompensas. Misma semilla y mismo vaso dan los mismos dados (también «Reintentar misma semilla», que conserva el vaso).
- Los datos (opciones, tipos, fijos) viven en la tabla `Cups.DATA`; no hay balance en el código.

## Desbloqueo

- Se deriva de los logros de La Semilla que ya existían (`seed_<vaso>`, tema 4): un vaso está libre si la partida guardada tiene el logro del vaso anterior de la cadena, o si eligió «Desbloquear todo». La partida guardada **no** tiene claves nuevas (sigue en la versión 2).
- `Cups.unlocked_by_achievement(logro)` dice qué vaso libera cada logro: la vitrina lo muestra («Desbloquea el vaso …») y el aviso del menú agrega «Nuevo vaso: …». La Bobina (`seed_electrician`) solo da su icónica.
- Ganarle a La Semilla siguiendo después (modo sin fin) no da otro vaso (tema 2).

## Pantalla «Elegí un vaso»

- Es un modo propio: en «Elegí un modo» están **Campaña** (siempre con el vaso de cuero), **Vasos** (abre esta pantalla, en el lugar del primer «Próximamente») y un «Próximamente» en gris. «Vasos» abre la pantalla aunque solo esté libre el de cuero, así se ve qué falta desbloquear (`main.gd: open_cups`).
- Al pasar el mouse por los vasos no sale ningún recuadro de ayuda: el nombre y qué cambia se leen debajo.
- Los cinco en fila, en el orden de la cadena, animados (`scripts/cup_preview.gd`). Los bloqueados en silueta, con la condición («Vencé a La Semilla con el Barril.»). Clic o foco elige; «Jugar con …» arranca; «Volver» vuelve a elegir modo.
- **Último vaso (5.14):** queda elegido el último usado en esa partida guardada. Se guarda en `preferences.cfg`, clave `last_cups` (`{"1".."3": id}`), sin subir la versión de las preferencias; si ese vaso ya no está libre, queda elegido el de cuero.
- **Jugada debug:** «Nueva partida debug» abre la misma pantalla con los cinco libres y no cambia el último vaso. En desarrollo, `--cup=<id>` lo fuerza (`Jugar-jefe.cmd <jefes> <vaso>`).

## Arte

- `assets/art/pixel-v3/vasos/`, generado por `tools/art/make_vasos_v1.py` desde los bocetos aprobados (`tools/art/bocetos-vasos/`). Misma silueta que `vaso-v3.png` (72×94 lógicos, dibujado ×2 con NEAREST): sirven sin cambios el brillo `vaso-brillo-v3.png` y el aro de `bar_props`.
- Por vaso: hoja de cuadros en grilla (`vaso-<id>-v1.png`, 10 cuadros por segundo), versión para «Reducir destellos» (`-calmo-v1.png`) y pared delantera cuadro por cuadro, en la misma grilla (`-frente-v1.png` y `-frente-calmo-v1.png`, recortada con la geometría del interior y no por el verde del paño, porque la Bobina no tiene paño). La pared la dibuja `scripts/cup_front.gd` con el reloj del fondo, tanto en la tirada como cuando se mandan dados al vaso (`CupEntry`): siempre es la del vaso elegido y va en el mismo cuadro que él.

| Vaso | Cuadros | Animación | Con «Reducir destellos» |
| --- | --- | --- | --- |
| Barril | 1 | — | Igual |
| Remendado | 24 (12 × 2) | Reflejo fijo en los metales y un destello diagonal cada 2,4 s, solo sobre metal | Quieto, sin destello |
| Brasas | 150 (15 × 10) | Las grietas laten sin parar (golpe fuerte y suave cada 1,5 s) y el color pasa lento de un elemento al siguiente: fuego, electricidad, agua, viento, tierra (1 s quieto, 2 s de pasaje) | El mismo pasaje de color, sin latido ni chispas (50 cuadros) |
| Bobina | 12 | Interior de cobre bobinado; chispitas celestes que saltan sobre el alambre | Quieta, sin chispas |

- El reloj es de presentación (`Backdrop.elapsed`, que solo corre con movimiento; la tirada lo continúa en `CupThrow`). Con movimiento reducido se ve el primer cuadro. Nunca usa el azar de la jugada.
- `Cups.frame(id, segundos, animado, tranquilo)` devuelve textura y región; lo usan `backdrop.gd`, `cup_throw.gd` y `cup_preview.gd`.

## Guardado de la jugada (pruebas en memoria)

- `Game.cup_kind` entra en `snapshot()`; `SaveStore` pasa a la versión 16 (`save_migrations.gd: cups_v16`, las jugadas anteriores con el vaso de cuero). El validador rechaza un vaso desconocido.

## Pruebas

`tests/cups_tests.gd`: datos y hojas, cadena de desbloqueo, arranque de cada vaso en varias semillas (forma, tope de repetidos, reproducible, sin correr el azar de la jugada), tutorial con el de cuero, guardado v16, preferencias, pantalla de elección (silueta, condición, «Jugar», último vaso, «Volver»), aviso del vaso nuevo, jugada debug y vaso bloqueado. Capturas: `tests/cups_review.gd`.

## Pendiente

- Balance: un vaso con mejoras de entrada facilita la jugada; se mide en el tema 6 (simulación).
- Prueba del autor en el juego.

## Tienda después del jefe (01/12/2026, tema 7)

Con los cuatro vasos que arrancan con mejoras, la sección de componentes abre en la tienda después del jefe y vende solo elementos (también al renovar), para poder armar sinergias. Con el vaso de cuero no cambia nada. Ver [SINERGIAS.md](SINERGIAS.md).
