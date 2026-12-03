# Tienda por secciones — contrato del paso 11

> **Actualización del 04/12/2026:** la renovación tiene un precio único para toda la tienda ($2 que se duplica con cada renovación paga, tope $256; se reinicia en cada visita; las gratis no lo suben). Componentes $5 y cambios de cara $4 en la misma sección (20 % de las ofertas); stickers $4 y paquete $6. Esto reemplaza lo de abajo sobre contadores por sección.

Modelo y generador implementados y probados el 26 de octubre de 2026. D01/D02/D04 siguen pendientes para precios, probabilidades y contenido comercial final. Las tablas completas de demostración son exclusivas de tests/shop_tests.gd. La partida normal genera monedas con economía provisional heredada y muestra las demás secciones sin ofertas hasta configurarlas.

> **Actualización del 25/11/2026 (D20, opción B del boceto `tools/art/bocetos-tienda/`):** el maletín tiene cinco secciones. Arriba: componentes (2), números (2) y stickers (2). Abajo: monedas (4: tres pasivas sueltas y el paquete de monedas en el cuarto lugar) y **single_use** (1 moneda de un uso). Las sueltas de `coins` ya no traen monedas de un uso; esas salen solo en `single_use` (de la misma tabla de monedas, con las mismas reglas de bloqueadas, una vez por partida y pasivas propias). El paquete sigue sorteando entre las dos clases. Orden del sorteo (fija el azar): `Shop.SECTIONS` = coins, single_use, components, numbers, stickers. Cada sección tiene su renovación y su contador. Arte: `tienda-secciones-v4.png` (`tools/art/make_tienda_secciones.gd`). Guardado v11: las partidas de antes reciben la sección vacía sin re-sortear. La tabla de abajo es la histórica.

> **Última actualización del 25/11/2026:** las mejoras de número y los cambios de cara **ya no se venden**: son solo la recompensa de los rivales. El maletín tiene arriba componentes (elementos y materiales) y stickers, y abajo tres monedas pasivas y la de un uso. El contador de monedas equipadas está en la bandeja de abajo (sin cartel de capacidad).

> **Actualización posterior del 25/11/2026 (a prueba):** `coins` trae **tres monedas pasivas sueltas y no hay paquete de monedas** (`coin_packs` vacío; la lógica del paquete queda para partidas viejas y sus pruebas). `components` vende solo **elementos y cambios de material**: las gemas salen de la tienda y pasan a ser la **recompensa de cada jefe** (tabla `gems`). Las mejoras de número y los cambios de cara siguen en la tienda y además son la **recompensa de cada rival**. Ver «Recompensas» en `REGLAS-VIGENTES.md`.

## Stock identificado y distribución

| Sección | Espacios | Contenido permitido |
|---|---|---|
| coins | 4 | Monedas pasivas o de un uso, mezcladas sin cupo por tipo |
| components | 2 | Material, carcasa o elemento en cualquiera de los dos |
| numbers | 2 | Mejora global, local o cambio de cara, sin cupos por subtipo |
| stickers | 2 | Un individual y un paquete |
| cup | 0 | Lugar reservado, sin oferta ni renovación |

Game.shop_state es el stock autoritativo. Cada sección guarda slots y configured; una oferta tiene offer_id único por partida, kind, price y effect con datos concretos. Las ofertas numéricas incluyen rarity. El vacío es un diccionario vacío. shop_offer_sequence conserva IDs entre visitas y se reinicia al comenzar partida nueva. offers queda como vista de IDs de monedas para compatibilidad con fixtures; no representa un segundo stock.

Los paquetes resuelven una vez su tipo e items distintos al generar la oferta, mediante selección sin reemplazo dentro de su pool explícito. Los tipos poseídos siguen siendo elegibles. Renderizar, inspeccionar o cambiar de pestaña no cambia contenidos ni consume azar.

## Tablas y generación

Shop.default_tables contiene las ocho monedas actuales con pesos unitarios y precios provisionales; no fuerza una pasiva y un consumible. Las pasivas ya equipadas se excluyen y cada pasiva aparece como máximo una vez entre las ofertas. Los consumibles sí pueden repetirse. Si se agotan las pasivas elegibles y no hay consumibles en la tabla, los espacios restantes quedan vacíos. Esta política aplica la decisión del usuario del 30/10/2026.

Las otras secciones empiezan con tablas vacías, sin inventar precios ni pesos. Una tabla vacía deja slots vacíos y configured=false; renovar una sección así no cobra. Las tablas explícitas usan candidatos con kind, price, weight y effect. Se validan precios enteros no negativos, pesos positivos finitos y datos de cada familia. Carcasas requieren intact=true; números y magnitudes respetan sus contratos; stickers individuales respetan el precio configurado por tipo; packs necesitan suficientes tipos distintos definidos.

numeric_rarity_weights separa los pesos base de rareza del peso de cada candidato dentro de esa rareza. El generador no recibe nivel/rival: esas probabilidades no cambian automáticamente entre encuentros. Esta restricción no se extiende a componentes u otras familias. Los rangos locales, precios y pesos de las pruebas no son balance aprobado.

Shop.generate usa un generador temporal a partir de rng_state y devuelve sección, estado aleatorio y secuencia nuevos. Una configuración inválida no modifica el juego. La generación inicial prepara todas las secciones antes de confirmar estado, fase o RNG; incluso un error en una sección posterior conserva los sorteos anteriores sin aplicarlos.

## Visitas, renovación y compras

open_shop solo funciona desde reward y guarda las ofertas generadas. La generación inicial no puede usarse de nuevo para renovar gratis. refresh_shop(section) valida fase, sección, saldo y tabla antes de cobrar; cambia todos los slots de esa sección, incluidos vacíos, y conserva las otras secciones y el inventario comprado.

reroll_prices contiene un contador por sección: 1, 2, 3… Renovar aumenta únicamente el contador de esa sección. Cambiar pestaña o comprar no lo incrementa. Abrir una nueva visita reinicia los cuatro a 1. No hay renovación global ni del vaso. Saldo insuficiente o tabla inválida conserva dinero, ofertas, secuencia y RNG.

La compra normal de monedas consume únicamente su slot identificado. El botón conserva expected_offer_id, de modo que una confirmación vieja no compra otra oferta después de renovar. commit_shop_offer(section, id) es la frontera interna de stock para una compra ya validada: solo vacía el slot, sin cobrar ni aplicar efectos por sí misma. Desde el paso 12, las ofertas configuradas de todas las familias usan transacciones y selección de objetivos. Ver [compras y objetivos](COMPRAS-Y-OBJETIVOS.md). Los datos comerciales finales continúan pendientes.

## Interfaz y persistencia

Desde el paso 13, la tienda muestra simultáneamente las cinco zonas acordadas: monedas arriba izquierda, componentes arriba derecha, vaso reservado abajo izquierda, números/caras abajo centro y stickers abajo derecha; el costo propio de cada sección aparece al pasar el mouse sobre su flecha de renovación. Los espacios comprados muestran vendido. Los demás contenidos solo aparecen al cargar tablas explícitas de prueba. El vaso mantiene su reserva sin controles de compra.

snapshot incluye shop_tables, shop_state, shop_offer_sequence, reroll_prices y RNG, con copias profundas. La configuración sobrevive entre visitas; el stock se limpia al comenzar otro rival. La nueva partida vuelve a tablas provisionales iniciales y secuencia cero. El guardado/restauración en disco pertenece al 15.

## Evidencia y límites

Al cierre del paso 11: **848 comprobaciones aprobadas, cero fallos:** 795 anteriores y 53 nuevas. tests/shop_tests.gd verifica distribución, IDs, contenido de packs, cuatro monedas iguales por tipo, rareza numérica independiente de rival, aislamiento entre secciones, stock vacío/refill, compras reales de monedas, costo compartido, visitas, reproducibilidad, tablas inválidas, insuficiencia de saldo y confirmaciones obsoletas. tests/run_tests.gd comprueba pestañas, renovación seleccionada y renderizado sin azar. Informe shop_demo en test-results/tests.json; para repetir: Probar.cmd.

Capturas revisadas: test-results/tienda-monedas-cuatro.png, tienda-componentes.png, tienda-numeros.png y tienda-stickers.png. Implementación: scripts/shop.gd, scripts/game.gd y scripts/main.gd. Fixtures históricos ahora usan una vista de cuatro slots y fuerzan el consumible cuando prueban su ranura; no se conserva el antiguo cupo garantizado de dos ofertas.

No se habilitan compras de dados, vaso ni valores comerciales finales. Siguiente paso: 12, aplicación transaccional y selección de objetivos con ofertas almacenadas; D01/D02/D04 permanecen visibles.

## Actualización: monedas con rareza, descuento, crédito y renovación gratis

- La sección de monedas sortea por etapas: tipo (pasiva 75 / un uso 25) → rareza (pasivas 60/28/9/3, un uso 70/25/5) → moneda uniforme. Los pesos viven en `shop_tables.coin_type_weights` y `coin_rarity_weights`. Una etapa con una sola opción no consume azar y las etapas vacías se renormalizan. Con tablas sin esos pesos (fixtures) rige el sorteo uniforme de antes.
- C45: `Game.offer_price` aplica −20 % (redondeo al más cercano, 0,5 hacia arriba) a ofertas y renovaciones. El contador de renovación sube sobre el precio base.
- C19: `Game.can_afford` permite llegar a −$10; las reparaciones ya admitían deuda.
- C21 / U06: `Game.free_renewals` cuenta las renovaciones gratis de la visita; una renovación gratis no sube el contador de su sección.
- Paquete de monedas (MON7–MON8): con `shop_tables.coin_packs` el cuarto espacio de monedas es un paquete (chico $7 / grande $14, 65 / 35 %) y los otros tres son monedas sueltas; sin esa tabla son cuatro sueltas. El paquete se compra aun con el inventario lleno, abre la fase `coin_choice` y bloquea vender, usar, comprar, renovar y salir hasta terminar. Ver [MONEDAS-NUEVAS.md](MONEDAS-NUEVAS.md).
- U16 Descuento de visita: `Game.visit_discount` (−50 %) se multiplica con C45 y se redondea una sola vez; aplica a ofertas, renovaciones y paquetes, no a reparaciones, y termina al abrir la próxima tienda.
