# Sinergias material × elemento (tema 7)

Implementado el 01/12/2026 en `feature/sinergias`. Plan y decisiones: [7. sinergias](https://app.notion.com/p/429c28142b558082a7f3fb7a100e7978) (rondas 1–3 del tema 7). Bocetos de las animaciones aprobados en https://claude.ai/artifact/8JSjFSb1ko8YZFTHS1KEbA (ronda 2, una chispa y una conexión por elemento). Los números son provisionales hasta el tema 6 (balance).

## Reglas

- Hay 20 sinergias, una por cada par material × elemento: 4 materiales (hierro, cobre, oro, madera) × 5 elementos. Las gemas no tienen sinergias.
- **Mismo dado (12):** un dado con ese material y ese elemento. Vale cuando el dado está en la combinación anotada; las partes de tirada (Veleta, Turbina, Raíz, Polvo de oro) valen cuando se tira.
- **Entre dados (8):** dos o más dados **de la combinación** con el **mismo material y el mismo elemento** (decisión 7.7). Un solo dado no alcanza, salvo con la medalla de ese material. El efecto lo recibe cada dado de la pareja. Los sobrantes no cuentan (salvo Surco, para las de tierra). Temple, además, deja de borrar el hierro al relanzar cuando la pareja está en la mesa.
- Cada pieza sigue haciendo lo suyo; la sinergia agrega o cambia una sola cosa.
- Un jefe que suspende el material o el elemento del dado apaga sus sinergias.
- Todo pasa por `Rules.score`: la previsión coincide con la anotación. En la libreta cada aporte es una ficha «Sinergia · Nombre» en el color de su elemento (fuente `synergy:<id>:<dado>`).
- Ninguna sinergia usa azar: las jugadas por semilla no cambian (salvo por los efectos mismos).
- «Activa» = sus dados están en la combinación anotada, aunque esa mano no sume nada por ella (para los logros y Colecciones).

| | Fuego | Agua | Electricidad | Tierra | Viento |
|---|---|---|---|---|---|
| Hierro | Forja · mismo | Temple · entre | Electroimán · mismo | Veta · entre | Veleta · mismo |
| Cobre | Soldadura · entre | Pátina · mismo | Conductor · mismo | Descarga a tierra · entre | Turbina · mismo |
| Oro | Crisol · mismo | Batea · entre | Contacto · mismo | Yacimiento · entre | Polvo de oro · mismo |
| Madera | Leña · mismo | Riego · entre | Rayo · entre | Raíz · mismo | Barrilete · mismo |

Textos y números en `scripts/synergies.gd` (`DATA`, `NUMBERS`).

## Oro nuevo (7.9, 7.17)

El oro deja de funcionar como el hierro (`Materials.TABLE.gold.base = "gold"`): no acumula puntos y paga **+$3 por cada dado de oro de la combinación de la mano que gana el encuentro**. Se cobra con la recompensa (`payout.gold`). Crisol lo duplica si el fuego se activó; Batea lo lleva a +$6; Yacimiento lo paga al anotar cada mano (y no otra vez al ganar). Los jefes que suspenden el hierro ya no apagan el oro. La migración vieja de tablas (TX4) sigue sumando el oro con el precio del hierro.

## Medallas y logros (7.12, 7.15, 7.16)

- **Medalla y sinergia sobre lo mismo:** la sinergia duplica el efecto de la medalla en ese dado. Vale para las medallas de un elemento o material puntual (Brasero, Herrería, Alambre de cobre), Tormenta (por dado cargado), Terruño (por dado de tierra) y Fiebre del oro (dado de oro con sinergia activa en la mano ganadora). Las medallas que son reglas sí/no (Pampero, Quebracho, Sudestada) no tienen qué duplicar.
- **12 medallas de sinergia (C88–C99)**, bloqueadas, cada una desbloqueada por su logro: Afinidad (+3 puntos por sinergia activa), Fragua / Cable pelado / Orfebre / Carpintero (las de entre dados de ese material con un solo dado), Fogón y Aljibe (fuego y agua con cualquier número en sus sinergias), Pararrayos (una coincidencia de más), Surco (la pareja de tierra cuenta los sobrantes), Remolino (el viento con sinergia gana el doble por relanzamiento), Reacción en cadena (×1,5 con 3 o más) y Alquimista (+1 mult por sinergia).
- **12 logros** en el grupo nuevo «Sinergias»: la primera, las 5 de cada material, las 4 de cada elemento, tres en una misma combinación y las 20. La partida guardada lleva las vistas en la clave opcional `synergies_seen` (no cambia la versión).

## Tienda después del jefe (7.10, 7.14)

Con los cuatro vasos que arrancan con mejoras, componentes abre **solo en la tienda después del jefe** y vende **solo elementos** (`Game.elements_only_shop`, también al renovar). Con el vaso de cuero no cambia nada.

## Interfaz

- **Ficha del dado:** en la ventana de arriba, una línea por sinergia del dado en la mesa (las de entre dados dicen «con otro dado igual»).
- **Libreta:** una ficha por aporte de sinergia.
- **Colecciones · Sinergias** (`synergy_book.gd`): la tabla 4 × 5 con el dado de cada par; las ya activadas se ven enteras.
- **Logros:** la vitrina pasa a dos páginas (42 logros).
- **Mesa** (`synergy_fx.gd`): una chispa por elemento en los dados con sinergia de mismo dado, y una conexión por elemento entre los dados iguales del grupo armado (o de la selección): brasas / mecha, gotas / corriente, rayito / arco, piedritas / raíz, remolino / ráfagas. Si los dados están pegados en la fila del grupo, la conexión pasa en arco por arriba. Con «Reducir movimiento», velocidad 0 o «Reducir destellos» queda quieta.

## Pruebas y capturas

`tests/synergy_tests.gd` (cada sinergia, medallas, partes de tirada, oro, logros, tienda, previsión = anotación, guardado y la capa de animación). Capturas y cuadros animados con `tests/sinergias_review.gd` (sin `--headless`) en `test-results/sinergias/`. Se actualizaron las pruebas históricas que usaban hierro + fuego, cobre + agua o cobre + viento en un mismo dado (ahora arman Forja, Pátina y Turbina) y las que daban al oro la mecánica del hierro.

## Pendiente

- Balance de todos los números (tema 6).
- Prueba del autor en el juego.
- Arte final de las 12 medallas (hechas con el generador de siempre, sin boceto aparte).
- Notion a mano: marcar el tema 7 como implementado.
