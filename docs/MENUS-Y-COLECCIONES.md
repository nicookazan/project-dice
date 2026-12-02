# Menús y colecciones rediseñados (01/12/2026)

Pedido del autor, elegido sobre bocetos (lienzo «Bocetos de menús y colecciones» y página «Resumen de menús y colecciones»). Solo presentación: ningún cambio toca la partida, el guardado ni el azar de la partida.

## Qué cambió

| Pantalla | Antes | Ahora |
|---|---|---|
| Tienda | Pared vacía a la izquierda de la nube | Ventana de madera (`Backdrop._draw_shop_window`) con el exterior del nivel: día, tarde, noche, tablones (nivel 4, «cierre»), espacio, agujero negro y cielo. Sale el rótulo «NIVEL n · … · DATOS PROVISIONALES» |
| Menú inicial | Botones sobre el paño izquierdo | La misma libreta de la mesa (misma textura y lugar, `scripts/menu_notebook.gd`) con las opciones en su letra pixel (a 1,5×), cada una apoyada en un renglón; la elegida o con foco lleva resaltador pegado a la letra. «Nueva partida» (Normal y, abajo, Tutorial) y «Colecciones» se escriben en la misma hoja; «Normal» abre el recuadro de vasos. Los botones conservan nombre, texto y acción |
| Dados del paño | — | Cinco dados con material, elemento y número al azar (`scripts/menu_dice.gd`). Son los mismos `Die` de la mesa, a su tamaño y con el elemento animado según las preferencias; se agarran (crecen un poco), se sueltan dentro del paño y con doble clic se tiran de nuevo. Encima del dado sale la ficha de la sinergia con el marco de los recuadros del juego |
| Opciones | Ventana con interruptores deslizables, sliders y botones sueltos | Hoja de libreta más chica (escala 0,75; `scripts/options_notebook.gd`): casillas tachadas a lápiz, volúmenes en diez bloques con − y +, velocidad con ◀ ▶. Salen «Probar sonidos», «Ver diseños de dados» y los textos explicativos |
| Colecciones | Seis entradas en el paño del medio | Cuatro entradas escritas en la libreta: Stickers, Medallas y monedas, Sinergias y Logros. Salen «Dados y gemas» y «Materiales y elementos» del menú (las galerías siguen en el código: `show_dice_gallery`, `show_component_gallery`) |
| Medallas y monedas | Una vitrina con todo mezclado | Dos solapas (Medallas, Monedas) con sus páginas |
| Marco de la vitrina | El estante se cortaba contra el paño rojo | Marco de madera tallada con filete dorado y sombra interior (`CoinShelf.ShelfFrame`). Lo usan también Sinergias y Logros |
| Sinergias | Todas visibles, las no activadas apagadas | Las no descubiertas son cartas tapadas: candado y «Bloqueada», sin dado ni nombre. Al elegirlas dicen «Material + Elemento · Sin descubrir» |
| Logros | 10 por estante (30 + 12) | 7 por estante: dos páginas de 21, medallas un 20 % más grandes |

## Arte

No hay arte nuevo en el menú: la hoja es `libreta-v4.png`, la de la mesa, y la letra es `letra-libreta.fnt` y `letra-libreta-negrita.fnt`, a su tamaño.

## Decisiones y límites

- «Conseguida» para una sinergia es haberla activado una vez (`synergies_seen`). El texto «Se descubre la primera vez que se activa en una mano» lo propuso el asistente: confirmar con el autor.
- Los controles de Opciones siguen siendo `CheckButton`, `HSlider` y `OptionButton` con los mismos nombres; el deslizador y la lista quedan ocultos detrás de los bloques y las flechas. Los nombres de velocidad pasaron a «Sin animación», «Normal» y «Rápida».
- La ventana de Opciones se viste sin marco ni título; `present_detail` vuelve a vestirla para las demás fichas.
- Los dados del menú usan su propio generador de azar (no el de la partida).
- «Normal» siempre abre el recuadro de vasos, aunque solo haya uno libre; ya no hay «Vasos» ni «Próximamente». La pregunta del tutorial (`choose_campaign`) queda en el código pero el menú no la usa.
- Revisión visual: `tests/menus_colecciones_review.gd` (necesita GPU, sin `--headless`) deja las capturas en `test-results/menus-*.png`.
