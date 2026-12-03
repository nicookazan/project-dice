# Campaña técnica hasta Dios — datos provisionales v1

Fijados el 26 de octubre de 2026 para el paso 18. **D07 no queda resuelta para contenido final.** IDs y nombres de jefes son de prueba; se usan exclusivamente las reglas implementadas en 17 y la suspensión D09 elegida por el usuario. No se agregan poderes nuevos ni se adapta dificultad al inventario.

| Nivel | Ambiente provisional | Rival 1 | Rival 2 | Jefes A / B / C |
|---|---|---:|---:|---|
| 1 | Día | 30 | 50 | 90 / 90 / 80 |
| 2 | Tarde | 85 | 130 | 190 / 210 / 200 |
| 3 | Noche | 230 | 335 | 580 / 640 / 550 |
| 4 | Cierre | 400 | 575 | 1140 / 1320 / 1260 |
| 5 | Espacio | 715 | 990 | 2200 / 2460 / 2720 |
| 6 | Agujero negro | 1185 | 1630 | 4845 / 5865 / 6120 |
| 7 | Cielo / Dios | 1320 | 1800 | 6000 / 6375 / 6750 |

**Plata (04/12/2026):** el rival común paga $6 (antes $8); la recompensa de los jefes no cambió.

**Jefes del 04/12/2026:** los de los niveles 3 a 7 pesan ×1,2 · 1,5 · 1,9 · 2,3 · 2,5 más que el 03/12 (los rivales no cambian), porque el bot realista llega con margen de 2,5 a 2,8 a los últimos niveles. Los valores de arriba ya incluyen el cambio; los jefes del 03/12 eran 485–530–460, 760–880–840, 1160–1295–1430, 2110–2555–2665 y 2400–2550–2700. La Semilla sigue al jefe final ×1,5.

**Objetivos del 03/12/2026** (simulación de balance, [BALANCE-SIMULACION.md](BALANCE-SIMULACION.md)). Los de la versión de octubre eran 40/70, 70/110, 110/160, 160/230, 230/320, 320/440, 440/600 y jefes de 110 a 900; con ellos el nivel 1 concentraba las derrotas y del nivel 3 en adelante casi no se perdía.

Cada nivel tiene dos rivales y un jefe: **21 encuentros enfrentados**, no 18 jefes enfrentados. Niveles 1–6 tienen tres candidatos propios (18 alternativos); Dios tiene tres reglas alternativas propias. Al entrar a cada nivel se elige uno uniformemente y se guarda su identidad. Consultar, cargar o renovar no vuelve a sortear. Los jefes futuros se anuncian al entrar al nivel, no antes de jugarlo.

| Nivel | Candidato A | Candidato B | Candidato C |
|---|---|---|---|
| 1 | Generala prohibida | Acero suspendido | Moneda Pares suspendida |
| 2 | Cobre suspendido | Rubí suspendido | Moneda Impares suspendida |
| 3 | Generala prohibida | Zafiro suspendido | Moneda Póker suspendida |
| 4 | Acero suspendido | Esmeralda suspendida | Moneda Full suspendida |
| 5 | Cobre suspendido | Diamante suspendido | Moneda Escalera suspendida |
| 6 | Metales suspendidos | Carcasas suspendidas | Monedas suspendidas |
| Dios | Generala prohibida | Metales suspendidos | Carcasas suspendidas |

Recompensa base de prueba: $8 por encuentro, incluidos todos los candidatos de jefe. Se mantienen $2 por mano no gastada, $1 por cada diez puntos completos de exceso hasta $3 e intereses previos al cobro con deuda sin intereses. La base del jefe procede de su definición; no hay multiplicadores de recompensa adaptados al poder del jugador.

La campaña jugable utiliza las tablas provisionales de [DATOS-DE-PRUEBA-NIVEL.md](DATOS-DE-PRUEBA-NIVEL.md) para que todas las familias estén disponibles. Nueva partida comienza con cuero, cinco dados base, cero monedas y $0. Los escenarios de laboratorio con financiación/mejoras inyectadas se registran aparte; no se activan al jugar.

`Jugar.cmd` / F5 inicia nuevas campañas con aviso visible de contenido provisional. `Nivel-corto.cmd` permite el recorrido histórico; `Validar-nivel.cmd` conserva el perfil corto de validación con su archivo separado. Los guardados históricos continúan como nivel corto, sin extenderlos ni resucitarlos automáticamente. Arte definitivo, narrativa y sonido corresponden a 19: aquí cambia el tinte/identificador de ambiente usando el arte actual.

Las tablas son datos de prueba para completar la implementación y recoger partidas humanas. No demuestran que dificultad, economía o duración estén equilibradas. D01/D02/D04 y el catálogo definitivo D07 siguen pendientes.
