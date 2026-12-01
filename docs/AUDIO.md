# Audio: sonidos y música (contrato)

29 de noviembre de 2026. Reemplaza el audio provisional del paso 19. Pedido y elección del autor sobre bocetos, en tres vueltas ([página de escucha](https://claude.ai/artifact/NYxLq7bGh6k2diBSXKCAb8)). El autor dio el visto bueno y pidió el merge el 30/11/2026.

## Dos canales

En Opciones quedan **Juego** y **Música**, más «Silenciar todo» y «Probar sonidos» (una tirada entera de cinco dados). Desaparecen «Dados y cuero», «Club», «Ambiente» y «Efectos»; ya no hay zumbidos de club ni de ambiente: ese lugar lo ocupa la música. Valores iniciales: Juego 80 %, Música 40 %.

Un limitador en el bus principal (`AudioEffectHardLimiter`, −0,5 dB) evita que la suma sature con todo al máximo.

## Sonidos («Cuero y hueso»)

| Sonido | Archivos (`assets/audio/sfx/`) | Cuándo |
| --- | --- | --- |
| Mezclar (S1, forrado) | `mezclar_0–2` | Cuadro 0 de la tirada |
| Tirar (T3, arrastre) | `tirar_0–2` | Cuadro 10: el vaso se inclina |
| Tocan la mesa (M1, paño grueso) | `mesa_0–4` | Uno por dado tirado, 3 cuadros antes de quedar quieto |
| Vuelve el vaso | `vaso_0–1` | Cuadro 50 |
| Anotar | `anotar` | Mano anotada |
| Anotar grande | `anotar_grande` | La mano tiene un grupo de **Póker o Generala** (`Presentation.BIG_CATEGORIES`) |
| Se resquebraja | `resquebrajar` | Al anotar, si se rompe una gema (reemplaza al de anotar) |
| Armar grupo / al vaso | `agrupar` | |
| Comprar | `comprar` | |
| Reparar | `reparar` | |
| Nivel nuevo | `nivel` | |
| Habla el vendedor | `vendedor_0–4` | Una sílaba por golpe mientras se escribe el texto |

- Las variantes se alternan en orden; no usan el azar de la partida.
- Los sonidos de la tirada salen de los mismos cuadros que la animación del vaso (`CupThrow.sound_cues`, `main.gd: step_throw`). Si la animación se corta, se descartan los que faltan. Con «Velocidad rápida» se juntan igual que la animación.
- Sin animación (o con «Reducir movimiento») solo suenan los golpes en la mesa, con su separación.
- «Armar grupo» y «Comprar» conservan el golpe contra la mesa de la primera vuelta (sin paño); se le ofreció al autor pasarlos a M1 y quedó sin respuesta.

## Música («Trío de salón»)

Un tango original de 16 compases en la menor. Desde el 01/12/2026 suena el arreglo suave «Trío de salón», elegido por el autor entre tres opciones (reemplaza a «Orquesta del paño», más densa y fuerte): guitarra de nylon, contrabajo pulsado y bandoneón con sordina, con piano o violín que contestan. La melodía suena entera en los compases 1–2, 5–6, 9–10 y 13–14; en los demás solo contesta con sus notas largas. Suena unos 3,5 dB más bajo que el arreglo anterior (`assets/audio/musica/`).

| Tema | Ambiente | Pulso | Qué cambia |
| --- | --- | --- | --- |
| `nivel_1` | Día | 100 | Guitarra, contrabajo y bandoneón; contesta el piano. También suena en el menú y el tutorial |
| `nivel_2` | Tarde | 106 | Síncopa y escobillas; contesta el violín |
| `nivel_3` | Noche | 90 | Milonga lenta, más grave y con eco |
| `nivel_4` | Cierre | 112 | Pulso parejo y melodía cortada |
| `nivel_5` | Espacio | 94 | Arpegios de guitarra, cuerdas largas y mucho aire |
| `nivel_6` | Agujero negro | 104 | Acento 3-3-2, bajo que cae y cinta apenas deformada |
| `nivel_7` | Cielo | 100 | Un tono arriba, cuerdas y campanitas |
| `semilla` | La Semilla | 112 | El tema se corta y tartamudea, bajito; suena desde su encuentro hasta el final (`Presentation.music_for`) |

Al cambiar de tema hay un fundido de 0,7 s y se sigue en el mismo punto del compás. Los jefes comunes no tienen variación propia. Las otras dos opciones de la ronda del 01/12 (B «Orquesta del paño» y D «Bruma») quedan en `tools/audio/bocetos/` y en la [página de escucha](https://claude.ai/artifact/NYxLq7bGh6k2diBSXKCAb8).

## Preferencias

`preferences.cfg` pasa a **versión 2** (`game_volume`, `music_volume`). Un archivo de versión 1 se lee sin reescribirlo: Juego toma el mayor de dados y efectos; Música queda en cero solo si club y ambiente estaban los dos en cero, y si no toma el valor inicial. El resto de las opciones se conserva. El archivo se reescribe recién al cambiar una opción. Un juego anterior a este cambio trata la versión 2 como futura: la conserva y usa sus valores iniciales.

## Procedencia y cómo se regenera

Todo es original y sintetizado por código: no hay grabaciones, muestras ni melodías ajenas. La composición está en `tools/audio/bocetos/musica.py` y el arreglo del juego, en `tools/audio/bocetos/musica_suave.py`; los sonidos, en `tools/audio/bocetos/sonidos.py` (azar propio y reproducible).

```powershell
py -3.13 tools/audio/exportar_audio.py
```

Requiere Python 3.13 con numpy, scipy y Pillow, y la consola de Godot en el Escritorio. El exportador escribe los sonidos, renderiza la música, la guarda comprimida en QOA (`tools/audio/guardar_musica.gd`) y corre la importación. Cada tema lleva 16 muestras del comienzo repetidas después del bucle: sin ellas el motor deja un chasquido al dar la vuelta.

`tools/audio/bocetos/` conserva además la página de escucha (`armar_pagina.py`, `a_mp3.ps1`) y las mediciones (`verificar.py`).

## Verificación

- `tests/presentation_tests.gd`: archivos y bucles, un tema por ambiente, orden de los sonidos de una tirada (animada, cortada, sin animación y en la vista previa), sonido de jugada fuerte, silencio, controles de Opciones y migración de preferencias.
- `tests/presentation_review.gd` (con GPU): el sonido y la música arrancan en el reproductor real, el cambio de nivel funde al tema nuevo y silenciar apaga todo.
- El 29/11 se decodificaron en el motor los ocho temas pasando por el final del bucle (señal/ruido 33–43 dB contra el original, sin salto en la vuelta) y se grabó la salida de una tirada real con todo al máximo, sin muestras saturadas. Ninguna de estas pruebas reemplaza escucharlo.
