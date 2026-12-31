# Mesas vivas

La mesa del duelo de cartas puede moverse y responder al duelo y al dedo. Su imagen (`duel/table/<mesa>`) queda siempre
entera abajo; las piezas que se mueven van encima y en reposo se ven igual que ella. Por eso solo queda la imagen cuando
el movimiento de las cartas está apagado, en una mesa sin escena y cuando un paquete trae la imagen sin su atlas.

- `ui/card_duel/living/tables/<mesa>.lua`: la escena de una mesa. `document.rml` carga cada una.
- `duel/table/<mesa>_scene_<n>.webp`, junto a la imagen de la mesa: las hojas de su atlas, de unos 768x576 cada una. Una
  hoja se lee y se descomprime entre dos cuadros, así que una grande detendría el duelo al abrirse. Se cargan una por una
  mientras se ve la imagen, y la escena aparece cuando están todas.
- `ui/card_duel/living/`: el reproductor, igual para todas. Nada en él conoce una mesa por su nombre.

## Una escena

Las posiciones son píxeles de la imagen de 1920x1080 en las piezas, y de 1280x720 en lámparas, puntos y distancias.

| Campo | Qué guarda |
|---|---|
| `atlas`, `sheets` | el comienzo del nombre de las hojas, y el ancho y el alto de cada una |
| `pieces` | `{ tipo, x en la hoja, y en la hoja, ancho, alto, x, y, giro x, giro y, hoja, ... }`, dibujadas en ese orden. El punto de giro se cuenta desde la esquina de la pieza |
| `kinds` | cómo se mueve cada tipo de pieza: `move` nombra una función de `living_moves.lua` y el resto son sus números. Un tipo sin fila se queda quieto (`ground`) |
| `lamps` | dónde encuentra el dedo cada lámpara |
| `specks` | las imágenes pequeñas del aire, como filas de `pieces` |
| `airs` | lo que vuela: imagen y color, cuántos salen con cada suceso (`count`), cómo van y lo que la mesa suelta sola (`idle`) |

Una pieza también puede tener `scale` (su imagen es más pequeña que lo que cubre), `side` (`you`, `rival`, `both`),
`lamp` (su número), `up` (luz que una lámpara suma o quita), `angle` (su parte de un aro) y `frame` (su momento de una
superficie).

`asleep = true` deja pasar el dedo. Una esquina en una hoja es múltiplo de 8 y entre dos piezas hay 6 píxeles vacíos, así
una ventana más pequeña no muestra una línea de la vecina.

## Movimientos

| Movimiento | Para |
|---|---|
| `sway` | lo que crece, cuelga, flota o está en el suelo: `turn`, `x`, `y`, `breath` solo; `kick`, `push`, `bend`, `jump`, `squash`, `whirl` al empujarlo |
| `flag`, `fly`, `follow`, `figure` | tela, lo que vuela en círculo, la sombra que lo sigue, los dos que miran |
| `flame` | fuego que sigue a su lámpara |
| `lamp`, `arc`, `shade` | luz: una lámpara, un doceavo de un aro, la sombra sobre un aro |
| `veil` | niebla, agua o ruedas: unos pocos momentos que se funden entre sí |

Los sucesos son `place`, `draw`, `shuffle`, `turn`, `hit`, `evolve`, `knockout`, `win` y `touch` (`living_events.lua`):
cada uno empieza en un punto, corre hacia afuera y se debilita.

## Criaturas vivas

Con un paquete de cartas que las tenga, las dos piezas `figure` son modelos que el juego dibuja en vivo, con la luz de
su mesa y una sombra. `living_figures.lua` pone la imagen del juego (`card_duel.side.<n>.figure`) donde iría la pieza
pintada, en el mismo lugar del orden, y le cuenta al juego lo que le pasa a cada lado y cuándo se ve. Qué gestos
responden lo decide el juego (`duel/figure_acts`). La pieza pintada se queda cuando el juego no da imagen: la opción
apagada, una criatura sin modelo o una mesa que el paquete no describe.

Una fila `behind`, justo antes de las figuras, tiene lo que la criatura pintada y su sombra tapan de la mesa, para su
lado (`side`). Solo se dibuja con una criatura viva, que se aparta de ahí.

Un ataque espera 0,3 s a que la criatura viva tome impulso antes de que golpee su carta, y el golpe que termina el duelo
ya se cuenta como victoria, para que se vea a quien gana antes de que el cuadro del final tape la mesa.

## A los lados de la mesa

En una ventana más ancha que 16:9, los lados muestran `living/sides/<table>.webp`: la imagen de la mesa, pequeña,
desenfocada y oscura. Una mesa sin escena muestra ahí su propia imagen.
