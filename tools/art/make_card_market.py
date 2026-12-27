#!/usr/bin/env python3
"""Draws the card pack shop's pictures (packs/ui_classic/ui/card_market/art/), our own art: the rarities' badges, the
sets' signs, the coins, a plain pack of each colour for a content without its own, and the light of the opening.
card_market/sheet.html draws them; this cuts them out and tears each pack in two, its body and the strip that flies off.

With --tear it only tears a folder's packs: <pack>_front.png and, when it has one, <pack>_hero.png.

Needs Pillow and Chrome or Chromium (CHROME names it).

Usage: tools/art/make_card_market.py [output folder]
       tools/art/make_card_market.py --tear <folder>
"""

import colorsys
import json
import math
import random
import sys
import urllib.parse
from pathlib import Path

from make_card_table import shoot
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "packs/ui_classic/ui/card_market/art"
SHEET = (2048, 2400)
GAP = 8
COLOURS = 128

PACKS = ("fire", "ice", "nature", "darkness", "rare", "story", "classic", "champion")
SIZES = {
    "rays": (1000, 1000), "sparks": (1024, 576), "ring": (640, 640), "glow": (256, 256),
    **{f"pack_{name}": (336, 480) for name in PACKS if name != "story"},
    "crown": (200, 272), "trophy": (180, 220), "table": (196, 112), "title": (110, 116),
    **{f"rarity_{rarity}": (96, 96) for rarity in range(4)}, **{f"set_{name}": (96, 96) for name in PACKS},
    "lock": (96, 112), "bits": (48, 48), "points": (48, 48), "step_done": (72, 72), "step_open": (72, 72),
    **{f"arrow_{way}": (32, 32) for way in ("left", "right", "up", "down")},
}
# The light's shades of white carry no colour to save.
LIGHTS = ("glow", "rays")
# A shiny card's finish: its size, its round corner, how thick its frame and how low its name, and where the bands go.
SHINE, SHINE_ROUND, SHINE_FRAME, SHINE_NAME = (200, 272), 9, 8, 44
SHINE_BANDS = ((92, 5), (150, 9), (232, 5))
# The letters of a light key cap; the other two arrows are these turned over by the sheet.
INK, INK_ARROWS = "#06263a", ("left", "up")
# Where a pack tears, down from its top, and how far the edge wanders, as shares of its height.
TEAR, HERO_TEAR, WANDER = 0.115, 0.15, 0.016


def layout():
    boxes, x, y, row = {}, GAP, GAP, 0
    for name, (width, height) in SIZES.items():
        if x + width + GAP > SHEET[0]:
            x, y, row = GAP, y + row + GAP, 0
        boxes[name] = [x, y, width, height]
        x, row = x + width + GAP, max(row, height)
    if y + row > SHEET[1]:
        raise SystemExit(f"the sheet needs {y + row} rows")
    return boxes


def tear(pack, seed, share=TEAR):
    """The pack without its top, with the light at the edge, and the top on its own."""
    width, height = pack.size
    wander = random.Random(seed)
    edge = [(x, height * (share + wander.uniform(-WANDER, WANDER))) for x in range(0, width + 1, width // 34)]
    edge.append((width, height * share))
    below, above = Image.new("L", pack.size), Image.new("L", pack.size)
    ImageDraw.Draw(below).polygon([*edge, (width, height), (0, height)], fill=255)
    ImageDraw.Draw(above).polygon([*edge, (width, 0), (0, 0)], fill=255)
    alpha = pack.getchannel("A")
    clear = Image.new("L", pack.size)
    body, strip = pack.copy(), pack.copy()
    strip.putalpha(Image.composite(alpha, clear, above))
    light = Image.new("L", pack.size)
    ImageDraw.Draw(light).line(edge, fill=255, width=max(3, height // 90), joint="curve")
    light = ImageChops.lighter(light, light.filter(ImageFilter.GaussianBlur(height // 90)))
    body.paste(Image.new("RGB", pack.size, "#fff6d0"), mask=light)
    body.putalpha(Image.composite(alpha, clear, below))
    return body, strip


def save(image, path, colours=COLOURS):
    image = image.quantize(colours, method=Image.Quantize.FASTOCTREE) if colours else image
    image.save(path, optimize=True)


def ink(image):
    """An arrow for a light key cap: a cap and its arrow share one tint, so the dark one is a drawing of its own."""
    dark = Image.new("RGBA", image.size, INK)
    dark.putalpha(image.convert("RGBA").getchannel("A"))
    return dark


def shine():
    """The finish of a shiny card: a rainbow along its frame and three thin bands across, faint over the picture."""
    width, height = SHINE
    image = Image.new("RGBA", SHINE)
    pixels = image.load()
    for y in range(height):
        for x in range(width):
            corner = min(x, width - 1 - x), min(y, height - 1 - y)
            along = x + (height - y) * 0.55
            edge = min(corner)
            if max(corner) < SHINE_ROUND < math.dist(corner, (SHINE_ROUND, SHINE_ROUND)):
                continue
            band = max(math.exp(-(((along - at) / wide) ** 2)) for at, wide in SHINE_BANDS)
            frame = 0.78 if edge < SHINE_FRAME else 0.78 * math.exp(-(edge - SHINE_FRAME) / 3.5)
            alpha = max(0.06, frame, (0.3 if y < SHINE_NAME else 0.2) * band + 0.06)
            light = 0.45 if edge < SHINE_FRAME else 0.6
            colour = colorsys.hls_to_rgb(along / 150 % 1, 0.62 + 0.2 * band, light + 0.35)
            pixels[x, y] = (*(round(255 * part) for part in colour), round(255 * alpha))
    return image


def tear_folder(folder):
    for front in sorted(folder.glob("*_front.png")):
        name = front.name.removesuffix("_front.png")
        hero = folder / f"{name}_hero.png"
        whole, share = (hero, HERO_TEAR) if hero.exists() else (front, TEAR)
        body, strip = tear(Image.open(whole).convert("RGBA"), name, share)
        for part, image in (("body", body), ("strip", strip)):
            if not (folder / f"{name}_{part}.png").exists():
                image.save(folder / f"{name}_{part}.png", optimize=True)


def main():
    arguments = sys.argv[1:]
    if arguments[:1] == ["--tear"]:
        tear_folder(Path(arguments[1]))
        return
    out = Path(arguments[0]) if arguments else OUT
    out.mkdir(parents=True, exist_ok=True)
    boxes = layout()
    sheet = shoot(HERE / "card_market/sheet.html", SHEET, "?" + urllib.parse.urlencode({"boxes": json.dumps(boxes)}))
    for name, (x, y, width, height) in boxes.items():
        image = sheet.crop((x, y, x + width, y + height))
        if name.startswith("pack_"):
            pack = name.removeprefix("pack_")
            for part, shown in zip(("front", "body", "strip"), (image, *tear(image, pack)), strict=True):
                save(shown, out / f"{pack}_{part}.png")
        else:
            save(image, out / f"{name}.png", None if name in LIGHTS else COLOURS)
    for way in INK_ARROWS:
        save(ink(Image.open(out / f"arrow_{way}.png")), out / f"arrow_{way}_ink.png")
    save(shine(), out / "shine.png", None)


if __name__ == "__main__":
    main()
