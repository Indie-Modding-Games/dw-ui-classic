"""Every skin draws the icons the screens leave to it: an empty <div class="icon"> (or "...-icon") with a picture in one
skin needs one in all of them, or the others show an empty box (docs/en/editing-screens.md#icons)."""

from __future__ import annotations

import sys
import unittest
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "checks"))

import skin_coverage  # noqa: E402
from skin_look import UI, Audit  # noqa: E402
from skin_look_rules import Element, RmlParser, Rule, RuleIndex, parse_rml  # noqa: E402

# (screen, element) -> the skins that rightly draw no picture there, and why.
WITHOUT_PICTURE = {
    ("online_room", "div#start-icon.button-icon"): ({"devvago", "modern", "original", "ribbon"}, "only text, like the button beside it"),
}

# The classes the game gives an order of a versus match: "command-<n>", or "special-<n>" for a technique's type.
ORDERS = [f"command-{n}" for n in range(1, 8)] + [f"special-{n}" for n in range(7)]


def is_icon(element: Element, parents: set[int]) -> bool:
    named = any(name == "icon" or name.endswith("-icon") for name in element.classes)
    return named and element.tag == "div" and id(element) not in parents


def draws(rule: Rule, states: tuple[str, ...], named: set[str]) -> bool:
    """The rule gives a picture, and not through a class that belongs to another box of the document."""
    return "(" in rule.cats.get("fill", "") and not named & set(states)


def read_screen(audit: Audit, screen: str) -> tuple[RmlParser, dict[str, RuleIndex]]:
    """The document and, for each skin, the rules of its sheets from the first to the last."""
    path = audit.root / UI / screen / "document.rml"
    parsed = parse_rml(path.read_text(encoding="utf-8"))
    linked = [(path.parent / href).resolve() for href in parsed.links]
    return parsed, {skin: RuleIndex([rule for sheet in linked + audit.sheets_of(audit.chain(skin), screen)
                                     for rule in audit.rules(sheet)]) for skin in sorted(audit.looks())}


def undrawn_icons(audit: Audit, screen: str) -> dict[str, set[str]]:
    parsed, sheets = read_screen(audit, screen)
    parents = {id(element.parent) for element in parsed.elements}
    named = {f".{name}" for element in parsed.elements for name in element.classes}
    icons = [element for element in parsed.elements if is_icon(element, parents)]
    drawn: dict[int, set[str]] = defaultdict(set)
    hidden: dict[int, set[str]] = defaultdict(set)
    for skin, rules in sheets.items():
        out = audit.hidden(parsed.elements, rules.rules)
        for icon in icons:
            if id(icon) in out:
                hidden[id(icon)].add(skin)
            elif any(draws(rule, states, named) for rule, states in audit.matches(rules, icon)):
                drawn[id(icon)].add(skin)
    undrawn: dict[str, set[str]] = defaultdict(set)
    for icon in icons:
        missing = audit.looks() - drawn[id(icon)] - hidden[id(icon)]
        if drawn[id(icon)] and missing:
            undrawn[icon.name()] |= missing
    return undrawn


def order_pictures(audit: Audit, rules: RuleIndex, order: Element) -> dict[tuple[str, ...], str]:
    """The picture the rules give an order's box for each icon class, alone and with the class of the blink."""
    return {tuple(sorted(states)): rule.cats["fill"] for rule, states in audit.matches(rules, order)
            if "(" in rule.cats.get("fill", "")}


class SkinIconTests(unittest.TestCase):
    def setUp(self):
        base, _ = skin_coverage.read_list(ROOT / skin_coverage.LIST)
        self.audit = Audit(ROOT, base)

    def test_every_skin_draws_the_icons_of_the_screens(self):
        found = {(screen, icon): skins for screen in skin_coverage.screens_of(ROOT / UI)
                 for icon, skins in undrawn_icons(self.audit, screen).items()}
        self.assertEqual(found, {place: skins for place, (skins, _) in WITHOUT_PICTURE.items()})

    def test_every_skin_tells_the_orders_of_a_versus_match_apart(self):
        parsed, sheets = read_screen(self.audit, "versus")
        order = next(element for element in parsed.elements if "vs-cmd" in element.classes)
        wanted = {tuple(sorted(states)) for name in ORDERS for states in ((f".icon-{name}",), (f".icon-{name}", ".blink"))}
        for skin, rules in sheets.items():
            with self.subTest(skin=skin):
                pictures = order_pictures(self.audit, rules, order)
                self.assertEqual(wanted - set(pictures), set(), "orders without a picture")
                shown = [pictures[states] for states in wanted]
                self.assertEqual(len(set(shown)), len(shown), "orders with the same picture")


if __name__ == "__main__":
    unittest.main()
