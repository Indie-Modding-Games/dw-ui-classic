"""Tests of what a skin newly inherits from the skins it extends (checks/skin_look.py, checks/skin_look_since.py)."""

from __future__ import annotations

import contextlib
import io
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import skin_look  # noqa: E402

UI = "packs/ui_classic/ui"
SHEET = f"{UI}/skins/parent/shop/style.rcss"
OWN = "#panel { background-color: #202020; }\n#title { color: #ffff00; }\n"
PLATE = "#stage #title { color: #2b1c00; decorator: image(gold.png); }\n"


class SkinInheritedTests(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.root = Path(self.folder.name) / "work"
        self.write("checks/skin_coverage.yaml", "base_skins: [base]\ninherit: []\n")
        self.write("skin_look.yaml", "allow: []\n")
        self.write(f"{UI}/shop/document.rml", '<rml><body id="stage"><div id="panel"><p id="title">T</p></div></body></rml>')
        self.write(f"{UI}/skins/base/skin.yaml", "id: base\n")
        self.write(SHEET, OWN + "#panel { border-color: #ffffff; }\n")
        self.write(f"{UI}/skins/child/shop/style.rcss", OWN)
        self.skin("parent", "base")
        self.git("init", "-q", "-b", "main")

    def write(self, path: str, text: str) -> None:
        (self.root / path).parent.mkdir(parents=True, exist_ok=True)
        (self.root / path).write_text(text, encoding="utf-8")

    def skin(self, skin_id: str, extends: str, look: str | None = None) -> None:
        self.write(f"{UI}/skins/{skin_id}/skin.yaml",
                   f"id: {skin_id}\nextends: {extends}\nscreens:\n  shop: {{styles: [shop/style]}}\n"
                   + (f"layout:\n  shop: {{look: {look}}}\n" if look else ""))

    def git(self, *args: str) -> str:
        return subprocess.run(["git", "-C", str(self.root), "-c", "user.name=t", "-c", "user.email=t@example.com", *args],
                              check=True, capture_output=True, text=True).stdout.strip()

    def commit(self) -> str:
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "step")
        return self.git("rev-parse", "--short=9", "HEAD")

    def check(self, since: str = "main", root: Path | None = None) -> tuple[int, str]:
        output = io.StringIO()
        with contextlib.redirect_stdout(output):
            status = skin_look.check(root or self.root, Path("skin_look.yaml"), False, since)
        return status, output.getvalue()

    def branch_from_a_family(self) -> str:
        self.skin("child", "parent")
        start = self.commit()
        self.git("checkout", "-q", "-b", "work")
        return start

    def test_what_the_merge_base_already_has_passes(self):
        start = self.branch_from_a_family()
        status, output = self.check()
        self.assertEqual(status, 0, output)
        self.assertIn(f"child inherits 0 new rules since {start}\n", output)

    def test_a_new_rule_of_the_parent_fails_naming_the_screen_that_needs_a_look_line(self):
        self.branch_from_a_family()
        self.write(SHEET, OWN + PLATE)
        self.commit()
        status, output = self.check()
        self.assertEqual(status, 1)
        self.assertIn("ui/skins/parent/shop/style.rcss now also gives its look to child, which gets it from parent and does"
                      " not restyle it: `#stage #title` on shop p#title", output)
        self.assertIn("shop needs a look line: `shop: {look: parent}` under layout in ui/skins/parent/skin.yaml", output)

    def test_a_look_line_a_skin_keeps_the_rule_in_its_own_skin(self):
        self.branch_from_a_family()
        self.write(SHEET, OWN + ".layout-look-parent " + PLATE)
        self.skin("parent", "base", "parent")
        self.skin("child", "parent", "window")
        self.assertEqual(self.check()[0], 0)

    def test_a_colour_of_its_own_does_not_cover_the_parents_plate(self):
        self.branch_from_a_family()
        self.write(SHEET, OWN + "#title { decorator: image(gold.png); }\n")
        self.write(f"{UI}/skins/child/shop/style.rcss", OWN + "#title { background-color: #101010; }\n")
        status, output = self.check()
        self.assertEqual(status, 1)
        self.assertIn("`#title` on shop p#title", output)

    def test_a_listed_rule_passes(self):
        self.branch_from_a_family()
        self.write(SHEET, OWN + PLATE)
        self.write("skin_look.yaml", "allow:\n  - {sheet: skins/parent/shop/style.rcss, selector: '#stage #title',"
                                     " skins: [child], reason: one title}\n")
        self.assertEqual(self.check()[0], 0)

    def test_a_family_that_starts_on_the_branch_is_compared_with_the_commit_that_starts_it(self):
        self.skin("child", "base")
        self.commit()
        self.git("checkout", "-q", "-b", "work")
        self.write("README.md", "a commit before it\n")
        self.commit()
        self.skin("child", "parent")
        start = self.commit()
        status, output = self.check()
        self.assertEqual(status, 0, output)
        self.assertIn(f"child inherits 0 new rules since {start}, where it starts to extend parent", output)
        self.write(SHEET, OWN + PLATE)
        self.commit()
        self.assertEqual(self.check()[0], 1)

    def test_a_family_no_commit_has_fails_saying_so(self):
        self.skin("child", "base")
        self.commit()
        self.git("checkout", "-q", "-b", "work")
        self.skin("child", "parent")
        status, output = self.check()
        self.assertEqual(status, 1)
        self.assertIn("child extends parent, but neither the merge base", output)

    def test_a_checkout_without_the_merge_base_fails_saying_so(self):
        self.branch_from_a_family()
        self.write("README.md", "one more\n")
        self.commit()
        shallow = Path(self.folder.name) / "shallow"
        self.git("clone", "-q", "--depth", "1", "--branch", "work", f"file://{self.root}", str(shallow))
        status, output = self.check("origin/main", shallow)
        self.assertEqual(status, 1)
        self.assertIn("no merge base with origin/main", output)
        self.assertIn("fetch-depth: 0", output)


if __name__ == "__main__":
    unittest.main()
