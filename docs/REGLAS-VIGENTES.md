# Reglas vigentes — versión hasta Dios

Fecha: 25 de octubre de 2026. Este documento guía la implementación; no afirma que todos los sistemas estén programados. El estado comprobado está en [DESARROLLO.md](DESARROLLO.md).

**Actualización del 04/12/2026 (tienda y premios, pedido del autor):** materiales y elementos $5; stickers todos $4 y su paquete $6; la sección de componentes también trae **cambios de cara** ($4, una de cada cinco ofertas); el rival común paga **$6** (el jefe, igual). La **renovación** tiene un solo precio para toda la tienda: $2, $4, $8… hasta $256, y vuelve a $2 en cada visita. El **diamante** se rompe el 70 %. Las **gemas** de jefe salen en tandas de las cuatro sin repetir. Con los cinco dados engemados, el jefe deja elegir entre la gema y una **medalla rara** (se puede repetir una propia si solo suma puntos o mult, `Coins.REPEATABLE_REWARD`; sin lugar, reemplaza una y cobra su reventa).

**Actualización del 01/12/2026 (tema 7):** **sinergias** material × elemento ([SINERGIAS.md](SINERGIAS.md)). El **oro** deja de funcionar como el hierro: paga +$3 por cada dado de oro de la combinación de la mano que gana el encuentro. Con los vasos que arrancan con mejoras, la tienda después del jefe vende elementos (solo elementos).

**Actualización del 30/11/2026 (D24):** al anotar una mano que alcanza el objetivo, **el encuentro se termina**: no se juegan las manos que sobran, solo se cobra.

**Actualización del 30/11/2026 (D23):** la tienda se visita **una sola vez** entre dos encuentros: al salir queda cerrada hasta ganar otro rival o jefe (vale también para la mano con el maletín y no la reabre «Continuar partida»). Reemplaza el «se entra y se sale las veces que se quiera» de D20.

**Actualización del 30/11/2026 (tema 1):** 29 medallas nuevas (C59–C87: 17 entre comunes, raras y épicas, 7 legendarias y 5 **icónicas**, rareza nueva con como mucho una equipada) y 10 monedas de un uso (U19–U28). Todas salen en la tienda desde el inicio. Detalle en [monedas nuevas](MONEDAS-NUEVAS.md#segunda-tanda-29-medallas-y-10-monedas-de-un-uso-30-de-noviembre-de-2026).

**Actualización del 30/11/2026 (D22):** los dos rivales de cada nivel se pueden **saltear** a cambio de una ventaja al azar, anunciada antes de decidir ([Saltear](#saltear-rivales-d22-30112026-a-prueba)). Las monedas de un uso pasan a tener **dos ranuras**.

**Actualización del 30/11/2026 (D21):** **un solo grupo por mano** y **ninguna categoría se anota dos veces contra el mismo rival** (rivales, jefes y La Semilla; la cuenta se limpia con el rival siguiente). La Sonda prohíbe el grupo más anotado de la partida y El Vendedor Ambulante (antes El Chamuyero), el segundo. La recompensa de un rival ofrece una mejora de número y un cambio de cara al azar, y se elige una.

**Actualización del 28/11/2026:** las monedas pasivas pasan a llamarse **medallas** (se equipan y quedan); **monedas** son solo las de un uso. Cambia el nombre y el arte, no las reglas ([MONEDAS-E-INVENTARIO](MONEDAS-E-INVENTARIO.md)). Donde este documento diga «moneda pasiva», es una medalla.

**Actualización del 25/11/2026 (D20):** la interfaz dice «partida» (antes «jugada») y el metaprogreso se llama «progreso». Flujo entre encuentros: al ganar se ve solo el total cobrado («+$total») y «Continuar» (la reparación, si hace falta, va antes, como siempre); después viene la **selección de encuentro**: «Jugar contra el siguiente rival» o «Ir a la tienda». A la tienda se entra y se sale las veces que se quiera antes de jugar; el stock, lo vendido, los precios de renovación y los descuentos se conservan entre entradas y se descartan al jugar. La tienda está cerrada antes del primer encuentro de cada nivel, así que **después de vencer al jefe ya no hay tienda**: «Continuar» lleva al nivel siguiente (`Game.SHOP_AFTER_BOSS`, hoy falso, por si se cambia). «Continuar partida» guarda también en la selección de encuentro. Detalle en `docs/pasos/PS-pantallas.md`.

**Actualización del 22/11/2026:** vuelve «Continuar partida», pero acotada: al visitar una tienda se guarda la jugada (`user://saves/ultima-tienda-v1.json`) y el menú ofrece volver a la última tienda; se borra al terminar la jugada o empezar otra, y no guarda tutorial ni debug. Revierte la parte de D18 que decía que las jugadas no se continúan. Los metales son tres: hierro, cobre y oro (se quitaron hierro oxidado y cobre oxidado).

**Actualización del 17/11/2026 (D18):** las jugadas ya no se guardan ni se continúan; lo único que se guarda son tres partidas con estadísticas, logros y monedas desbloqueadas ([PARTIDAS-GUARDADAS](PARTIDAS-GUARDADAS.md)). El tutorial se pregunta solo la primera vez y después se juega desde Opciones ([TUTORIAL](TUTORIAL.md), cambio del 25/11 en D20). Existe una moneda bloqueada, «El regalo del vendedor» (C58), acumulable. Donde este documento hable de guardar o continuar una jugada, manda lo nuevo.

## Fuentes y precedencia

1. Decisiones posteriores de [PRD-PROTOTIPO](https://app.notion.com/p/404c28142b5581679265d602cec7e69b).
2. Reglas heredadas compatibles del [PRD IA](https://app.notion.com/p/3fec28142b55815c9f84c21402b73154).
3. Valores provisionales de la demo, identificados como tales.

Las copias completas consultadas están en [fuentes](fuentes/). Se conservan como referencia histórica, con sus contradicciones. La demo localizada está en C:/Users/Kazan/Desktop/Godot/project-dice. La copia de desarrollo de este chat está en C:/Users/Kazan/Documents/ChatGPT/Dios no juega a los dados.

## Alcance y decisiones que reemplazan versiones anteriores

**Diseño de dados confirmado — 27 de octubre de 2026:** todos los dados deben seguir el [diseño maestro aprobado](DISENO-MAESTRO-DADOS.md): vista casi frontal con parte superior corta visible, silueta redondeada y paleta marfil cálida. Materiales, carcasas, elementos, roturas y representaciones de tienda conservan esa geometría y estilo. Las perspectivas isométricas de ilustraciones anteriores no son referencias vigentes. Imagen aprobada conservada y adjunta en el PRD; aplicación a los sprites pendiente en 19.

| Tema | Regla vigente |
|---|---|
| Motor | Godot; base recuperada en Godot 4.7.1 con GDScript |
| Recorrido objetivo | Hasta Dios, nivel 7: dos rivales y un jefe por nivel, 21 encuentros |
| Recorrido disponible | Campaña técnica provisional de siete niveles/21 encuentros hasta Dios; nivel corto histórico conservado |
| Después de La Semilla | Desde el 01/12/2026 ([MODO-SIN-FIN.md](MODO-SIN-FIN.md)): «Seguir jugando» o «Terminar». Se sigue desde el nivel 8, que recorre la campaña en orden (8 = nivel 1, 14 = nivel 7, 15 = nivel 1), con jefes sin repetir y objetivos que arrancan en el de La Semilla y suben ×1,15 por encuentro (provisional). Se juega hasta perder; solo cuentan los jefes vencidos y tres récords (mejor mano, puntaje total, nivel más lejano) que se ven en «Estadísticas» |
| Dados | Cinco durante toda la partida; sin compra de dados ni ampliación de capacidad |
| Inicio | Caras 1–6, $0, sin monedas ni tienda inicial. Antes de la campaña se elige el vaso (01/12/2026, [VASOS.md](VASOS.md)): el de cuero arranca sin mejoras; Barril, Remendado, Brasas y Bobina arrancan los dados con materiales, una mejora cualquiera, elementos o electricidad con metal, como mucho dos dados con la misma mejora. Cada vaso se desbloquea venciendo a La Semilla con el anterior. Con esos cuatro vasos la tienda no vende componentes y los jefes no dan gema |
| Componentes | Material del cuerpo + material de los puntos (antes carcasa) + elemento pueden coexistir. Negro es el punto base; las gemas cambian los puntos, no recubren el cuerpo |
| Rotura | Se resquebraja la carcasa; el dado permanece y pierde solo el poder de esa carcasa |
| Tienda objetivo | Cuatro secciones con ofertas y un espacio reservado al vaso |
| Sinergias especiales | 20 sinergias material × elemento (01/12/2026, tema 7): 12 de mismo dado y 8 entre dos dados iguales de la combinación. Contrato en [SINERGIAS.md](SINERGIAS.md) |

El nivel 8/CMD, rescates, activas con cooldown, ferromagnetismo, brillo y otras familias del PRD amplio no son requisitos del primer bloque. La venta de dados y el crecimiento del conjunto quedan fuera del alcance de cinco dados fijos. Los bonos por repetir tríos o categorías mayores son antecedentes no alcanzables con cinco dados.

## Mano, grupos y puntuación

- Dos manos base por encuentro, tres tiradas base por mano. Excepción: Mano extra (C52, Legendaria) suma una mano: tres por encuentro (ver [monedas nuevas](MONEDAS-NUEVAS.md)).
- La primera tirada lanza los cinco dados. Los relanzamientos solo afectan a los dados enviados al vaso.
- Selección manual exacta, con **un solo grupo por mano**. Los dados que no entran quedan sueltos.
- **Contra el mismo rival no se anota dos veces la misma categoría**: lo anotado en una mano queda prohibido en las siguientes del encuentro. Los sueltos no son una categoría y se puntúan siempre.
- Enviar un dado al vaso bloquea el grupo ya armado. Retirarlo no lo desbloquea.
- El grupo sin bloquear puede desarmarse; el bloqueado no puede ampliarse ni convertirse.
- Anotar termina la mano y acredita todos los puntos juntos. Los sobrantes forman un único grupo sin combinación.
- Servida requiere anotar después de la primera tirada sin ningún relanzamiento, aunque se haya conservado un grupo.
- Los puntos se acumulan dentro del encuentro. Alcanzado el objetivo, el encuentro termina y se cobra (D24); cada mano sin usar paga $2.
- Sin objetivo al agotar manos, termina la partida.
- La previsión debe coincidir con el cobro; lápiz antes de anotar y tinta azul después.

| Categoría | Selección exacta | Base | Base servida |
|---|---|---:|---:|
| Sin combinación | Todos los sobrantes | 0 | 0 |
| Par | Dos iguales | 5 | 5 |
| Doble par | Cuatro dados: dos pares de números distintos | 15 | 15 provisional, sin bono adicional definido |
| Trío | Tres iguales | 10 | 10 |
| Escalera | 12345, 23456 o 13456 | 20 | 25 |
| Full | Trío y par de números distintos | 30 | 35 |
| Póker | Cuatro iguales | 40 | 45 |
| Generala | Cinco iguales | 50 | 100 |

Doble par 2-2-5-5 = 15 + 14 = 29. Si sobra un 6, la mano da 35. Dos pares separados ya no se pueden armar (D21). Seleccionar los cinco dados de 2-2-5-5-6 no forma una combinación válida.

Los valores numéricos mejorados no cambian la identidad de la cara: un 4 que aporta 19 sigue siendo un 4 para combinaciones y paridad.

Orden para los efectos definidos: calcular puntos propios de cada dado (incluidas mejoras y bonos); aplicar esmeralda; sumar dados y base de categoría; sumar aportes al multiplicador y después aplicar factores como rubí; añadir las copias de diamante; sumar los grupos. Mantener decimales y redondear una sola vez al total de mano, con 0,5 hacia arriba. Después de acreditar, comprobar las roturas.

## Componentes del dado — definidos, pendientes de implementación

**Terminología vigente — 27 de octubre de 2026:** donde el historial dice carcasa/gema, ahora se entiende **material de los puntos**. Se mantienen los poderes, riesgos, reparaciones y coexistencia de familias. La representación cambia a puntos negros base o puntos con material de esmeralda/rubí/zafiro/diamante. Esta familia no modifica visualmente el cuerpo del dado; el daño se señala en los puntos sin quitarlos. [Contrato visual](DISENO-MAESTRO-DADOS.md).

| Componente | Efecto inicial | Duración y alcance |
|---|---|---|
| Hierro (id `steel`; antes «acero») | +3 puntos propios por relanzamiento ajeno en que permanece en mesa | Dura el encuentro; relanzarlo borra su acumulación. Funciona en sobrantes |
| Cobre | +0,5 al multiplicador por relanzamiento propio | Dura el encuentro; solo aplica en combinaciones desde par |
| Fuego | +5 puntos propios con resultado 4, 5 o 6 | Solo en combinación desde par; no se acumula por lanzar |
| Agua | +5 puntos propios con resultado 1, 2 o 3 | Solo en combinación desde par |
| Tierra | +2 puntos por cada otro dado conservado junto a él durante un relanzamiento efectivo | Acumula durante la mano, se borra al relanzarlo; también funciona en sobrantes |
| Viento | +0,5 al multiplicador por relanzamiento propio | Dura la mano; solo en combinación desde par |
| Electricidad | +3 puntos propios por cada otro dado del mismo grupo con igual número | Incluye coincidencias dentro del grupo de sobrantes |

Mover dados sin lanzar no activa ganancias. La primera tirada de cada mano no es un relanzamiento. El oro (D16; el 22/11/2026 se quitaron los oxidados) **funciona por ahora como el hierro**, con el mismo precio y peso, y son provisionales hasta que el autor defina sus mecánicas propias (incluida la del oro). El hierro y el cobre conservan sus acumulaciones entre manos del mismo encuentro; tierra y viento las reinician entre manos. Los elementos son pasivos y permanecen equipados hasta reemplazarlos.

| Carcasa intacta | Poder en su grupo | Riesgo por mano puntuada en grupo | Reparación |
|---|---|---:|---:|
| Esmeralda | ×2 a todos los puntos propios de ese dado, antes de sumarlos | 10% | $2 |
| Rubí | ×1,5 al multiplicador después de las sumas; varios se multiplican | 20% | $3 |
| Zafiro | +2 al multiplicador; varios se suman | 30% | $4 |
| Diamante | Una copia de la puntuación final del grupo por diamante | 50% | $5 |

Dos diamantes convierten un grupo de 100 en 300, sin reactivar efectos. Las gemas no aportan poder ni corren riesgo en sobrantes. La comprobación ocurre una sola vez por dado intacto que haya puntuado en combinación, después de acreditar, desde el primer uso.

Una carcasa rota conserva su identidad y apariencia resquebrajada, caras, mejoras numéricas y los otros componentes. Reparar es opcional al cerrar un encuentro ganado, después de cobrar; se permite quedar en deuda. No hay reparación entre manos ni recargos por deuda. D08 resuelta el 26 de octubre de 2026: el usuario eligió seleccionar carcasas y mostrar costo total; se muestra también el saldo resultante. El mismo paso de reparación opcional precede la victoria final del último jefe.

Comprar un reemplazo descarta el componente anterior de esa familia sin reintegro ni reserva; conserva las otras familias, caras y mejoras.

## Números, caras y stickers — definidos, pendientes de implementación

- Todas las mejoras numéricas de puntos son globales por número para toda la partida. La mecánica local se eliminó el 30/10/2026.
- Se suman y acumulan. Ejemplo: +3 al 4 hace que todos los dados que muestren 4 aporten 7 puntos numéricos.
- Una mejora para un número ausente permanece guardada y se aplica cuando cualquier dado vuelva a mostrarlo.
- Cambiar una cara cambia probabilidades, no duplica mejoras. La oferta fija el número destino; el jugador elige dado y cara de origen.
- Rangos: común +1–3, rara +4–5, épica +6–8, legendaria +9–10.
- Número, magnitud, rareza y precio visibles antes de comprar. Probabilidades base de rareza constantes entre niveles, modificables solo por efectos explícitos.
- Stickers por categoría; par y sin combinación comparten uno. Sin cupo ni nivel máximo. Recomprar aumenta el nivel del mismo sticker al mismo precio base, sujeto a que reaparezca.
- Incrementos de puntos/multiplicador y precios de stickers pendientes. Doble par aún no tiene mejora específica ni bono servido definido.
- Packs: elegir uno entre tres distintos, o recibir dos distintos. Puede salir un sticker ya poseído: aumenta un nivel si se recibe. Los descartados no tienen efecto.

## Monedas y economía disponibles

Seis pasivas: full, escalera, generala y póker añaden +1 al multiplicador de su categoría; pares e impares añaden +2 puntos a cada dado correspondiente, incluidos sobrantes.

Dos monedas de un uso: impulso añade +3 a resultados 1 o 3 durante el encuentro; tirada extra añade una oportunidad a la mano actual. Se consumen antes de anotar, no en tienda para efectos diferidos. Cinco espacios pasivos y dos ranuras de un uso (D22; antes una). El catálogo de la demo no permite duplicados.

Valores iniciales del nivel corto: $8 por victoria; $2 por mano sin usar; $1 cada diez puntos completos de exceso con máximo $3. Intereses sobre saldo previo al cobro: primeros $10 al 20%, siguientes $20 al 10%, resto al 5%; redondeo hacia abajo una vez. Saldo negativo produce cero intereses. Se cobra una sola vez al cerrar.

Desde el paso 11, la tienda disponible genera cuatro ofertas mixtas de monedas con precios provisionales $4/$2, sin garantizar cupos por tipo. Renovar solo la sección elegida cuesta $1, $2, $3… con contador independiente por sección que reinicia en otra visita. Reventa a $2/$1 y pesos iguales entre monedas elegibles son supuestos de la demo. Las demás secciones usan tablas explícitas de prueba hasta definir contenido comercial; no se declara balance definitivo.

## Tienda objetivo — sustituye a la tienda reducida

| Ubicación | Contenido |
|---|---|
| Arriba izquierda | Hasta cuatro monedas aleatorias mezcladas entre normales y de un uso, sin cupos por tipo |
| Arriba derecha | Dos ofertas, cada una sorteada entre material, carcasa o elemento |
| Abajo izquierda | Dibujo del vaso actual; espacio reservado, sin compras por ahora |
| Abajo centro | Dos ofertas de mejora global o cambio de cara, sin cupos por tipo |
| Abajo derecha | Un sticker individual y un paquete |

Renovar actúa solo sobre la sección elegida, repone vacíos y vuelve a sortear ofertas y sus tipos. El costo aumenta solo en la sección renovada y se reinicia en la siguiente visita. Comprar deja el espacio vacío y no aumenta ese costo. Modificaciones se aplican al comprar y elegir su objetivo, sin almacenar piezas.

## Decisiones abiertas que no bloquean el primer bloque

- Objetivos y recompensas de los 21 encuentros, catálogo adicional de monedas y reglas de jefes.
- Precios y probabilidades de las nuevas ofertas, crecimiento de stickers.
- Mejora específica y eventual bono servido de doble par.
- Presentación de niveles, menú y transición a tienda.
- Puntos de guardado, formato versionado y reanudación exacta de estado y azar.
- Sonido, animación y arte final; balance y diversión por validar jugando.

El jefe disponible prohíbe generala; con cinco iguales se puede anotar póker, trío o par y el resto queda suelto. Doble par sigue permitido si la selección cumple su regla.

Etapa de monedas (noviembre de 2026): el cuarto espacio de monedas de la tienda es un paquete de 2 (se elige 1) o de 5 (se eligen 2) y se compra aun con el inventario lleno, reemplazando monedas propias si no hay lugar. U09 Relanzo total, U12 Voltear dado y U14 Escudo de jefe (una vez por partida) están en juego. Detalle y valores provisionales en [monedas nuevas](MONEDAS-NUEVAS.md).

## Recompensas por encuentro (25/11/2026, a prueba)

Después del cobro, cada encuentro ganado (menos el último de la versión) da una recompensa gratis, en una ventana propia (fase `bonus`, entre el cobro y la selección o la tienda del jefe):

- **Rival:** se ofrecen **una mejora de número y un cambio de cara**, los dos al azar (cada uno con los pesos de rareza de su tipo), y **el jugador elige uno** (30/11/2026). El cambio de cara pide elegir dado y cara. Se puede cambiar de idea antes de tomarla.
- **Jefe (también el guardián):** una gema (esmeralda, zafiro, rubí o diamante, al azar), que va al dado que se elija.

Se puede **tomar** o **dejar**. El sorteo usa un azar propio (semilla de la partida, nivel y encuentro): no cambia los dados ni la tienda y es el mismo al recargar. Ni las gemas ni las mejoras de número ni los cambios de cara se venden en la tienda: solo salen como recompensa. No hay recompensas en el tutorial ni en partidas sin tablas de balance. Código: `Game.pending_reward`, `_draw_reward`, `choose_reward`, `take_reward`, `skip_reward`; ventana: `main.gd: render_reward_choice`.

## Saltear rivales (D22, 30/11/2026, a prueba)

En la selección de encuentro, «Saltear» está disponible contra los dos rivales de cada nivel (no contra jefes, La Semilla ni en el tutorial). Debajo se lee el premio, sorteado para ese rival con pesos iguales; es el mismo al recargar y no cambia por lo que se compre.

- **Se pierde:** el cobro, la recompensa del rival y la visita nueva a la tienda. Una visita ganada y todavía sin usar se conserva; sin ella (o si ya saliste de la tienda), queda cerrada hasta ganar un encuentro.
- **Premios:** +$10 · dos paquetes de stickers (se elige 1 de 3 en cada uno) · una medalla al azar (sin lugar, reemplaza a una propia) · 2 monedas de un uso entre 5 · 2 mejoras de dados entre 5 (mejoras de número y cambios de cara, al menos una de cada una).
- Todo se puede dejar. El rival salteado figura como «Salteado» en el recorrido y no hace avanzar las medallas que cuentan encuentros ganados.

Montos y pesos provisionales (`scripts/skip_perks.gd`).
