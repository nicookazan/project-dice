# Simulación de balance — conclusiones y cómo repetirla

Fecha: 2 y 3 de diciembre de 2026. Godot 4.7.1. Plan en Notion: «6. Simulación». Alcance: ficha 20 (balance) y decisión D11. **Los datos de campaña siguen provisionales.** El 03/12 se aplicó la curva de objetivos de abajo; nada de esto reemplaza una sesión humana.

## Qué se hizo

Un jugador automático (`tools/sim/bot.gd`) juega campañas completas, de la tienda al jefe final, sin interfaz y sin tocar las partidas guardadas. Usa los mismos caminos que la mesa (`Game`: tirar, mover, agrupar, anotar, cobrar, recompensa, tienda) y las mismas tablas de la campaña jugable (`Campaign.prototype()` + `ValidationProfile`), con vaso de cuero, sin monedas desbloqueadas y sin jefes en desarrollo. Es reproducible: misma semilla y mismo perfil dan exactamente la misma campaña.

| Perfil | Cómo juega |
|---|---|
| azar | Decisiones válidas al azar. Es el piso. |
| novato | Conserva el número más repetido, anota por tabla de bases y compra lo más barato. |
| competente | Prueba qué dados conservar con tiradas simuladas y compra según cuánto sube el puntaje medio de manos típicas. Se equivoca un poco a propósito. |
| especialista | Como el competente, pero apuesta a la categoría de su sticker más alto. |
| optimizador | Más simulaciones, más manos típicas, sin errores y renueva la tienda cuando le sobra plata. |

Corridas: **1740 campañas con los datos actuales** (azar 240, novato 480, competente 480, especialista 300, optimizador 240) más 1008 con objetivos escalados (t1, t2 y t3).

## Cómo repetirla

```powershell
py -3.13 tools/sim/lanzar.py --version base --plan competente=480,optimizador=240,novato=480 --workers 11
py -3.13 tools/sim/analizar.py --version base
py -3.13 tools/sim/detalle.py base
```

`--targets=m1,...,m7` multiplica los objetivos de cada nivel (rivales y jefes; La Semilla sigue al jefe final) y `--reward=x` la recompensa base, sin tocar los datos del juego. Los resultados quedan en `test-results/sim/<versión>/` (fuera de Git). El lanzador usa todos los núcleos menos uno: las 1740 campañas con los datos actuales tardaron unos 63 minutos en 12 núcleos.

## Resultado con los datos originales (antes del cambio)

| Perfil | Gana 21 | Gana 22 (con La Semilla) |
|---|---:|---:|
| azar | 0,4% | 0,4% |
| novato | 0,8% | 0,4% |
| competente | 50,8% | 49,0% |
| especialista | 49,0% | 47,0% |
| optimizador | 57,9% | 57,5% |

Franjas de margen (puntos del encuentro ÷ objetivo), competente: paliza 0,8% · derrota ajustada 2,9% · victoria ajustada 19% · cómoda 28% · aplastante 30% · rota (más de 5×) 20%. Solo la mitad de los encuentros cae en el centro buscado.

Margen mediano por nivel del competente: 1,2 → 1,6 → 2,3 → 2,8 → 3,3 → 3,2 → 2,8. Puntos por mano mediana: 44 → 149 → 356 → 604 → 991 → 1405 → 1801. Los objetivos solo se multiplican por unas 7 entre el nivel 1 y el 7 y el puntaje de una mano por unas 40.

## Conclusiones

1. **La curva de dificultad está invertida.** Con los datos originales, el 36% de las campañas del competente muere en el nivel 1 (27% contra el jefe) y de ahí en adelante pierde menos de 5% por nivel. A partir del nivel 3 gana casi siempre en una sola mano (1,03 manos usadas por encuentro). El juego es difícil al empezar y casi no ofrece resistencia después.
2. **La build lo decide casi todo.** Novato y azar casi nunca ganan; el competente gana la mitad. La brecha viene de las compras y no de cómo tira los dados. Entre competente y optimizador casi no hay diferencia (50% contra 58%): el bot no mide bien el techo de habilidad en la mano, y lo que más pesa es qué ofertas salen y si se compra bien.
3. **El poder crece mucho más rápido que los objetivos.** Es la causa de (1). Y es esperable en un juego donde se multiplica: no se arregla recortando poder (los rotos son parte de la gracia), se arregla con objetivos que sigan mejor al jugador medio.
4. **Los rotos aparecen solos, y bastante.** El 5% de campañas con mejor mano pasa de 24.000 puntos (mediana 32.000; máximo visto 165.000). Nada se trabó ni desbordó: 0 campañas colgadas en las más de 4000 corridas. Se asocian a rubí y diamante, cobre, electricidad y los stickers altos, y sobre todo al **Termo** (+0,5 mult por nivel de sticker) y al **Comodín**: con ellos los puntos por mano en los niveles 6–7 son 2,6 y 2,1 veces mayores (sin ellos la mediana es 1490). Zafiro, Par, Todo o nada y Escalera con puntos rinden menos que la media (0,76 a 0,83).
5. **La Semilla es el encuentro más duro** (77–87% de victoria del competente con los objetivos escalados), seguida del jefe de cada nivel.
6. **El primer jefe pesa demasiado para quien recién empieza.** El novato pierde cerca de 70% contra el jefe del nivel 1; el competente, cerca de 30%. El salto 70 → 125 entre el último rival y el jefe del nivel 1 es el mayor del juego (×1,8).

## Curva aplicada (03/12/2026)

Multiplicadores de objetivo respecto de los datos originales: `0,7 · 1,2 · 2,1 · 2,5 · 3,1 · 3,7 · 3,0` (afinados en cuatro pruebas, t1 a t4, y redondeados a 5 en los datos).

| Nivel | Rival 1 | Rival 2 | Jefes (A / B / C) | Antes (rivales / jefes) |
|---|---:|---:|---|---|
| 1 | 30 | 50 | 90 / 90 / 80 | 40 / 70 / 115–130 |
| 2 | 85 | 130 | 190 / 210 / 200 | 70 / 110 / 160–175 |
| 3 | 230 | 335 | 485 / 530 / 460 | 110 / 160 / 220–255 |
| 4 | 400 | 575 | 760 / 880 / 840 | 160 / 230 / 305–350 |
| 5 | 715 | 990 | 1160 / 1295 / 1430 | 230 / 320 / 375–460 |
| 6 | 1185 | 1630 | 2110 / 2555 / 2665 | 320 / 440 / 570–720 |
| 7 | 1320 | 1800 | 2400 / 2550 / 2700 (Dios) | 440 / 600 / 800–900 |
| La Semilla | | | jefe final × 1,5 (3600–4050) | 1200–1350 |

Dónde está: rivales en `scripts/campaign.gd`; jefes en `PIVOT` y en los objetivos fijos de Dios de `scripts/boss_catalog.gd`. La recompensa base ($8 más el ajuste por jefe) no se tocó. El tutorial conserva sus objetivos propios (40, 70 y 125). El modo sin fin hereda el cambio porque sus objetivos salen de los de La Semilla.

### Verificación con los datos reales

Corrida `final` (sin multiplicadores, con los datos ya cambiados): 360 campañas del competente, 120 del optimizador, 120 del especialista y 120 del novato. Cero campañas trabadas.

| Perfil | Antes (gana 22) | Ahora (gana 22) | Ahora (gana 21) |
|---|---:|---:|---:|
| novato | 0,4% | **0%** | 0% |
| competente | 49% | **32%** | 35% |
| especialista | 47% | **31%** | 35% |
| optimizador | 57,5% | **45%** | 48% |

Riesgo de perder en cada nivel para quien llega a él (competente): 11% · 10% · 11% · 15% · 16% · 15% · 26% (el último incluye La Semilla). Antes: 36% en el nivel 1 y menos de 5% del 3 en adelante. Margen mediano por nivel: 1,29 → 1,58 → 1,71 → 1,80 → 1,90 → 1,93 → 2,05 (antes llegaba a 3,3). El 61% de los encuentros cae entre derrota ajustada y victoria cómoda; las victorias aplastantes son 29% y las rotas 8%, que se aceptan. Los rotos no se tocaron: la mejor mano mediana del competente sigue en 3700 puntos y el 90% llega a 17.000.

El nivel 1 sigue siendo el primer escalón (el jefe mata 11% del competente y cerca de 30% del novato) pero ya no el único: el novato muere sobre todo en los niveles 2 y 3.

Pruebas intermedias (competente, gana 22): t1 `1 · 1,1 · 1,5 · 1,9 · 2,2 · 2,1 · 1,9` → 31%, márgenes todavía holgados; t2 `0,9 · 1,1 · 2,2 · 3,2 · 4 · 4,3 · 4,3` → 18%; t3 `0,8 · 1,1 · 1,8 · 2,5 · 3,1 · 3,2 · 3,2` → 33%, con el nivel 2 y el 6 todavía fáciles y el 7 muy duro; t4 `0,7 · 1,3 · 1,8 · 2,5 · 3,1 · 3,7 · 3,0` → 37%, con el nivel 3 fácil.

## Qué no cubre

- **No mide diversión ni comprensión.** Una persona real compra peor que el competente y mejor que el novato: la tasa humana está en el medio, que es una razón más para pedirle datos a quienes ya lo juegan.
- El bot no saltea rivales, usa pocas monedas de un uso y no ve el efecto de elementos que se acumulan entre tiradas al decidir qué relanzar. Tampoco usa el vaso distinto del de cuero ni las monedas desbloqueables (`--cup` y `--unlock` ya existen para probarlo).
- Las diferencias entre perfiles chicas (competente contra optimizador) no se deben leer como que no hay habilidad en el juego.
- Los márgenes se miden en el momento de cerrar: una victoria no puede pasar mucho del objetivo salvo que una sola mano lo haga.
- Estas curvas son sobre el catálogo provisional de jefes (D07). Si cambia, hay que volver a correr.

## Segunda ronda: bot realista (04/12/2026)

Las conclusiones de arriba salieron de un bot que **nunca vendía medallas ni usaba monedas de un uso**, y por eso sobraban $40 al final de las tiendas: era un defecto del bot. Se rehízo (`tools/sim/bot.gd`): vende y cambia medalla por medalla y moneda por moneda cuando no hay lugar, compra y usa monedas de un uso (plata y permanentes apenas puede; potenciadores en la última mano si falta), evalúa pares material + elemento y renueva la tienda. Se agregó `tools/sim/economia.py` y la opción `--bosses=m1..m7` (escala solo los jefes).

Corrida `v2` (datos del 03/12, 2100 campañas, 4,4 horas): novato 0% · competente 51% · especialista 51% · optimizador 57% (gana 22). Sin campañas trabadas.

- **Plata:** sale de cada tienda con mediana $2 (p90 $5), nunca $20 o más. Entra con unos $13 y compra 2,8 veces por visita; cambia una medalla o moneda cada dos visitas y usa 3 monedas de un uso por campaña. En 39% de las visitas queda una oferta que alcanzaba y no compró.
- **Dificultad:** el competente sobrevive 96–98% de cada nivel; el margen mediano sube de 1,28 (nivel 1) a 2,8 (nivel 7); 15% de los encuentros son rotos. El nivel 1 sigue siendo el escalón más duro (el jefe mata ~10%).
- **Prueba v2t1** (todos los objetivos ×1,1 a ×1,5 en niveles 3–7, 300 competentes): baja de 51% a 44%. Subir objetivos de rivales y jefes por igual casi no frena el poder.

Decisión del autor (04/12): como el jugador llega demasiado fuerte a los niveles altos, **los jefes** de los niveles 3 a 7 pesan ×1,2 · 1,5 · 1,9 · 2,3 · 2,5 más (ver `DATOS-DE-PRUEBA-CAMPANA.md`). **Aplicado sin simulación de verificación** (la prueba `v2b1` se cortó); se valida con partidas manuales. Si hace falta ajustar: `PIVOT` y los objetivos fijos de Dios en `scripts/boss_catalog.gd`.

