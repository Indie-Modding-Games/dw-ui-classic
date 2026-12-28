# Editing screens

The classic UI is one pack, `packs/ui_classic`. The game reads its files by asset id (the path under the pack
without the extension), so a file keeps working wherever the pack is mounted, and a mod can replace any of them with
a file of the same id in its own pack.

## Where things are

```
packs/ui_classic/
  pack.yaml                    the pack: id ui_classic, layer base, the schemas of its yaml files
  ui/addon.yaml                the default UI: the UI API range it is written for (ui_api) and screen -> document
  ui/common/                   what every screen shares: base.rcss, game_options.lua, screen_fit.lua...
  ui/<screen>/document.rml     a screen, the same in every skin
  ui/<screen>/structure.rcss   its behaviour in every skin (a list that wraps around), never its look
  ui/<screen>/*.lua            its logic
  ui/skins/<skin>/skin.yaml    a skin: which sheets it puts on each screen, its sprite sheets, document_classes
  ui/skins/<skin>/theme.rcss   its common style
  ui/skins/<skin>/<screen>/style.rcss
  ui/ui_skin.yaml              the default skin and its fallback
  ui/ui_sounds.yaml            the sound of each menu prompt
```

The UI API's Lua (`ui/api/`) and the fonts (`ui/fonts/`) are the engine's: they stay in dw-engine's `game` pack.
The commands, events and fields a screen may use are dw-engine's UI contract
(`packages/content/packs/ui/contract.yaml`); its reference is dw-engine's `apps/docs/modding/ui-api.md`.

Each document goes in its own folder, because `menu.rml` and `menu.rcss` in one folder would have the same id.
Style goes in the skins, not in the document: a document only links `../common/base.rcss` and its
`structure.rcss`.

`tools/art/make_card_table.py` draws the card duel's sprites for every skin (`card_duel/art.png`) and prints their
lines for `skin.yaml`; it needs Pillow and Chrome or Chromium.

`tools/art/make_card_market.py` draws the pack shop's pictures (`card_market/art/`): the plain packs, the signs of the
sets and rarities and the opening's lights. A content pack may bring its own packs as `duel/pack/<pack>_front.png`,
`_hero.png`, `_body.png` and `_strip.png`; `--tear <folder>` makes the last two from the others.

## Previewing a change in the game

A development build of dw-engine mounts the UI from its submodule, `packages/ui_classic/packs`. To try a checkout of
this repository instead, point the game at it:

```sh
DWE_UI_PACKS=$PWD/packs <dw-engine>/packages/tooling/dev.sh run -- --ui-demo --content <extracted content>
```

`DWE_UI_PACKS` names a folder of UI packs; its `ui_classic` replaces the built-in one. A development build reloads
an `.rml`, `.rcss` or `.lua` as soon as it is saved, and the log names the file and line of any error. A packaged
game only reads cooked packs: cook this one with dw-engine's `dwx` into `ui_classic.pak` in the game's `packs/`
folder.

When a change is ready, bump the submodule in dw-engine (`git -C packages/ui_classic checkout <commit>` and commit
the new pin), so the game, its packages and its tests use it.

## Every screen in every skin

A screen looks the same in every skin unless each skin styles it, so under the original or the pixel skin it would
show a panel that does not belong there. A new screen gets a sheet in every skin:

1. In each skin, `ui/skins/<skin>/<screen>/style.rcss`, listed in that skin's `skin.yaml`:
   `screens: {<screen>: {styles: [<screen>/style]}}`. Copy the measures, colours and frames of a similar screen of
   that skin.
2. Run `python3 checks/skin_coverage.py` (under a second).

The skins named in `base_skins` (`checks/skin_coverage.yaml`, the modern one) do not count for the skins that extend
them: their sheets are the layer every look builds on. The pixel skin may take a sheet from `ribbon`, which it
extends, but no skin takes it from the modern one. The `inherit` list of that file holds the few pairs where the
generic look is right, each with a reason; it is not a place for debt.

dw-engine's `packages/tooling/skin_sheet.py` shows a screen in every skin side by side, from a game build.

## Icons

The original skin shows the small pictures of the player's disc. The other skins show our own drawings, in
`ui/icons`: a screen's script puts a picture with `disc_art.set(image, source, rect)` (`ui/common/disc_art.lua`),
which swaps it for the drawing that stands in for it when there is one. The drawings have about 128 real pixels a
side, a dark outline, three or four tones and the light from the upper left; check a new one at its size on the
screen, not only enlarged.

An empty `<div class="icon">` of a screen gets its size and picture from each skin. `checks/tests/test_skin_icons.py`
fails when one skin draws it and another does not, and when two orders of a versus match look the same in a skin.

A skin says which drawings each screen shows with the layout option `icons` in its `skin.yaml`: smooth ones (without
the option), `pixel` art, or the disc's pictures (`original`). Scripts never ask which skin is on. A new screen that
uses `disc_art` needs its line in the `disc` (`original`), `ribbon` (`smooth`) and `pixel` skins, and `pixel` inherits what
`ribbon` says.

`disc` is a hidden skin without sheets: it holds the disc's pictures and the arrangement of the screens that `original`,
`ribbon` and `pixel` share. The player picks `ribbon` under the name Ribbon; the skin whose id is `modern` is the plain
base and is not offered.

The disc's sprites a sheet names (`image(stat-hp)`) change in the skin's `skin.yaml` instead: give the drawings a
sprite sheet with the name of the one they replace (`ow-need`). It replaces the base skin's whole, so it repeats what it
keeps; a sprite named again in a sheet of another name works too, but logs a warning.

The pixel skin has its own pixel art of every icon, in `ui/skins/pixel/assets` (`icons`, `items`, `glyphs`, `marks`,
`pictures`): one real pixel per drawn pixel, three for each pixel of the disc's picture, no half-transparent edges.
Those images are indexed PNGs with a `<name>_meta.yaml` that lists two palettes. That keeps them indexed when the pack
is cooked, and with `palette: 0` in `skin.yaml` (or `?palette=0` in a script) the game draws their pixels sharp at any
size; an image without a palette is smoothed. The second palette is a copy of the first.

## The skin look check

`python3 checks/skin_look.py` asks whether each skin's sheets really give every element its look: for every element
of every screen and every skin but the base ones, each generic rule that sets a colour, a fill, a frame or a font
must be overridden by the skin with a rule as specific or more. A failure names the sheet, the selector, the skins
and some of the elements. `checks/skin_look.yaml` lists the generic rules that are right under some skins (an icon,
the map); entries whose reason is `baseline` are old debt to restyle. `--all` prints the listed findings too.

A look can be scoped to one skin of a family: `ribbon` sets `look: ribbon` in the `layout` of its pause menu, partner
pages and fight, and `pixel`, which extends it, sets `look: window`. The rules of `ribbon` that start with
`.layout-look-ribbon` then stay out of `pixel`; the check reads those options too.

A skin also gets the sheets of the skin it extends, so a stronger rule in `ribbon` changes `pixel`. The check lists the
rules that `pixel` newly inherits and does not restyle since the merge base with `origin/main` (`--since` names another
branch), and says which screen needs a `look` line. A skin that starts to extend its parent on the branch is compared
with the commit that does it. Without that history (a shallow clone) the check fails. An inherited rule that is right
gets its entry in `checks/skin_look.yaml`, which can go once the rule is in `main`.

## Checks

The CI (`.github/workflows/ci.yml`) runs on every push and pull request:

- **Lua**: `luacheck packs` (`.luacheckrc`, the same globals as dw-engine's) and `stylua --check packs`
  (`stylua.toml`). `checks/lua_tools.sh <folder>` installs the pinned versions.
- **Skins**: `checks/skin_coverage.py`, `checks/skin_look.py` and their tests
  (`python3 -m unittest discover -s checks/tests`).
- **Screens**: `tests/` has the tests of every screen: labels that must fit in every skin, size and language, menus
  driven with keyboard, pad and pointer, the type scale. They are C++ (doctest) and use dw-engine's test helpers
  (`packages/engine/ui_rmlui/tests` and `packages/engine/ui/tests` there). dw-engine itself only tests its backend and
  that every screen opens. `checks/screen_tests.sh` runs them, and dw-engine's contract tests, on this checkout.
  Every night they run with dw-engine's `main` too, because a text or a rule changed there can break a screen here.

The `engine` submodule pins the dw-engine they are built with. Clone it with `git submodule update --init engine` (not
`--recursive`: dw-engine pins this repository in turn). To run them locally:

```sh
mkdir -p engine/build && rsync -a --delete tests/ engine/build/screen-tests/
git -C engine submodule update --init packages/extractor
cd engine && export PRESET=ci
packages/tooling/dev.sh configure -DDWE_SCREEN_TESTS="$PWD/build/screen-tests"
packages/tooling/dev.sh build --target dwe_ui_screen_tests dwe_ui_tests dwe_ui_rmlui_tests dwe_game_tests \
  dwe_ui_contract_tests
cd .. && checks/screen_tests.sh
```

The whole run takes long: `checks/screen_tests.sh engine 1/8` runs the first of eight parts, as each of CI's machines
does. For one file, run `engine/build/ci/packages/engine/ui_rmlui/dwe_ui_screen_tests --source-file='*HudMinimap*'`
in the container (`dev.sh shell -c`), with `DWE_UI_PACKS` set to a copy of `packs/` under `engine/build`.

When dw-engine changes the UI contract, bump the `engine` submodule here and dw-engine's `packages/ui_classic` pin
there.
