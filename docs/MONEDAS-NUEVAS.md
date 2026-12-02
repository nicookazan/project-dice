# Monedas nuevas — catálogo (D03)

**Estado: primera tanda implementada (C07–C51, U01–U08) con la arquitectura de [PLAN-MONEDAS-NUEVAS.md](PLAN-MONEDAS-NUEVAS.md).** Los efectos viven en `scripts/coins.gd` como datos (`effects`) y los evalúa `scripts/coin_effects.gd`; sumar una moneda es escribir una fila, sin tocar `rules.gd` ni `game.gd`. Todos los valores, precios y probabilidades siguen **provisionales** (D01/D02/D04 pendientes) hasta la simulación de balance (fase 9, no hecha). El arte es provisional: las monedas nuevas muestran una moneda en blanco con su abreviatura.

## Decisiones aplicadas al implementar

- **Mult de mano** (C17, C36, C39, C40, C41, C48, C50…): suma a cada grupo que sea combinación, nunca a los sobrantes. Hay un solo grupo por mano (D21).
- **Puntos de mano** (C18, C37, C38, C42, C49): fila plana propia, sin multiplicar (como la fila DEBUG). Los puntos por dado y por combinación sí se multiplican.
- **Por dado** (C22–C24, C29–C34): los puntos cuentan en los cinco dados; el mult (C22–C24, C35) solo en dados dentro de una combinación.
- **Crecientes** (C48–C51): el contador avanza al cerrar el evento y rinde desde el siguiente; la previsión no modifica el estado; un jefe que suspende la moneda no frena el contador.
- **C18:** `strength` 40 y `grace`; cada tirada resta los dados tirados; la primera tirada tras comprarla no resta. A 0 se quita del inventario, se registra el evento `coin_broken` y el mensaje avisa. Suspendida por jefe: ni aporta ni se desgasta.
- **C19:** el saldo puede llegar a −$10 en compras y renovaciones de tienda; vender paga $1. Las reparaciones ya admitían deuda sin límite (comportamiento previo, sin cambios).
- **C45:** −20 % con redondeo al más cercano (4→3, 6→5, 9→7, 14→11) en ofertas y renovaciones. El contador de renovación sube sobre el precio base.
- **C21 / U06:** una renovación gratis por visita; no sube el contador de su sección. U06 suma una más.
- **C43 / C44:** capacidad calculada (`Coins.capacity`). No se puede vender una moneda de ranura si quedarían más monedas que ranuras. La suspensión por jefe no reduce la capacidad.
- **C25:** conjuntos 1234, 2345, 3456 y 4561; base 20 (servida 25); el quinto dado es sobrante.
- **C26:** solo el dado que sale 1. Al armar el grupo se elige la asignación que da la mejor categoría y, a igualdad, la mayor suma de caras; en empate total, los números más bajos. Se guarda en `group.assigned` (id de dado → número), por lo que previsión, anotación y guardado coinciden. El número imitado cuenta para puntos del dado, mejoras globales, paridad y monedas por número. Optimiza el grupo, no la mano completa.
- **C27 / U08:** relanzar un solo dado no gasta tirada pero cuenta como tirada hecha (la mano deja de ser servida). Se usa automáticamente si hay una fuente disponible (C27 primero, después un token de U08). C27 se renueva cada mano; el token de U08 también se descarta al terminar la mano.
- **C28:** un par también cuenta como doble par para las monedas de categoría (no cambia su base ni los stickers).
- **C46:** la marca `shell_saved` vive en el dado; el sorteo de rotura se consume siempre. **C47:** mitad de costo por gema, redondeo hacia arriba. **U07:** solo en la fase de reparación; la gema elegida más cara sale gratis.
- **U01** pasó a 1 y 4 (id `boost`); U03 es 2 y 5; U04 es 3 y 6. Los impulsos se acumulan (`Game.impulses`).
- **U05:** flag de mano que se limpia al anotar; entra como factor ×2 en cada grupo con combinación.
- **Tienda:** sorteo por etapas (tipo 75/25 → rareza → moneda uniforme, datos en `shop_tables.coin_type_weights` y `coin_rarity_weights`). Las etapas con una sola opción no consumen azar; las vacías se renormalizan.
- **Guardado v7** con migración idempotente desde v6 (impulsos en lista, `shell_saved` por dado, contadores nuevos y tablas de tienda).

## Pendiente
Arte final de las monedas nuevas (fase 8), simulación de balance (fase 9), sesión humana de juego (D11) y actualizar a mano el tablero de Notion.

Notación: **+x/+y** = x puntos / y multiplicador. Los decimales se conservan y se redondea una sola vez al total de mano (0,5 hacia arriba). Los puntos de las monedas por dado cuentan **los cinco dados**, sobrantes incluidos, igual que Pares/Impares.

## Rarezas y probabilidades (provisional)

| Rareza | Probabilidad por oferta | Precio | Reventa |
|---|---|---|---|
| Común | 60 % | 4 | 2 |
| Rara | 28 % | 6 | 3 |
| Épica | 9 % | 9 | 4 |
| Legendaria | 3 % | 14 | 7 |

**La rareza de cada moneda es un punto de partida.** Su asignación final queda a cargo de Claude durante las pruebas de balance: se corre una simulación por moneda, se mide cuánto aporta y cuán fácil rompe el juego, y se sube o baja la rareza (o se ajusta el valor) según el resultado. Cada cambio se registra acá.

Un uso: Común 70 %, Rara 25 %, Épica 5 %; precio 2 / 3 / 5; reventa 1 / 1 / 2. Se mantiene la exclusión de pasivas ya poseídas. Excepción de reventa: Moneda de oro (C19).

## Pasivas

### Mult por combinación (+1 mult; completan C01–C04)

| Código | Moneda | Rareza |
|---|---|---|
| C07 | Par: +1 mult a cada par | Común |
| C08 | Doble par: +1 mult | Común |
| C09 | Trío: +1 mult | Común |

### Puntos por combinación (+x puntos al anotar esa combinación)

| Código | Moneda | Puntos | Rareza |
|---|---|---|---|
| C10 | Par | +10 | Común |
| C11 | Doble par | +14 | Común |
| C12 | Trío | +12 | Común |
| C13 | Escalera | +16 | Común |
| C14 | Full | +18 | Común |
| C15 | Póker | +22 | Común |
| C16 | Generala | +30 | Rara |

Bases actuales: Par 5, Doble par 15, Trío 10, Escalera 20, Full 30, Póker 40, Generala 50.

### Generales

| Código | Moneda | Efecto | Rareza |
|---|---|---|---|
| C17 | +1 mult | +1 mult plano a toda mano | Rara |
| C18 | Moneda gastada | Entra con **+40 puntos**; cada dado relanzado le resta 1 (ver reglas). A 0 se rompe y desaparece | Rara |
| C19 | Moneda de oro | Cuesta 10. Permite comprar hasta saldo **−10**. Se vende por **1** | Rara |
| C20 | Tirada permanente | +1 tirada por mano (4 en vez de 3) | Legendaria |
| C21 | Renovación gratis | La primera renovación de cada visita a la tienda es gratis; el resto se pagan | Común |

**C18.** Resta 1 por **cada dado que se tira**, incluidos los 5 de la primera tirada de cada mano. Única excepción: la **primera tirada de la primera mano del primer encuentro luego de comprar la moneda** no resta, para que el +40 inicial sea utilizable. En los demás rivales, la primera tirada sí resta. La pérdida es permanente entre manos y encuentros (el estado vive en la instancia y se guarda). Al llegar a 0 se rompe y libera la ranura.

**C19.** El saldo puede ser negativo. La deuda no tiene intereses ni vencimiento; se paga con ganancias futuras. Vender la moneda paga 1, así que nunca sale a mano: es crédito a propósito. Hay que mostrar el saldo negativo en la interfaz.

**C21.** "Una renovación gratis" es **una por visita en total**, no por sección: renovar una sección la gasta y las otras tres pagan su contador normal.

### Por tipo de dado (+1 punto / +0,5 mult **por dado**)

| Código | Moneda | Cuenta dados con | Rareza |
|---|---|---|---|
| C22 | Dados de metal | cuerpo de acero o cobre | Rara |
| C23 | Dados elementales | cualquier elemento (fuego, agua, electricidad, tierra, viento) | Rara |
| C24 | Gemas | cualquier gema (esmeralda, rubí, zafiro, diamante) | Rara |

Se propuso +1/+1; queda en **+1/+0,5** hasta probar. Con cinco dados del mismo tipo: +5 puntos y +2,5 mult.

### Cambian una regla

| Código | Moneda | Efecto | Rareza |
|---|---|---|---|
| C25 | Escaleras de 4 | La escalera se arma con 4 dados; el quinto queda **afuera** (sobrante) | Épica |
| C26 | Comodín | El **dado 1** funciona como comodín en los grupos y **vale el número que imita** (en un trío de 6 con un 1, ese 1 vale 6); brilla al activarse | Épica |
| C27 | Relanzo libre | Una vez por mano, relanzar **un solo dado** no gasta tirada | Épica |
| C28 | Par doble *(experimental)* | Un par cuenta también como doble par | Rara |

C26 y C28 son para probar cómo se usan. C27 salía "muy roto" en versión libre; con el límite de una vez por mano queda Épica. Si sigue roto, subir a Legendaria.

### Por número

| Código | Moneda | Efecto | Rareza |
|---|---|---|---|
| C29–C34 | Uno … Seis | +5 puntos por cada dado con ese número | Común |
| C35 | Seises | +1 mult por cada 6 | Rara |

**Temporales:** si resultan rotas se quitan. Referencia: Pares da +2 por dado par (~+6 por mano); +5 por un número da ~+4 de media pero con más varianza.

### Por ritmo de tiradas

| Código | Moneda | Efecto | Rareza |
|---|---|---|---|
| C36 | Primera tirada | +1 mult si anotás en la primera tirada de la mano | Rara |
| C37 | Tiradas sin usar | +5 puntos por cada tirada que no usaste | Común |
| C38 | Última tirada | +20 puntos si anotás gastando la última tirada | Común |

Son condicionales: **no crecen** durante la partida.

### Por posición o estado

| Código | Moneda | Efecto | Rareza |
|---|---|---|---|
| C39 | Segunda mano | +1 mult en la segunda mano del encuentro | Común |
| C40 | Termo | +0,5 mult por cada nivel de sticker en el termo (suma de todos los niveles) | Rara |
| C41 | Colección | +1 mult por cada moneda equipada | Rara |
| C42 | Interés | +1 punto por cada 5 de saldo (saldo negativo cuenta 0) | Común |

### Infraestructura

| Código | Moneda | Efecto | Rareza |
|---|---|---|---|
| C43 | Bolsillo | Capacidad de pasivas +2 (ocupa una; neto +1) | Rara |
| C44 | Bolsillo chico | Capacidad de un uso +1 (ocupa una ranura de pasivas) | Rara |
| C45 | Descuento | Precios de tienda −20 % | Rara |

Sin moneda de reventa (descartada).

### Gemas

| Código | Moneda | Efecto | Rareza |
|---|---|---|---|
| C46 | Gema templada | La **primera** rotura de cada gema se ignora | Rara |
| C47 | Joyero | Reparar gemas cuesta la mitad | Común |

**C46 — vender y recomprar.** La marca "ya usé mi rotura gratis" se guarda en la **gema del dado**, no en la moneda. Así vender y recomprar la moneda no la renueva; cada gema se salva una sola vez por partida.

### Que crecen durante la partida

Guardan progreso en el `state` de su instancia, que sobrevive entre manos y encuentros y se guarda. Si se vende y se recompra, vuelve a cero.

| Código | Moneda | Efecto | Rareza |
|---|---|---|---|
| C48 | Veterana | +0,5 mult permanente por cada encuentro ganado con ella equipada | Rara |
| C49 | Acumulada | +3 puntos permanentes por cada mano anotada con ella equipada | Común |
| C50 | Racha | +0,5 mult por cada mano seguida con combinación; se pierde toda al anotar "sin combinación" | Rara |
| C51 | Cazajefes | +1 mult permanente por cada jefe vencido con ella equipada | Épica |

## De un uso

| Código | Moneda | Efecto | Rareza |
|---|---|---|---|
| U01 | Impulso 1 y 4 | **Reemplaza** al Impulso 1 y 3 actual. +3 puntos por cada 1 y 4 hasta el fin del encuentro | Común |
| U03 | Impulso 2 y 5 | ídem para 2 y 5 | Común |
| U04 | Impulso 3 y 6 | ídem para 3 y 6 | Común |
| U05 | Doble mult | Duplica el mult de la mano actual | Rara |
| U06 | Renovación gratis | Una renovación de tienda sin costo | Común |
| U07 | Reparar gema | Repara una gema | Común |
| U08 | Relanzo libre | Relanza un dado sin gastar tirada (una vez) | Común |

Contextos de uso: U01 y U03–U05 y U08 solo en `play`; U06 solo en tienda; U07 en tienda o reparación.

**Migración de U01:** el id `boost`, sus textos, el arte, los tests (`coin_tests.gd`, `run_tests.gd`) y el guardado v6 hablan de "1 y 3". Al cambiarlo hay que actualizar todo eso y migrar los guardados que tengan la moneda.

## Descartado

Cambiar la cara de un dado a elección (ya existe con la compra de dados). Moneda de reventa.

## Pendientes de decisión

1. **C18:** ¿"el resto de primeras manos" incluye la segunda mano del mismo primer combate? Se asumió que sí resta (solo una tirada gratis en toda la vida de la moneda).
2. **Rarezas/probabilidades/precios y valores de las crecientes:** todo provisional hasta cerrar D01/D02/D04.
3. **Previsión:** C25, C26 y C28 cambian el agrupamiento; la previsión de puntos debe coincidir con la anotación. Con C26 hay que decidir qué número toma el comodín cuando varias combinaciones son posibles (se asume el que maximiza el puntaje).
4. **Notion:** este documento es local; el PRD de Notion hay que actualizarlo a mano.

Resueltos: U01 se reemplaza por Impulso 1 y 4; el comodín vale el número que imita.

## Actualización: rarezas de la etapa de monedas (5 de noviembre de 2026)

Cambios de rareza aprobados por el autor. Precio y reventa salen de la rareza (Común $4 / $2, Rara $6 / $3). Siguen provisionales hasta el ítem 7.

| Moneda | Código | Antes | Ahora |
|---|---|---|---|
| Puntos de generala | C16 | Rara | Común |
| Dados de metal | C22 | Rara | Común |
| Dados elementales | C23 | Rara | Común |
| Gemas | C24 | Rara | Común |
| Seises | C35 | Rara | Común |
| Renovación gratis | C21 | Común | Rara |
| Tiradas sin usar | C37 | Común | Rara |
| Última tirada | C38 | Común | Rara |
| Segunda mano | C39 | Común | Rara |
| Interés | C42 | Común | Rara |

Las tablas de más arriba conservan la rareza original de cada moneda; esta tabla manda. Plan completo: [fichas MON0–MON9](pasos/README.md) y decisiones D15.

## Actualización: pasivas nuevas de la etapa de monedas (MON3, 5 de noviembre de 2026)

Cinco pasivas Raras ($6 / reventa $3), todas como filas de `scripts/coins.gd`. Mano extra (C52) va aparte, en MON4.

| Código | Moneda | Efecto | Cómo se calcula |
|---|---|---|---|
| C53 | Tirada de reserva | +1 tirada en la primera mano de cada encuentro | `extra_rolls_first`, aplicado en `start_hand()` si es la mano 1 |
| C54 | Cobrador | +$1 al ganar cada encuentro | `encounter_cash`, fila propia `payout.coins` en el cobro, incluida en `payout.total` |
| C55 | Veterano de nivel | +0,25 mult por cada nivel de campaña alcanzado | `scaled_mult` con `level` (nivel 1 = 0,25; nivel 7 = 1,75) |
| C56 | Servida | +2 mult si anotás en la primera tirada de la mano | `cond_mult` con `first_roll`; se acumula con Primera tirada (+3) |
| C57 | Sobrantes | +2 puntos de mano por cada dado fuera de una combinación | `hand_points` por `leftover_dice`, calculado en `Rules.score` |

- **Suspensión (D15, punto 12):** una moneda suspendida por el jefe no da tiradas ni plata. Esto corrige a Tirada permanente (C20), que antes seguía dando la tirada aunque estuviera suspendida. `start_hand()` usa ahora `_active_passives()`.
- **Sobrantes:** cuenta los dados que no están en ningún grupo; el dado abducido no cuenta. Con Escaleras de 4, el quinto dado sí. Sin ningún grupo, los cinco sobran (+10).
- **Cobrador:** se acredita junto con el cobro, solo si el jefe no la suspende, y se muestra en la pantalla del cobro (fila "Cobrador" y total desplazado). Un guardado sin `payout.coins` sigue siendo válido.
- **Tirada de reserva:** la tirada extra también cuenta para Tiradas sin usar (C37).
- **Contexto:** `Game.coin_context()` suma `level` (`level_index + 1`); `Rules.score` lo trae por defecto en 1 y calcula `leftover_dice` antes de las filas de puntos de mano. Previsión y anotación usan el mismo cálculo.
- **Arte:** los cinco ids ya tienen arte en `coins-nuevas-v3.png` (MON1).

Evidencia: `tests/coin_batch2_tests.gd` (catálogo, cada moneda, previsión igual a anotación en primera tirada y relanzada, suspensión por el jefe con Tarjeta roja, validación de guardados y pantalla del cobro con la escena real).

## Actualización: Mano extra (MON4, 5 de noviembre de 2026)

| Código | Moneda | Rareza | Efecto |
|---|---|---|---|
| C52 | Mano extra | Legendaria ($14 / reventa $7) | 3 manos por encuentro en vez de 2 |

- **Un solo lugar:** `Game.hand_limit()` (y su versión estática `Game.hand_limit_of`, que usa el validador de guardados) es 2 más las manos de las monedas que el jefe no suspende. No depende de la fase, así que vale al perder y al validar.
- **Dónde se usa:** derrota (`score_hand`), pasar de mano (`next_hand`), manos sobrantes del cobro (`close_encounter`), la libreta ("Mano N / 3"), el botón de la mano siguiente ("Jugar segunda mano" / "Jugar tercera mano") y el validador.
- **Premio:** cada mano sobrante sigue pagando $2. Ganar en la primera de tres paga $4; en la segunda, $2; en la tercera, $0.
- **Jefes (D15, puntos 10 y 11):** la tercera mano repite la ruleta de la segunda (Relojero); La Sonda y El Chamuyero ya no usan memoria entre manos (D21); el impuesto al kiosco admite hasta $6 en el guardado (antes $4). Si Tarjeta roja expulsa a Mano extra, el encuentro tiene 2 manos.
- **Segunda mano (C39)** sigue pagando solo en la mano 2.
- **Guardado:** la mano 3 solo es válida durante el encuentro si el límite es 3. Una vez cerrado el encuentro (cobro, reparación, tienda) la mano es solo un recuerdo, así que vender la moneda en la tienda no invalida el guardado.

Evidencia: `tests/coin_hands_tests.gd`.

## Actualización: monedas de un uso simples (MON5, 6 de noviembre de 2026)

Siete monedas de un uso que no piden elegir objetivo. El catálogo pasa a 72 monedas (57 pasivas y 15 de un uso). Precios por rareza: Común $2 / $1, Rara $3 / $1, Épica $5 / $2.

| Código | Moneda | Rareza | Se usa en | Efecto |
|---|---|---|---|---|
| U10 | Mult +2 | Rara | mesa | +2 al multiplicador de cada combinación de la mano; se acumula; se suma antes de Doble mult; no toca los sobrantes |
| U11 | Bolsa de puntos | Común | mesa | +20 puntos planos a la mano, en su propia fila, fuera de todo multiplicador; se acumula |
| U13 | Dos tiradas más | Épica | mesa | +2 tiradas en la mano actual (reutiliza `use_extra_roll`) |
| U15 | Plata rápida | Común | mesa | +$5 al instante; no se usa en la tienda |
| U16 | Descuento de visita | Rara | tienda | −50 % en ofertas, renovaciones y paquetes hasta salir de la visita; no aplica a reparaciones |
| U17 | Reparar todas | Épica | reparación | repara gratis todas las carcasas rotas y deja la fase resuelta |
| U18 | Impulso par | Común | mesa | +2 por cada 2, 4 y 6 hasta terminar el encuentro; se acumula con otros impulsos |

- **Estado:** reutiliza `hand_mult_bonus`, `hand_points_bonus` y `visit_discount` del guardado v9 (MON2). Los dos bonos de mano se limpian al anotar y en `start_hand()`; `visit_discount`, en `open_shop()`. U17 no necesita estado nuevo.
- **Puntaje:** `Game.coin_context()` pasa los dos bonos a `Rules.score`, el mismo camino que usa la previsión, así que previsión y anotación coinciden. Mult +2 entra como suma de multiplicador (fuente `consumable:mult_plus2`) antes de la duplicación de Doble mult; Bolsa de puntos es una fila plana (`consumable:points_bag`).
- **Descuento de visita:** `CoinEffects.discounted(precio, pasivas, visita)` multiplica los factores y redondea una sola vez: con Descuento (C45) queda precio × 0,8 × 0,5; un precio de 6 pasa a 2 (con dos redondeos daría 3). No se apila con otra moneda igual en la misma visita.
- **Valor provisional:** Bolsa de puntos (+20) es un valor de prueba, no balance aprobado; el −50 % del Descuento de visita sale de D15 (punto 6).
- **Mensajes:** el de `use_extra_roll` sale del valor ("2 tiradas adicionales…") y el de impulso lista "2, 4 y 6" sin repetir la "y".
- **Pantalla de reparación:** las monedas de reparación usables se ubican en fila (con dos, sin "Usar" para que entren). La ficha de moneda entiende las duraciones nuevas "Inmediata" y "Visita actual a la tienda".
- **Arte:** los siete ids ya tienen arte en `coins-nuevas-v3.png` (MON1).

Evidencia: `tests/coin_simple_tests.gd` (catálogo, cada moneda, acumulación, orden con Doble mult, previsión igual a anotación, limpieza, redondeo único del descuento, reparación sin cobro, guardado y continuación con cada efecto activo, y pantalla de reparación con la escena real).

## Actualización: monedas de un uso complejas (MON6, 6 de noviembre de 2026)

Tres monedas de un uso Raras ($3 / reventa $1) que tocan tiradas, dados y poderes de jefe. El catálogo pasa a 75 monedas (57 pasivas y 18 de un uso).

| Código | Moneda | Se usa en | Efecto |
|---|---|---|---|
| U09 | Relanzo total | mesa | relanza los cinco dados sin gastar tirada; deshace todos los grupos, también los bloqueados; requiere haber tirado |
| U12 | Voltear dado | mesa | un dado suelto ya tirado pasa a la cara física opuesta (`faces.size() − 1 − face_index`) |
| U14 | Escudo de jefe | mesa | apaga el poder del jefe durante la mano actual; solo contra un jefe, Dios incluido; una vez por partida |

- **Relanzo total (D15, punto 7):** `roll()` se partió en validación más `_throw(rolled_ids, kept_ids, modo)`, que comparten el relanzo pagado, el libre y el total. El total cuenta como tirada hecha (deja de ser "servida"), no gasta presupuesto, usa el azar principal, registra el mismo evento de relanzo (animación, efectos de material y elemento) y desgasta Moneda gastada 1 por dado. Queda afuera el dado que el jefe fija: abducido o cargado (`Game.fixed_die()`). El dado asustado se relanza y vuelve al vaso como en cualquier tirada.
- **Voltear dado (D15, punto 8):** `use_consumable(índice, dado)` acepta un objetivo. Sin dado o con uno inválido (en un grupo, sin tirar, fijado por el jefe) devuelve `false` y no consume la moneda, así que se puede cancelar. En pantalla: tocar la moneda activa el modo de elegir, tocarla otra vez lo cancela y la moneda se gasta al tocar el dado. El modo vive solo en `main.gd` (`flip_slot`), nunca en la partida ni en el guardado.
- **Escudo de jefe (D15, puntos 3 y 4):** `Game.boss_power_on()` (hay jefe y el escudo no está activo) es la única forma de preguntar si el poder está en juego: la usan `boss_context()`, el termo robado, los dados marcados y sus bloqueos, los efectos de dado tras tirar, la carga del anillo, el impuesto al kiosco, las marcas de la pantalla y el límite de manos. Se apaga solo al anotar, después de cobrar el impuesto; la memoria del jefe (Chamuyero, Computadora) se registra igual. El termo vuelve durante la mano protegida y Tarjeta roja deja de expulsar a su moneda esa mano.
- **Guardado:** `boss_shield_active` ya existía (v9). El validador lo acepta solo en la fase de mesa contra un jefe, y con él activo no rechaza categorías prohibidas ni recalcula el límite de manos con el poder encendido.
- **Una vez por partida:** la fila lleva `once_per_run`. `Shop.generate` recibe `once_seen`, excluye lo ya visto y devuelve la lista actualizada; `Game` la guarda en `once_coins_seen` recién cuando aplica la generación (apertura, generación inicial o renovación). Cuenta al generarse la oferta, aunque no se compre ni se vea. El paquete de monedas (MON7) usará la misma lista.
- **Límite conocido:** un guardado v9 anterior a MON6 conserva su tabla de tienda y no ofrece las tres monedas nuevas; las partidas nuevas sí. Hasta el cierre no hay guardados que importen.

Evidencia: `tests/coin_complex_tests.gd` (catálogo; Relanzo total con 0 tiradas, con grupos bloqueados, misma semilla, Moneda gastada, dado cargado, asustado y abducido; Voltear dado con caras cambiadas, previsión, cancelación y dados fijados; Escudo contra cada jefe del catálogo con previsión = anotación y vuelta del poder, efectos del Kioskero, Chamuyero, Cebador, Referí y Dios; unicidad en 80 visitas con renovaciones y tras guardar y continuar; validación de guardados; y la pantalla con la escena real).

## Actualización: paquete de monedas, reglas (MON7, 6 de noviembre de 2026)

El cuarto espacio de la sección de monedas pasa a ser un paquete (D15, puntos 1 y 2). Quedan 3 monedas sueltas y el paquete.

| Paquete | Muestra | Se eligen | Precio | Probabilidad |
|---|---|---|---|---|
| Chico | 2 | 1 | $7 | 65 % |
| Grande | 5 | 2 | $14 | 35 % |

Valores provisionales hasta el ítem 7.

- **Tabla:** `coin_packs` en `Shop.default_tables()`, en el perfil de validación y en guardados anteriores con tabla estándar (la migración `coins_v9` la agrega). Sin esa tabla los cuatro espacios son monedas sueltas, como necesitan los escenarios de prueba con tablas propias. `Shop.COIN_PACK_SIZES` define tamaños y mínimo de pasivas.
- **Generación:** el paquete se sortea después de las sueltas con las mismas etapas (tipo, rareza, moneda). Sin repetidos, sin pasivas propias y sin pasivas iguales a las sueltas de la misma visita; el grande trae siempre al menos 2 pasivas. El contenido queda guardado en la oferta (`effect.items`), así que mirar o cambiar de pestaña no lo cambia. Las monedas de una vez por partida que salgan en un paquete cuentan en `once_coins_seen`.
- **Compra:** `Purchases` entiende `coin_pack`; se puede comprar con el inventario lleno y con deuda (Moneda de oro). El descuento baja el precio y el recibo guarda lo pagado de verdad.
- **Elección:** fase `coin_choice` con `pending_coin_pack` (`offer_id`, `size`, `picks`, `picks_left`, `items`, `received`, `received_instances`, `paid`). Bloquea vender, usar monedas, comprar, renovar y salir. `Game.coin_choice_options()` informa por moneda si entra directo, qué monedas propias se pueden reemplazar y cuáles no. `Game.choose_coin(id, replace_instance_id)` aplica elección y reemplazo juntos.
- **Reemplazo:** `Coins.can_replace(inventario, instance_id, moneda_que_entra)` calcula la capacidad con la moneda que entra. Una pasiva reemplaza a una pasiva y una de un uso a una de un uso. La que sale paga su reventa. La recién recibida del mismo paquete no se puede reemplazar. Bolsillo y Bolsillo chico no salen si quedarían más monedas que ranuras.
- **Sin salida:** con inventario lleno siempre hay una pasiva reemplazable (como mucho 2 monedas de ranura entre 5 o más) y una de un uso siempre puede reemplazar a otra de un uso; el grande trae 2 pasivas. Por si acaso, `_settle_coin_pack()` cierra el paquete si no queda ninguna elección legal.
- **Guardado:** `pending_coin_pack` es no vacío si y solo si la fase es `coin_choice`; el validador revisa forma, elecciones restantes, candidatos y recibo. La fase se agregó a todas las listas de fases (`save_store.gd`, `save_validator.gd`, `save_migrations.gd`, `campaign.gd`, `game.gd`).
- **Pruebas existentes:** los escenarios que asumían cuatro monedas sueltas se ajustaron (conteos, `offers` del paquete) y los recorridos naturales con semilla fija pasaron de la semilla 3 a la 9 porque el paquete consume azar de la tienda y cambia los dados siguientes.

Evidencia: `tests/coin_pack_tests.gd` (tabla, 60 semillas de generación, sin tabla, mismo contenido por semilla, compra con descuento / deuda / inventario lleno, bloqueos, elección chica y grande, reemplazo, recién recibida, Bolsillos, 6 inventarios extremos × 30 semillas sin quedar trabado, guardar y continuar en cada momento).

## Actualización: paquete de monedas, interfaz (MON8, 6 de noviembre de 2026)

- **Carta cerrada:** en la tienda el cuarto espacio de monedas muestra el frasco cerrado (`pack_small` / `pack_large` del arte de MON1) con aro dorado, el precio y "Elegí 1 entre 2" o "Elegí 2 entre 5". No muestra el contenido; la ficha emergente dice que se puede comprar con el inventario lleno.
- **Panel:** `scripts/coin_pack_panel.gd` (estilo del panel de stickers). Muestra 2 o 5 cartas con icono, nombre, código, rareza, tipo, efecto completo y un estado ("Entra directo", "Reemplazá una de las tuyas", "Sin lugar posible", "ELEGIDA"), más cuántas elecciones faltan y el saldo. Las cinco cartas son de 208 px (las dos del paquete chico, de 232 px) y los textos largos se parten en líneas.
- **Reemplazo:** si la moneda no entra, se pasa a una lista de las monedas propias del mismo tipo con su reventa. Las que no se pueden sacar (ranura que dejaría monedas de más, o la recién recibida del mismo paquete) van apagadas con el motivo. "Volver" regresa a las cartas. El reemplazo en curso (`coin_pack_replacing` en `main.gd`) es solo de pantalla y no se guarda.
- **Cerrar y reabrir:** reutiliza `pack_panel_open`; con el panel cerrado aparece "Elegir moneda pendiente".
- **Movimiento:** el panel no tiene animaciones, así que "Reducir movimiento" y la velocidad elegida no lo afectan.
- **Capturas:** `tests/coin_pack_review.gd` (con GPU, sin `--headless`) deja en `test-results/` el paquete chico y el grande en la tienda, ambos paneles, inventario lleno, moneda de ranura bloqueada, panel cerrado y reabierto, tras la primera elección y textos largos. Pruebas de pantalla con la escena real en `tests/coin_pack_tests.gd` (`run_ui`).

## Segunda tanda: 29 medallas y 10 monedas de un uso (30 de noviembre de 2026)

Tema 1 de [Pendientes para terminar](https://app.notion.com/p/428c28142b558021b898c49350114a05). Plan y diseño en Notion: [1. Más medallas](https://app.notion.com/p/428c28142b5580cb9e6fdca1a2816800). Bocetos para aprobar: https://claude.ai/artifact/XSJjsaUnGFbBwsGDEifQ26. Todo entra en la tienda desde el inicio; el desbloqueo de legendarias e icónicas se define en el tema 4. Valores provisionales hasta el balance (tema 6).

| Código | Id | Nombre | Rareza | Efecto |
|---|---|---|---|---|
| C59 | `fire_brazier` | Brasero | Común | +1 mult por cada dado de fuego en la combinación |
| C60 | `water_sudestada` | Sudestada | Rara | el agua suma su +5 con cualquier número |
| C61 | `earth_terruno` | Terruño | Común | la tierra gana 3 por dado conservado (en vez de 2) |
| C62 | `wind_pampero` | Pampero | Rara | el viento conserva lo acumulado entre manos del encuentro |
| C63 | `electric_storm` | Tormenta | Épica | cada dado eléctrico suma +1 mult por cada otro eléctrico de la combinación |
| C64 | `iron_forge` | Herrería | Común | +4 puntos por dado de hierro (sobrantes incluidos) |
| C65 | `copper_wire` | Alambre de cobre | Rara | +1 mult por dado de cobre en la combinación |
| C66 | `gold_fever` | Fiebre del oro | Rara | +$1 por dado de oro al ganar el encuentro |
| C67 | `wood_quebracho` | Quebracho | Épica | la madera conserva lo que recuerda entre manos del encuentro |
| C68 | `aces` | Ases | Común | +1 mult por cada 1 en la combinación |
| C69 | `lucky_number` | Número de la suerte | Rara | número del 1 al 6 por encuentro; +1,5 mult por dado con ese número en la combinación |
| C70 | `long_brew` | Cebada larga | Común | +4 puntos por nivel del sticker de la categoría anotada |
| C71 | `yerba` | Yerba | Épica | cada 3 manos de una categoría, su sticker sube un nivel |
| C72 | `fans` | Hinchada | Común | +1 mult contra un jefe |
| C73 | `counterpower` | Contrapoder | Épica | en la mano 1 de cada encuentro con jefe, su poder queda apagado |
| C74 | `on_credit` | Fiado | Rara | +2 mult; cada mano anotada cobra $2 (sin dejar saldo negativo) |
| C75 | `all_or_nothing` | Todo o nada | Épica | escalera, full, póker o generala ×2; cualquier otra categoría ×0,5 |
| C76 | `napa` | Ñapa | Legendaria | medallas y monedas sueltas a mitad de precio |
| C77 | `eternal_brewer` | Cebador eterno | Legendaria | los stickers cuentan el doble de niveles |
| C78 | `full_moon` | Luna llena | Legendaria | cada 6 suma +6 puntos y +1 mult en la combinación |
| C79 | `the_house` | La casa | Legendaria | la mano ×1,5 |
| C80 | `orbit` | Órbita | Legendaria | +0,5 mult por categoría distinta anotada en la partida |
| C81 | `instant` | Instante | Legendaria | las tiradas sin usar pasan a la mano siguiente del encuentro |
| C82 | `all_seeing_eye` | Ojo que todo lo ve | Legendaria | ningún jefe prohíbe la generala; la generala ×2 de mult |
| C83 | `icon_debut` | Obelisco (antes Estreno) | Icónica | el mult de la combinación al cuadrado (desde el 01/12; antes +4 mult la primera vez de cada categoría) |
| C84 | `icon_elements` | Asado (antes Doble elemento) | Icónica | el efecto de cada elemento cuenta tres veces (desde el 01/12; antes dos) |
| C85 | `icon_materials` | Copa del mundo (antes Doble material) | Icónica | el efecto de cada material cuenta tres veces (desde el 01/12; antes dos) |
| C86 | `icon_electrician` | Tango (antes Electricista) | Icónica | +1 mult y +0,5× mult por cada gema, material y elemento de los dados de la combinación (desde el 01/12) |
| C87 | `icon_mixed` | Mate (antes Mezcla) | Icónica | +1× mult por elemento y por material distintos en la combinación (desde el 01/12; antes +1 mult) |
| U19 | `downpour` | Chaparrón | Común | en la mano, el agua suma con cualquier número |
| U20 | `clod` | Terrón | Común | en la mano, la tierra gana el doble por relanzamiento |
| U21 | `file_up` | Lima | Común | un dado suelto sube 1 (si tiene esa cara) |
| U22 | `tip` | Propina | Común | +$1 por medalla equipada |
| U23 | `infusion` | Infusión | Rara | un dado sin elemento gana uno al azar, para siempre |
| U24 | `lent_sticker` | Sticker prestado | Rara | en la mano, el sticker de la categoría cuenta un nivel más (o nivel 1) |
| U25 | `wild_once` | Comodín de un uso | Rara | en la mano, el 1 funciona como comodín |
| U26 | `double_or_nothing` | Doble o nada | Rara | en la mano: full, póker o generala ×2; si no, ×0,5 |
| U27 | `set_six` | Al seis | Épica | un dado suelto pasa a 6 (si tiene esa cara) |
| U28 | `second_chance` | Segunda oportunidad | Épica | +1 mano en el encuentro; una vez por partida |

Decisiones al implementar:
- **Icónicas:** rareza nueva `iconic` ($18 / reventa $9, peso 1 en la tienda). Como mucho una equipada (`Coins.can_store`, `can_replace` y el validador). Nombres provisionales hasta que el autor traiga las referencias argentinas.
- **Suspensión de jefe:** las medallas de elemento o material puntual no aportan si el jefe apaga ese elemento o material (`Rules.live_die` marca `off_element` / `off_material`). El viento ahora también respeta la suspensión de elementos.
- **Factores de mano entera** (La casa, Todo o nada, Doble o nada) multiplican cada fila de dados (combinación y sobrantes), como la Ruleta del Relojero; las filas planas de medallas no se multiplican.
- **Número de la suerte:** generador aparte con `semilla:nivel:rival:suerte`; no toca el azar principal. Se ve en la ficha de la medalla.
- **Contrapoder:** `Game.counterpower_of` apaga `boss_power_on()` en la mano 1; si el jefe expulsa la medalla (Tarjeta roja), no actúa. El validador lo tiene en cuenta.
- **Monedas de la mano** (`Game.hand_flags`, `Coins.HAND_FLAGS`): valen como regla hasta anotar y se limpian ahí. **Segunda oportunidad** suma a `Game.bonus_hands`, que se limpia al empezar el encuentro.
- **Yerba** no avanza con el termo cambiado por Don Cebador ni con categorías sin sticker (doble par). **Instante** guarda las tiradas en su estado y las borra al empezar el encuentro.
- **Guardado v15:** `hand_flags` y `bonus_hands`; la migración rehace la tabla estándar de monedas de la tienda para que entren las nuevas.
- **Arte:** medallas en `medallas-v1.png` (87 celdas) con cuatro grupos nuevos (elementos: orbe; jefes: chapa octogonal; riesgo: rombo; icónicas: Sol de Mayo con borde celeste). Las de un uso en `coins-v4.png` (8 filas). Desde C58 las pasivas no tienen ficha (`CoinArt.on_chip_sheet`). Las celdas anteriores no cambian.
- **Pruebas:** `tests/coin_batch3_tests.gd`. La matriz de `level_validation_tests.gd` deja pasar un cuadro entre casos: con 115 monedas, la interfaz acumulada sin liberar hacía caer a Godot.

## Desbloqueo (tema 4, 30/11/2026)

Las 7 legendarias por nivel, las 5 icónicas, Tirada permanente (C20) y Mano extra (C52) quedan bloqueadas hasta conseguir su logro: ver [LOGROS-Y-DESBLOQUEOS](LOGROS-Y-DESBLOQUEOS.md). Las icónicas pasan a llamarse Obelisco, Asado, Copa del mundo, Tango y Mate (vasos actual, de elementos, de materiales, electricista y mezclado), con dibujo nuevo; los efectos no cambian.

## Maestría y Calavera (tema 8, 2 de diciembre de 2026)

Plan y decisiones en la subpágina de Notion «8. estadísticas por grupo y medallas de maestría»; bocetos aprobados en https://claude.ai/artifact/1v1bKjeRCG2A8zGD7vbMnm. Ocho medallas bloqueadas (`Coins.LOCKED`), con arte nuevo en `medallas-v1.png` (las celdas anteriores no cambian). Montos provisionales (tema 6).

| Código | Medalla | Rareza | Se desbloquea | Efecto | Tipo de efecto |
| --- | --- | --- | --- | --- | --- |
| C100 | Yunta | Épica | 50 pares | La recompensa de cada rival ofrece 3 opciones (una mejora de número más, distinta) | `reward_options` |
| C101 | Espejo | Épica | 50 dobles pares | Las mejoras de número de los dados de la combinación cuentan el doble (no en sobrantes) | `number_factor` |
| C102 | Tercero en discordia | Épica | 50 tríos | Al saltear, la ventaja se cobra dos veces; la segunda vuelta usa sorteos propios | `skip_rounds` |
| C103 | Escalafón | Épica | 50 escaleras | El cobro por exceso de puntos vale el doble y no tiene tope | `excess_factor` |
| C104 | Casa llena | Épica | 50 full | Cada mano sin usar paga $5 en vez de $2 | `unused_hand_cash` |
| C105 | Mazo marcado | Épica | 50 póker | Cada paquete de stickers a elegir (tienda y saltear) trae un sticker más, distinto | `pack_options` |
| C106 | Medalla en blanco | Épica | 50 generalas | Se toca en la mesa y copia al azar una de las otras medallas equipadas (no icónicas, no otra en blanco); queda convertida en ella para el resto de la jugada. Es la única forma de tener dos iguales | `blank_copy` |
| C107 | Calavera | Rara | 10 partidas perdidas | Si un encuentro se termina sin llegar al objetivo, se rompe y da una mano más (contra rivales, jefes y La Semilla). Con dos (una copiada), se gasta una por vez | `survive` |

- La copia de la Medalla en blanco se guarda con `copy: true` en la instancia; el validador acepta una medalla repetida solo si una de las dos es copia. El sorteo usa un generador propio (semilla de la jugada e instancia).
- Los sorteos nuevos (tercera opción de Yunta, stickers de más, segunda vuelta de la ventaja) nunca tocan el azar principal: sin la medalla, todo sale igual que antes.
- Código: `game.gd` (`_draw_number_choices`, `perk_rounds`, `_with_pack_extras`, `blank_choices`, `copy_blank`, `_survive`), `rules.gd` (`reward`, mejoras de número), `save_validator.gd` (`pack_items`, copias). Pruebas: `tests/mastery_tests.gd`; capturas con `tests/mastery_review.gd`.
