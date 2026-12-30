# Living tables

The table under the card duel can move and answer the duel and the finger. Its picture (`duel/table/<table>`) always
stays whole at the bottom; the moving pieces lie over it and at rest they look like it. So the picture is all there is
when the cards' movement is off, for a table without a scene, and when a pack brings the picture without its atlas.

- `ui/card_duel/living/tables/<table>.lua`: the scene of a table. `document.rml` loads each one.
- `duel/table/<table>_scene_<n>.webp`, beside the table's picture: the sheets of its atlas, about 768x576 each. A sheet
  is read and decoded between two frames, so a big one would stop the duel as it opens. They load one at a time while the
  picture stands in, and the scene appears once all are there.
- `ui/card_duel/living/`: the player, the same for every table. Nothing in it knows a table by name.

## A scene

Positions are pixels of the 1920x1080 picture for the pieces, and 1280x720 for lamps, points and distances.

| Field | What it holds |
|---|---|
| `atlas`, `sheets` | the start of the sheets' file name, and the width and height of each |
| `pieces` | `{ kind, sheet x, sheet y, width, height, x, y, turn x, turn y, sheet, ... }`, drawn in this order. The turning point counts from the piece's corner |
| `kinds` | how each kind of piece moves: `move` names a function of `living_moves.lua`, the rest are its numbers. A kind without a row stays still (`ground`) |
| `lamps` | where a finger finds each lamp |
| `specks` | the small pictures of the air, as rows of `pieces` |
| `airs` | what flies: the picture and colour, how many leave at each event (`count`), how they go, and what the table gives off by itself (`idle`) |

A piece may also have `scale` (its picture is smaller than what it covers), `side` (`you`, `rival`, `both`), `lamp` (its
number), `up` (light that a lamp adds, or takes away), `angle` (its part of a ring) and `frame` (its moment of a surface).

`asleep = true` lets the finger through. A corner in a sheet is a multiple of 8, with 6 empty pixels between two
pieces, so a smaller window shows no line of a neighbour.

## Moves

| Move | For |
|---|---|
| `sway` | what grows, hangs, floats or lies there: `turn`, `x`, `y`, `breath` by itself; `kick`, `push`, `bend`, `jump`, `squash`, `whirl` when it is pushed |
| `flag`, `fly`, `follow`, `figure` | cloth, what flies a loop, a shadow that goes with it, the two that watch |
| `flame` | fire that follows its lamp |
| `lamp`, `arc`, `shade` | light: a lamp, a twelfth of a ring, the shade over a ring |
| `veil` | mist, water or wheels: a few moments that fade into each other |

The events are `place`, `draw`, `shuffle`, `turn`, `hit`, `evolve`, `knockout`, `win` and `touch`
(`living_events.lua`): each starts at a point, runs outwards and gets weaker.
