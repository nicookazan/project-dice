# Menú y recorrido del nivel de prueba

Paso 14 completado el 26 de octubre de 2026. Conserva los objetivos y reglas vigentes; D05 se concreta como decisión de implementación de presentación, sin atribuirla a una aprobación previa del usuario.

Actualización del paso 15: [guardado y Continuar](GUARDADO-Y-CONTINUAR.md) implementados. La evidencia de 978 comprobaciones al final de este documento corresponde al cierre histórico de 14; la suite actual tiene 1083 sin fallos.

## Menú en la mesa y selección de encuentro (25/11/2026, D20)

El menú inicial ya no es un recuadro: los botones (Continuar partida, Nueva partida, Colecciones, Opciones, Salir y, en desarrollo, Nueva partida debug) van sobre el paño izquierdo (`scripts/start_menu.gd`). Nueva partida elige el modo en el paño del medio (Campaña; los otros en gris) y Campaña arranca directo (25/11, a pedido del autor: el tutorial se pregunta solo la primera vez, sin progreso o con uno recién creado, y después se juega desde Opciones → «Jugar el tutorial»). En el menú no hay mano en la ventana y del fondo solo responde el mate. El anuncio de nivel se reemplazó por la selección de encuentro (`scripts/encounter_lobby.gd`, fases `level_intro` y `lobby`): objetivo, «Jugar contra…», nivel · rival · jefe en chico, «Saltear» en gris, «Ir a la tienda», y Opciones y Abandonar partida donde va la libreta. El poder del jefe se lee al pasar el mouse por la mano (el recuadro sale debajo de la mano) y en Recorrido (M). «Ir a otro nivel» sigue en el menú de la partida (desde el 30/11/2026, solo en la jugada debug) y lleva a la selección del primer encuentro de ese nivel.

## Ir a otro nivel (08/11/2026)

En la campaña debug, el menú de la partida (botón «Menú») ofrece «Ir a otro nivel» (desde el 30/11/2026 es una herramienta de debug: no aparece en la campaña normal y se saca de la versión final junto con la jugada debug). El selector lista los siete niveles con su ambiente. Al elegir uno se va a su presentación (`level_intro`) desde el primer rival, hacia adelante o hacia atrás. Se conservan plata, dados (con sus mejoras), monedas y stickers, y se pierde el encuentro en curso. Si ya estás en la presentación de un nivel, ese nivel no se puede volver a elegir. `Game.jump_to_level(index)`:
- **Niveles anteriores al elegido:** quedan como superados en el recorrido. Si nunca se entró a uno, se sortea su jefe en ese momento.
- **Niveles posteriores:** se olvidan; su jefe se vuelve a sortear al llegar.

Así `Campaign.valid_progress` y el guardado siguen siendo válidos. Está bloqueado en el menú principal y con una compra, un paquete de stickers o un paquete de monedas a medio resolver (`Game.LEVEL_JUMP_BLOCKED`). El nivel de prueba suelto (40 → 70 → 110) no lo ofrece. Funciona en cualquier partida, también en la normal. Pruebas en `tests/level_jump_tests.gd` y captura con `tools/art/bocetos-dios/capture_selector.gd`.

## Inicio y navegación

La aplicación abre en `menu`: Nueva partida, Opciones y Salir. Desde 15 muestra Continuar solo con un guardado válido activo, o Recuperar respaldo y continuar cuando existe respaldo válido. Opciones muestra controles y el interruptor de pantalla completa; F11 o Alt+Enter la alternan y restauran el modo de ventana previo, sin cambiar la partida. La pantalla completa se guarda en las preferencias y el juego arranca así (ver PRESENTACION-Y-ACCESIBILIDAD).

Nueva partida usa `begin_run()` para limpiar deuda, inventario, stickers, caras, mejoras, efectos, roturas, compras y decisiones pendientes, y entra en `level_intro`. Anuncia 40 → 70 → 110 y la generala prohibida del jefe. `begin_level()` inicia únicamente el primer encuentro. No hay tienda inicial: cuero, cinco dados base, cero monedas y $0.

El constructor del motor y `restart()` conservan su uso de inicialización en `play` para consumidores de reglas y pruebas; la aplicación usa las operaciones de sesión `begin_run()`, `begin_level()` y `return_to_menu()`. Los estados de sesión se incluyen en el snapshot existente; aún no se escriben archivos de guardado.

## D05 aplicada

Recorrido se consulta mediante el botón superior o M, también desde cobro, reparación y final. Muestra objetivos, estado de cada encuentro y regla del jefe. Es una proyección separada del estado, sin botones que permitan elegir otro rival. La tienda solo permite avanzar al siguiente: rival 1 → rival 2 → jefe.

Desde 15, Menú guarda y conserva la sesión. Abandonar partida es una acción separada con confirmación, que la retira de Continuar. Cerrar la ventana confirma Guardar y salir; un error de guardado mantiene la partida abierta. Seguir jugando, Escape o cerrar la confirmación conserva la sesión. Nueva partida que reemplaza un guardado pide confirmación y conserva archivos anteriores. Desde victoria/derrota se puede volver al menú o reiniciar; la sesión anterior permanece cerrada.

## Estados y transiciones

| Fase | Acciones de avance |
|---|---|
| `menu` | Nueva partida → `level_intro`; opciones o salir |
| `level_intro` | Empezar primer encuentro → `play`; abandonar con confirmación |
| `play` | Tirar, agrupar, reservar, usar moneda, anotar → `hand_result` o `lost` |
| `hand_result` | Sin llegar al objetivo, mano siguiente → `play`; objetivo cumplido → solo cerrar y cobrar (D24) |
| `reward` | Cobro ya acreditado; abrir tienda una sola vez → `shop` |
| `repair` | Elegir carcasas y ver costo/saldo; confirmar selección o continuar sin reparar |
| `shop` | Comprar, vender, renovar; continuar únicamente al siguiente encuentro |
| `purchase_target` / `sticker_choice` | Resolver o cancelar según contrato de compras; no saltear el encuentro |
| `won` / `lost` | Final de sesión, menú, nueva partida; derrota también permite misma semilla |

El cobro es una operación atómica dentro de `close_encounter()`: no existe una fase intermedia con plata parcialmente acreditada. Si hay carcasas rotas, entra en reparación después del cobro y antes de tienda o victoria. D08 se conserva también después del jefe. Sin reparaciones pendientes, vencer al jefe llega directamente a `won` y no abre otra tienda.

Si ya se alcanzó el objetivo, solo aparece Cerrar y cobrar: las manos que sobran no se juegan y pagan $2 cada una (D24, 30/11/2026). La recompensa se calcula con manos realmente no gastadas. Perder no acredita plata ni abre tienda. Consultar recorrido, cerrar diálogos o redibujar no vuelve a cobrar, resolver reparaciones ni generar stock.

Generala prohibida impide agrupar cinco iguales como generala. Se pueden anotar como póker (un solo grupo por mano); no se agrupan automáticamente.

## Evidencia

- Suite: **978 comprobaciones, cero fallos**; 938 anteriores y 40 nuevas. `tests/level_flow_tests.gd` y arranque de escena en `tests/run_tests.gd`.
- Recorrido automatizado mediante controles reales de UI, sin modificar resultados, plata ni ofertas: semilla 3, rival 1 con 20 + 40 = 60; rival 2 con 91; jefe con 133. Compra monedas de stock normal. El snapshot final completo (incluido RNG, plata, inventario y eventos) coincide con las mismas acciones sobre el motor. No equivale a una sesión humana ni valida balance.
- Casos controlados separados comprueban mano adicional, derrota sin premio, generala frente a trío/par, reparación final, reinicio total y protecciones contra repeticiones.
- `test-results/tests.json`, sección `level_flow_demo`, conserva la traza natural. `Probar.cmd` repite la suite.
- `tests/level_flow_review.gd` produce once capturas por resolución a 1280×800 y 1440×900: menú, opciones, anuncio, recorrido, abandono, victoria natural, objetivo, cobro, tienda, reparación final y derrota. Prefijos `test-results/1280x800-flujo-` y `1440x900-flujo-`. Ambos procesos terminan sin errores; verifican F11/pantalla completa/restauración en una ventana real y que la partida no cambia.

## Límites

Guardado y Continuar se completaron en 15 (D06 aplicada). Catálogos comerciales finales D01/D02/D04 siguen pendientes: las ofertas normales conservan monedas; las demás familias tienen pruebas explícitas y no se inventaron precios. Siete niveles, otros jefes y arte/audio finales quedan en sus pasos posteriores.

## Saltear (D22, 30/11/2026)

En la selección, «Saltear» responde contra los rivales comunes y muestra debajo el premio. Abre la fase `perk`: la ventana del premio sobre la misma selección, que no se puede dejar pendiente (se elige o se deja), y vuelve a `lobby` con el siguiente encuentro. Código: `Game.skip_encounter`, `pending_perk`, `scripts/skip_perks.gd`, `main.gd: render_perk`.

**D23 (30/11/2026):** la tienda se visita una vez; `exit_shop` deja `shop_closed` hasta ganar otro encuentro y la selección muestra «Se abre después de ganar un encuentro». Donde este documento diga que se puede volver a entrar, manda esto.
