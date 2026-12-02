# Modo sin fin: seguir jugando después de La Semilla

Tema 2 de «Pendientes para terminar». Plan y decisiones en la subpágina de Notion [2. post semilla](https://app.notion.com/p/42ac28142b5580a9b6e5fc0d4a3abdf9) (rondas 1 a 3 y 6, 30/11 y 01/12/2026). Implementado el 01/12/2026 en la rama `feature/sin-fin`.

## Reglas

- Al ganarle a La Semilla la victoria se guarda en ese momento: suma la jugada ganada, el nivel 7 y los logros de La Semilla (vaso siguiente e icónica del vaso).
- Después del derrumbe y los créditos, la pantalla de **recompensas** muestra el premio de este vaso (vaso desbloqueado y medalla icónica; «ya lo tenías» si no es nuevo; la jugada debug o con semilla elegida no desbloquea) y dos botones: **Seguir jugando** y **Terminar**.
- «Terminar» vuelve al inicio, como antes.
- «Seguir jugando» rearma la mesa (sin Matrix ni semilla) y abre la tienda, como después de cualquier jefe. Se conservan plata, dados, medallas, monedas, stickers y vaso. Al salir arranca el **nivel 8**.
- Los niveles siguen numerados (8, 9…) y recorren la campaña **en orden**: el 8 usa el fondo, el tango y los jefes del nivel 1; el 14, los del 7 (el cielo); el 15 vuelve al 1. Nunca la Matrix. La Semilla no vuelve.
- Cada nivel tiene 2 rivales y 1 jefe. El jefe se sortea entre los 3 de su nivel de la campaña, sin repetir los que ya salieron en la jugada: la campaña usa uno, la vuelta 8–14 otro y la 15–21 el tercero. Desde el 22 vuelven a habilitarse los tres (siempre entre los menos usados).
- Se juega hasta perder. Perder después de La Semilla no suma otra jugada ni otra derrota.
- Lo que se juega después no desbloquea nada, salvo los **jefes vencidos**, que cuentan para las legendarias de cada nivel (y para los logros de jefes).
- Se guardan tres **récords** por partida guardada: la mejor mano, el puntaje total sumado después de La Semilla y el nivel más lejano. Se ven en **Estadísticas**, opción nueva del menú principal, junto con jugadas, ganadas y nivel más alto.

## Objetivos (provisionales, tema 6)

El encuentro `step` después de La Semilla (0 = primer rival del nivel 8, contando rivales y jefes) pide `objetivo de La Semilla × 1,15^step`, redondeado a 5. El jefe multiplica además por su dificultad (`k` del catálogo; los guardianes de Dios, por 1). Por nivel sube ×1,52. Tope: 10¹².

| Nivel | Rival 1 | Rival 2 | Jefe (k = 1) |
| --- | --- | --- | --- |
| 8 | 1275 | 1465 | 1685 |
| 9 | 1940 | 2230 | 2565 |
| 10 | 2950 | 3390 | 3900 |
| 11 | 4485 | 5160 | 5930 |
| 12 | 6820 | 7845 | 9020 |

(Con un guardián de 850; La Semilla pide 1200, 1275 o 1350 según el guardián.) El cobro no cambia: $8 por rival y la base de cada jefe.

## Código

- `campaign.gd`: `ENDLESS_FIRST_LEVEL`, `ENDLESS_GROWTH`, `ENDLESS_TARGET_CAP`; `base_level_of(number)`, `endless_target(seed_target, step, k)`, `run_seed_target(levels, selected)` y `endless_level(levels, selected, run_seed, number)`, que arma el nivel con el formato de los de la campaña más `base_level` y `boss`. El jefe lo sortea un generador propio (`"%d:sin_fin:%d"`), sin tocar el azar principal. `valid_progress` acepta niveles 8+ y exige que cada uno sea exactamente el que arma `endless_level`.
- `game.gd`: `endless`, `endless_levels` (niveles 8+ ya armados; `level_index` sigue contando, 7 = nivel 8) y `endless_stats` (`best_hand`, `total`, `level` y `previous`, los récords de la partida guardada al empezar a seguir). `continue_endless()` (solo desde `won` con La Semilla), `current_level()`, `level_at(index)`, `base_level_index()`, `level_boss()`, `has_next_level()`. Con `endless`, `is_seed()` es falso aunque la jugada siga en la tienda de La Semilla. `_add_fact` filtra los hechos: solo pasan `boss` y `endless`.
- `presentation_state.gd`: sin etapa de final con `endless`; la mesa recibe `base_level_index()` como nivel (guardianes, cielo).
- `profile_store.gd`: clave opcional `endless_records` (`best_hand`, `total`, `level`; no cambia la versión 2). `record_progress` sube cada récord por separado con los hechos `{"kind": "endless"}`, también con «Desbloquear todo». `endless_records(data)` los devuelve con ceros.
- `main.gd`: `render_rewards()` con el premio, `keep_playing()`, `render_endless_end()` (derrota: nivel, récords y «Nuevo récord») y `record_finished_run()` sin jugada extra. Debug: «Ir a otro nivel» → «Después de La Semilla» (`Game.jump_to_endless()`).
- `start_menu.gd`: panel `stats` y `stats_lines(data)`.
- Guardado de «Continuar partida» v17 (`save_migrations.gd: endless_v17`): las jugadas anteriores no seguían.

## Pruebas

`tests/endless_tests.gd`: orden de fondos, tabla de objetivos y tope, primer rival = La Semilla, jefes sin repetir hasta el nivel 21 y de nuevo en el 22, mismo sorteo con la misma semilla, hechos filtrados (solo jefes y récords), guardar y continuar idéntico en la tienda y en el nivel 9, niveles guardados inconsistentes rechazados, migración v16, récords que solo suben (también con «Desbloquear todo»), recompensas con «Seguir jugando», mesa sin Matrix, derrota sin jugada extra, «Estadísticas» y el salto debug.

## Pendiente

- Balance de `ENDLESS_GROWTH` con la simulación (tema 6).
- Prueba del autor en el juego.
