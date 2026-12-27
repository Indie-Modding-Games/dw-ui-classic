#!/usr/bin/env python3
"""The skin look check (docs/en/editing-screens.md#the-skin-look-check).

    skin_look.py [--root DIR] [--list FILE] [--since REF] [--all]

skin_coverage.py asks that every screen has a sheet of its own in every skin. This check goes one level down: for
every element of every screen document and every skin that is not a base skin, it finds the look (colour, fill,
frame, font) that reaches the element from the generic layer (the document's own sheets and the base skins' sheets)
and that the skin's own sheets do not restyle. Each such rule of the generic layer, by sheet, selector and skin, is a
finding; one listed in the list file (with its reason, or `baseline` for debt from before the check) passes. The check
reads the files only, approximately on purpose: see the guide for the model. --all prints the listed ones too.

A skin also gets the sheets of the skins it extends. That is how a family shares its look, so what it already
inherits passes; a rule it does not restyle and did not inherit where the branch starts (--since) is a finding.
"""

from __future__ import annotations

import argparse
import re
import sys
import tempfile
from collections import defaultdict
from dataclasses import dataclass, field
from pathlib import Path

import yaml

import skin_coverage
import skin_look_since
from skin_look_rules import CATEGORIES, PLATE, Element, Matcher, Rule, RuleIndex, parse_rcss, parse_rml

DOC = "docs/en/editing-screens.md#the-skin-look-check"
UI = Path("packs/ui_classic/ui")
PACK = Path("packs/ui_classic")
LIST = Path("checks/skin_look.yaml")
SINCE = "origin/main"
BASELINE = "baseline"
# Classes the engine puts on the elements it touches (PromptMarkup.cpp): a skin rule that needs one still covers.
ASSUMED_STATES = {".glyph"}
ENGINE_PREFIXES = ("glyph-", "family-", "face-")
TRANSPARENT = re.compile(r"^\s*(transparent|none|0|0dp|0px|#0000|#00000000|rgba\([^)]*,\s*0\s*\))\s*$")
LUA_STRING = re.compile(r"\"([a-z][a-z0-9_-]*)\"|'([a-z][a-z0-9_-]*)'")
LUA_PREFIX = re.compile(r"\"([a-z][a-z0-9_-]*-)\"\s*\.\.")
LUA_SET_CLASS = re.compile(r"set_class\(\s*\"([\w-]+)\"")


@dataclass
class Skin:
    id: str
    extends: str | None
    theme: list[str]
    screens: dict[str, list[str]]
    classes: dict[str, dict[str, list[str]]]
    layer: bool  # hidden and without screens: it only lends pictures and layouts to the looks over it
    layout: dict[str, dict[str, str]]  # each screen's options, which its body carries as layout-<option>-<value>


@dataclass(frozen=True)
class Finding:
    sheet: str
    selector: str
    skin: str
    screen: str
    element: str


@dataclass
class States:
    """What the UI Lua may do to classes at run time: every string literal may be a class it sets, the classes it
    turns on and off never hide an element for good, and a prefix joined to a value is any class with that prefix."""
    strings: set[str]
    toggled: set[str]
    prefixes: set[str]
    known: dict[str, bool] = field(default_factory=dict)

    def __call__(self, cls: str) -> bool:
        if cls not in self.known:
            self.known[cls] = cls in self.strings or "." + cls in ASSUMED_STATES or \
                cls.startswith((*ENGINE_PREFIXES, *self.prefixes))
        return self.known[cls]


def ui_states(ui: Path) -> States:
    states = States(set(), {"hidden"}, set())
    for lua in sorted(ui.rglob("*.lua")):
        if "skins" in lua.relative_to(ui).parts:
            continue
        text = lua.read_text(encoding="utf-8")
        states.strings |= {m.group(1) or m.group(2) for m in LUA_STRING.finditer(text)}
        states.toggled |= set(LUA_SET_CLASS.findall(text))
        states.prefixes |= set(LUA_PREFIX.findall(text))
    return states


def load_skins(ui: Path) -> dict[str, Skin]:
    skins = {}
    for path in sorted(ui.glob("skins/*/skin.yaml")):
        data = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
        screens = {name: list(entry.get("styles") or []) for name, entry in (data.get("screens") or {}).items()
                   if isinstance(entry, dict)}
        classes = {name: dict(entry) for name, entry in (data.get("document_classes") or {}).items()}
        skin_id = str(data.get("id", path.parent.name))
        skins[skin_id] = Skin(skin_id, data.get("extends"), list(data.get("theme") or []), screens, classes,
                               bool(data.get("hidden")) and not screens, data.get("layout") or {})
    return skins


class Audit:
    def __init__(self, root: Path, base: set[str], states: States | None = None) -> None:
        self.root, self.base = root, base
        self.skins = load_skins(root / UI)
        self.states = states or ui_states(root / UI)
        self.matcher = Matcher(self.states)
        self.cache: dict[Path, list[Rule]] = {}

    def rules(self, path: Path) -> list[Rule]:
        if path not in self.cache:
            name = str(path.relative_to(self.root / UI)) if path.is_relative_to(self.root / UI) else str(path)
            self.cache[path] = parse_rcss(path.read_text(encoding="utf-8"), name) if path.is_file() else []
        return self.cache[path]

    def sheet(self, skin: str, asset: str) -> Path:
        if asset.startswith("ui/"):
            return self.root / PACK / f"{asset}.rcss"
        return self.root / UI / "skins" / skin / f"{asset}.rcss"

    def looks(self) -> set[str]:
        return {skin_id for skin_id, skin in self.skins.items() if not skin.layer}

    def chain(self, skin_id: str) -> list[Skin]:
        chain = [self.skins[skin_id]]
        while chain[0].extends in self.skins and self.skins[chain[0].extends] not in chain:
            chain.insert(0, self.skins[chain[0].extends])
        return chain

    def sheets_of(self, skins: list[Skin], screen: str) -> list[Path]:
        return [self.sheet(skin.id, asset) for skin in skins for asset in skin.theme + skin.screens.get(screen, [])]

    @staticmethod
    def body_classes(chain: list[Skin], screen: str) -> set[str]:
        options: dict[str, str] = {}
        for skin in chain:
            options |= skin.layout.get(screen) or {}
        return {f"layout-{option}-{value}" for option, value in options.items()}

    def matches(self, rules: RuleIndex, element: Element):
        for rule in rules.reaching(element):
            found = self.matcher.selector(rule.selector, element)
            if found.ok and found.anchored:
                yield rule, found.states

    def hidden(self, elements: list[Element], rules: list[Rule]) -> set[int]:
        """The elements a stateless display: none hides, and their children."""
        hidden: set[int] = set()
        shown = RuleIndex([rule for rule in rules if rule.display])
        for order, rule in enumerate(shown.rules):
            rule.order = order
        for element in elements:
            best, shown_sometimes = None, False
            for rule, states in self.matches(shown, element):
                toggled = any(c in self.states.toggled for _, part in rule.selector.parts for c in part.classes)
                shown_sometimes |= bool(states or toggled) and rule.display != "none"
                key = (rule.selector.specificity, rule.order)
                best = (key, rule.display) if not (states or toggled) and (best is None or key > best[0]) else best
            parent_hidden = element.parent is not None and id(element.parent) in hidden
            if parent_hidden or (best is not None and best[1] == "none" and not shown_sometimes):
                hidden.add(id(element))
        return hidden

    def leaks(self, element: Element, generic: RuleIndex, own: RuleIndex, cats: set[str]) -> list[Rule]:
        restyled = list(self.matches(own, element))
        found = []
        for rule, states in self.matches(generic, element):
            looks = [cat for cat, value in rule.cats.items()
                     if cat in cats and not (cat in ("fill", "frame", PLATE) and TRANSPARENT.match(value))]
            if any(not self.covered(cat, rule, states, restyled) for cat in looks):
                found.append(rule)
        return found

    @staticmethod
    def covered(cat: str, rule: Rule, states: tuple[str, ...], restyled: list[tuple[Rule, tuple[str, ...]]]) -> bool:
        specificity = rule.selector.specificity
        return any(cat in own.cats and own.selector.specificity >= specificity
                   and set(own_states) - ASSUMED_STATES <= set(states) for own, own_states in restyled)

    def document(self, screen: str) -> tuple[list[Element], list[Path]]:
        document = self.root / UI / screen / "document.rml"
        parsed = parse_rml(document.read_text(encoding="utf-8"))
        return parsed.elements, [(document.parent / href).resolve() for href in parsed.links]

    def base_skins(self) -> list[Skin]:
        return [skin for skin_id in sorted(self.base) if (skin := self.skins.get(skin_id))]

    def reaching(self, elements: list[Element], screen: str, chain: list[Skin],
                 sheets: tuple[list[Path], list[Path], list[Path]], cats: set[str]) -> list[Finding]:
        """What the second list of sheets gives and the third does not restyle; the first only hides elements."""
        for element in elements:
            element.extra = {c for skin in chain for c in (skin.classes.get(screen) or {}).get(element.id or "", [])}
            if element.tag == "body":
                element.extra |= self.body_classes(chain, screen)
        below, generic, own = ([rule for path in paths for rule in self.rules(path)] for paths in sheets)
        hidden = self.hidden(elements, below + generic + own)
        generic, own = (RuleIndex([rule for rule in rules if rule.cats]) for rules in (generic, own))
        return [Finding(rule.sheet, rule.selector.text, chain[-1].id, screen, element.name())
                for element in elements if id(element) not in hidden for rule in self.leaks(element, generic, own, cats)]

    def screen(self, screen: str) -> list[Finding]:
        elements, documents = self.document(screen)
        findings = []
        for skin_id in sorted(self.looks() - self.base):
            chain = self.chain(skin_id)
            own = self.sheets_of([skin for skin in chain if skin.id not in self.base], screen)
            generic = [path for path in documents + self.sheets_of(self.base_skins(), screen) if path not in own]
            findings += self.reaching(elements, screen, chain, ([], generic, own), set(CATEGORIES))
        return findings

    def parents(self, skin_id: str) -> list[Skin]:
        return [skin for skin in self.chain(skin_id)[:-1] if skin.id not in self.base]

    def inherited(self, screen: str, skin_id: str) -> list[Finding]:
        """The same question between a skin and the skins it extends, base skins aside."""
        own = self.sheets_of([self.skins[skin_id]], screen)
        generic = [path for path in self.sheets_of(self.parents(skin_id), screen) if path not in own]
        if not any(self.rules(path) for path in generic):
            return []
        elements, documents = self.document(screen)
        below = documents + self.sheets_of(self.base_skins(), screen)
        return self.reaching(elements, screen, self.chain(skin_id), (below, generic, own), {*CATEGORIES, PLATE})

    def made_of(self, screen: str, skin_id: str) -> list[object]:
        """All that decides inherited(): the same in two trees, the same answer."""
        document = self.root / UI / screen / "document.rml"
        if not document.is_file():
            return []
        chain = self.chain(skin_id)
        paths = [*self.document(screen)[1], *self.sheets_of(self.base_skins() + chain, screen)]
        classes = [skin.classes.get(screen) for skin in chain]
        return [document.read_text(encoding="utf-8"), classes, self.body_classes(chain, screen),
                [(str(path.relative_to(self.root)), path.read_text(encoding="utf-8")) for path in paths if path.is_file()]]

    def giver(self, sheet: str, skin_id: str, screen: str) -> str:
        """The nearest skin over this one whose list of sheets has the sheet."""
        return next((skin.id for skin in reversed(self.parents(skin_id))
                     if self.root / UI / sheet in self.sheets_of([skin], screen)), skin_id)

    def look_of(self, skin_id: str, screen: str) -> str | None:
        looks = [skin.layout[screen].get("look") for skin in self.chain(skin_id) if skin.layout.get(screen)]
        return next((look for look in reversed(looks) if look), None)


def newly_inherited(audit: Audit, screens: list[str], since: str) -> tuple[list[Finding], list[str]]:
    """The findings between each skin and its parents that are new since the branch starts, and a note a skin."""
    findings, notes = [], []
    sharing = [skin for skin in sorted(audit.looks() - audit.base)
               if any(audit.sheets_of(audit.parents(skin), screen) for screen in screens)]
    base = skin_look_since.merge_base(audit.root, since) if sharing else ""
    for skin_id in sharing:
        parent = str(audit.skins[skin_id].extends)
        start = skin_look_since.start_of(audit.root, base, skin_id, parent)
        with tempfile.TemporaryDirectory() as folder:
            skin_look_since.write_tree(audit.root, start, Path(folder))
            new = compared(audit, Audit(Path(folder).resolve(), audit.base, audit.states), screens, skin_id)
        findings += new
        notes.append(f"{skin_id} inherits {len({(f.sheet, f.selector) for f in new})} new rules since {start[:9]}"
                     + ("" if start == base else f", where it starts to extend {parent}"))
    return findings, notes


def compared(audit: Audit, before: Audit, screens: list[str], skin_id: str) -> list[Finding]:
    changed = [screen for screen in screens if audit.made_of(screen, skin_id) != before.made_of(screen, skin_id)]
    new = [finding for screen in changed for finding in audit.inherited(screen, skin_id)]
    # Most of a rule's old places are on the screens it is on now; the others are read only for a rule still new.
    for screen in changed + [screen for screen in screens if screen not in changed]:
        if new and (before.root / UI / screen / "document.rml").is_file():
            sheets = before.sheets_of(before.parents(skin_id), screen)
            if any(before.root / UI / finding.sheet in sheets for finding in new):
                known = {(finding.sheet, finding.selector) for finding in before.inherited(screen, skin_id)}
                new = [finding for finding in new if (finding.sheet, finding.selector) not in known]
    return new


def read_list(path: Path) -> list[dict]:
    data = yaml.safe_load(path.read_text(encoding="utf-8")) if path.is_file() else None
    return list((data or {}).get("allow") or [])


def list_problems(entries: list[dict], root: Path, skins: set[str], where: str) -> list[str]:
    errors, seen = [], set()
    for index, entry in enumerate(entries):
        name = f"{where}: entry {index + 1}"
        if not isinstance(entry, dict) or set(entry) != {"sheet", "selector", "skins", "reason"}:
            errors.append(f"error: {name} needs exactly sheet, selector, skins and reason")
            continue
        key = (entry["sheet"], entry["selector"])
        if not (root / UI / str(entry["sheet"])).is_file():
            errors.append(f"error: {name}: no sheet ui/{entry['sheet']}")
        errors += [f"error: {name}: no skin {skin}" for skin in entry["skins"] or [] if skin not in skins]
        if not str(entry["reason"]).strip():
            errors.append(f"error: {name}: the reason is empty")
        if key in seen:
            errors.append(f"error: {name} ({key[0]} {key[1]}) is listed twice")
        seen.add(key)
    return errors


def listed(entries: list[dict], finding: Finding) -> int | None:
    for index, entry in enumerate(entries):
        if entry["sheet"] == finding.sheet and entry["selector"] in ("*", finding.selector) \
                and finding.skin in (entry["skins"] or []):
            return index
    return None


def places_of(findings: list[Finding]) -> str:
    places = sorted({f"{finding.screen} {finding.element}" for finding in findings})
    return ", ".join(places[:3]) + (f" and {len(places) - 3} more" if len(places) > 3 else "")


def failure_text(rule: tuple[str, str], findings: list[Finding], where: str) -> str:
    skins = ", ".join(sorted({finding.skin for finding in findings}))
    return "\n".join([
        f"error: skin look: ui/{rule[0]} `{rule[1]}` gives its look to elements the skins {skins} do not restyle:"
        f" {places_of(findings)}",
        f"  restyle them in each skin's sheet for the screen (ui/skins/<skin>/<screen>/style.rcss), or, if the generic"
        f" look is right there, add {{sheet: {rule[0]}, selector: \"{rule[1]}\", skins: [...], reason: <why>}} to {where}",
        f"  see {DOC}",
    ])


def inherited_text(audit: Audit, sheet: str, skin: str, findings: list[Finding], where: str) -> str:
    selectors = sorted({finding.selector for finding in findings})
    screens = sorted({finding.screen for finding in findings})
    owner = audit.giver(sheet, skin, screens[0])
    lent = sheet.split("/")[1] != owner  # another skin's sheet: a look line would take it from that one too
    shared = [screen for screen in screens if not lent and audit.look_of(owner, screen) in (None, audit.look_of(skin, screen))]
    return "\n".join([
        f"error: skin look: ui/{sheet} now also gives its look to {skin}, which gets it from {owner} and does not restyle it:"
        f" {', '.join(f'`{selector}`' for selector in selectors[:3])}"
        + (f" and {len(selectors) - 3} more" if len(selectors) > 3 else "") + f" on {places_of(findings)}",
        *(f"  {screen} needs a look line: `{screen}: {{look: {owner}}}` under layout in ui/skins/{owner}/skin.yaml and"
          f" another look in ui/skins/{skin}/skin.yaml" for screen in shared),
        "  " + ("" if lent else f"start the rules with `.layout-look-{owner}`, ") + f"restyle them in {skin}'s own sheet, or, if {skin} should have"
        f" them, add {{sheet: {sheet}, selector: ..., skins: [{skin}], reason: <why>}} to {where}",
        f"  see {DOC}",
    ])


def listed_text(rule: tuple[str, str], findings: list[Finding]) -> str:
    skins = ", ".join(sorted({finding.skin for finding in findings}))
    return f"listed: ui/{rule[0]} `{rule[1]}` ({skins}): {places_of(findings)}"


def check(root: Path, path: Path, show_all: bool, since: str = SINCE) -> int:
    base, _ = skin_coverage.read_list(root / skin_coverage.LIST)
    audit = Audit(root, base)
    entries = read_list(root / path)
    errors = list_problems(entries, root, set(audit.skins), str(path))
    if errors:
        print("\n".join(errors))
        return 1
    screens = skin_coverage.screens_of(root / UI)
    unlisted: dict[tuple[str, str], list[Finding]] = defaultdict(list)
    known: dict[tuple[str, str], list[Finding]] = defaultdict(list)
    used: set[int] = set()
    for finding in (finding for screen in screens for finding in audit.screen(screen)):
        index = listed(entries, finding)
        used |= {index} if index is not None else set()
        (unlisted if index is None else known)[(finding.sheet, finding.selector)].append(finding)
    try:
        inherited, notes = newly_inherited(audit, screens, since)
    except skin_look_since.NoHistory as error:
        print(error)
        return 1
    family: dict[tuple[str, str], list[Finding]] = defaultdict(list)
    for finding in inherited:
        index = listed(entries, finding)
        used |= {index} if index is not None else set()
        if index is None:
            family[(finding.sheet, finding.skin)].append(finding)
    lines = [failure_text(rule, found, str(path)) for rule, found in sorted(unlisted.items())]
    lines += [inherited_text(audit, *key, found, str(path)) for key, found in sorted(family.items())]
    lines += [listed_text(rule, found) for rule, found in sorted(known.items())] if show_all else []
    debt = sum(1 for entry in entries if str(entry["reason"]) == BASELINE)
    lines.append(f"skin look: {len(screens)} screens in {len(audit.looks() - set(base))} skins, "
                 f"{len(entries) - debt} rules allowed, {debt} baseline rules still to restyle")
    lines += [f"skin look: {note}" for note in notes]
    print("\n".join(lines))
    # An entry about a parent skin's sheet is only asked for while its rule is new.
    lasting = [audit.root / UI / "skins" / skin for skin in set(audit.skins) - audit.base]
    stale = [f"{entry['sheet']} {entry['selector']}" for index, entry in enumerate(entries) if index not in used
             and not any((root / UI / entry["sheet"]).is_relative_to(folder) for folder in lasting)]
    if stale:
        print(f"warning: {path}: these rules reach no element unstyled now, remove their entries: {'; '.join(stale)}")
    return 1 if unlisted or family else 0


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--list", type=Path, default=LIST)
    parser.add_argument("--since", default=SINCE, help="the branch this one starts from (%(default)s)")
    parser.add_argument("--all", action="store_true", help="print the listed findings too")
    args = parser.parse_args(argv)
    return check(args.root, args.list, args.all, args.since)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
