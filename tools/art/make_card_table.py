#!/usr/bin/env python3
"""Draws the card duel's sprites (packs/ui_classic/ui/skins/<skin>/card_duel/art.png), our own art: the
cards' frames and backs, the duellists' halo, ring and gems, the attack rows, the phases' icons and the big button.
card_table/atlas.html draws them in the skin's colours; the pixel skins' come out as pixel art, PIXEL atlas pixels a
dot. Every skin's atlas has the same layout, so its sprites in skin.yaml (sheet card-duel-art) are the same lines:
--sprites prints them. The plain table for a pack without one (ui/card_duel/table.png) comes from table.html.

Needs Pillow and Chrome or Chromium (CHROME names it).

Usage: tools/art/make_card_table.py [--sprites] [skins folder]
"""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import urllib.parse
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent / "card_table"
SKINS = Path(__file__).resolve().parents[2] / "packs/ui_classic/ui/skins"
SIZE = (2046, 2301)
TABLE_SIZE = (1280, 720)
PIXEL = 3
COLOURS = 32
GAP = 12

SMOOTH = {
    "soft": 1, "round": "18px", "gemround": "6px", "dpround": "30px", "pillround": "31px", "signround": "50%",
    "goround": "39px", "edge": "#0b0c11", "gold": "#d8a94e", "plate1": "#f7f2e4", "plate2": "#cfc6ae",
    "shine": "#fff8", "play1": "#7ff0ff", "play2": "#29c8ffcc", "sel1": "#ffe27a", "sel2": "#ffb52ecc",
    "go1": "#ffb14a", "go2": "#f0701a", "go3": "#c74309", "golight": "#ffe0a6", "godark": "#3a1605",
    "goglow": "#ff8a2799",
}
DOTS = {**SMOOTH, "soft": 0, "round": "12px", "gemround": "0", "pillround": "12px", "signround": "9px",
        "dpround": "12px", "goround": "12px", "shine": "transparent"}
SKIN_THEMES = {
    "modern": (SMOOTH, False),
    "pixel": ({**DOTS, "gold": "#efc63c", "play1": "#8ad8ff", "sel1": "#ffe27a", "go1": "#f7b23c", "go2": "#e07a1c",
               "go3": "#a84a10", "golight": "#ffe9a8", "godark": "#101c28"}, True),
    "devvago": ({**DOTS, "gold": "#ffd51e", "edge": "#061321", "play1": "#72c7ff", "sel1": "#ffe64a",
                 "go1": "#ffe64a", "go2": "#f2b61e", "go3": "#b87a10", "golight": "#fff6b0", "godark": "#0a2035"},
                True),
    "original": ({**DOTS, "round": "3px", "pillround": "3px", "signround": "3px", "dpround": "3px", "goround": "3px",
                  "gold": "#a0a000", "edge": "#04070a", "plate1": "#c8c8c0", "plate2": "#c8c8c0", "play1": "#90d9fa",
                  "sel1": "#fff371", "go1": "#a05a18", "go2": "#a05a18", "go3": "#a05a18", "golight": "#a0a000",
                  "godark": "#04070a"}, True),
}

# Each sprite: what draws it, its argument and its size with the room its glow takes.
SPRITES = [
    ("frame-0", "suit", "red", 330, 450), ("frame-1", "suit", "blue", 330, 450),
    ("frame-2", "suit", "green", 330, 450), ("frame-3", "suit", "dark", 330, 450),
    ("frame-4", "suit", "yellow", 330, 450), ("frame-other", "other", "", 330, 450),
    *((f"back-{name}", "back", name, 201, 273)
      for name in ("book", "snowflake", "flame", "leaf", "moon", "gear", "sun", "infinity")),
    *((f"badge-{name}", "badge", name, 144, 144)
      for name in ("book", "snowflake", "flame", "leaf", "moon", "gear", "sun", "infinity")),
    ("slot", "slot", "", 246, 336),
    ("back-edge", "layer", "", 201, 273),
    ("halo-you", "halo", "you", 381, 381), ("halo-rival", "halo", "rival", 381, 381),
    ("ring", "ring", "", 171, 171), ("points", "points", "", 105, 72),
    ("gem-you", "gem", "you", 60, 60), ("gem-rival", "gem", "rival", 60, 60), ("gem-none", "gem", "none", 60, 60),
    *((f"pill-{n}", "pill", n, 336, 99) for n in range(3)), *((f"pill-on-{n}", "pillon", n, 336, 99) for n in range(3)),
    *((f"sign-{n}", "sign", n, 51, 51) for n in range(3)),
    *((f"phase-{name}", "phase", name, 129, 129) for name in ("prepare", "evolve", "battle")),
    *((f"phase-on-{name}", "phaseon", name, 129, 129) for name in ("prepare", "evolve", "battle")),
    ("phase-done", "phasedone", "", 129, 129),
    ("button", "button", "", 378, 126), ("button-lit", "button", "lit", 378, 126), ("button-off", "button", "off", 378, 126),
    ("glow-play", "glow", "play", 126, 126), ("glow-chosen", "glow", "chosen", 126, 126),
    ("glow-shadow", "glow", "shadow", 126, 126),
    *((f"fx-{name}", "fx", name, 330, 330) for name in ("light", "burst", "ring", "dust")),
]
# The glows stretch round a card: the middle of their nine patches.
PATCH_MIDDLE = ("glow-play", "glow-chosen", "glow-shadow")
PATCH_INSET = 57


def layout():
    """Rows of sprites, left to right, each starting at a whole dot of the pixel skins."""
    placed, x, y, row = {}, GAP, GAP, 0
    for name, draw, argument, width, height in SPRITES:
        if x + width + GAP > SIZE[0]:
            x, y, row = GAP, y + row + GAP, 0
        placed[name] = [draw, argument, x, y, width, height]
        x, row = x + width + GAP, max(row, height)
    if y + row + GAP > SIZE[1]:
        raise SystemExit(f"the atlas needs {y + row + GAP} rows")
    return placed


def sprite_lines(placed):
    lines = []
    for name, (_, _, x, y, width, height) in placed.items():
        lines.append(f"      cd-{name}: [{x}, {y}, {width}, {height}]")
        if name in PATCH_MIDDLE:
            side = width - 2 * PATCH_INSET
            lines.append(f"      cd-{name}-inner: [{x + PATCH_INSET}, {y + PATCH_INSET}, {side}, {side}]")
    return lines


def shoot(page, size, query=""):
    chrome = os.environ.get("CHROME") or shutil.which("google-chrome") or shutil.which("chromium")
    if chrome is None:
        raise SystemExit("make_card_table.py needs Chrome or Chromium")
    with tempfile.TemporaryDirectory() as folder:
        out = Path(folder) / "shot.png"
        subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={folder}/profile",
                        "--default-background-color=00000000", "--force-device-scale-factor=1",
                        f"--window-size={size[0]},{size[1]}", f"--screenshot={out}", f"{page.as_uri()}{query}"],
                       check=True, timeout=60, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return Image.open(out).convert("RGBA").crop((0, 0, *size))


def as_dots(image, placed):
    """The atlas as pixel art: one colour a dot, whole or see-through, and few of them in each sprite, so a frame's
    colour is never traded for its neighbours'."""
    small = image.resize((image.width // PIXEL, image.height // PIXEL), Image.Resampling.BOX)
    alpha = small.getchannel("A").point(lambda a: 0 if a < 24 else (255 if a > 150 else (a + 32) // 64 * 64))
    flat = Image.new("RGB", small.size)
    for _, _, x, y, width, height in placed.values():
        box = (x // PIXEL, y // PIXEL, (x + width) // PIXEL, (y + height) // PIXEL)
        sprite = small.crop(box).convert("RGB").quantize(COLOURS, dither=Image.Dither.NONE)
        flat.paste(sprite.convert("RGB"), box[:2])
    flat.putalpha(alpha)
    return flat.resize((flat.width * PIXEL, flat.height * PIXEL), Image.Resampling.NEAREST)


def main():
    arguments = sys.argv[1:]
    placed = layout()
    if "--sprites" in arguments:
        print("\n".join(sprite_lines(placed)))
        return
    skins = Path(arguments[0]) if arguments else SKINS
    for skin, (theme, dots) in SKIN_THEMES.items():
        query = "?" + urllib.parse.urlencode({"theme": json.dumps(theme), "sprites": json.dumps(placed)})
        atlas = shoot(HERE / "atlas.html", SIZE, query)
        folder = skins / skin / "card_duel"
        folder.mkdir(parents=True, exist_ok=True)
        (as_dots(atlas, placed) if dots else atlas).save(folder / "art.png", optimize=True)
    table = shoot(HERE / "table.html", TABLE_SIZE).convert("RGB")
    table.save(skins.parent / "card_duel/table.png", optimize=True)


if __name__ == "__main__":
    main()
