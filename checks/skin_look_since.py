"""The sheets as they were where a branch starts, for the skin look check (checks/skin_look.py): the merge base with
the main branch, or, for a skin whose parent is newer than that, the commit of the branch that gave it that parent.
"""

from __future__ import annotations

import io
import subprocess
import tarfile
from pathlib import Path

import yaml

SKINS = "packs/ui_classic/ui/skins"
READ = (".rcss", ".rml", ".yaml")


class NoHistory(Exception):
    pass


def git(root: Path, *args: str) -> bytes:
    done = subprocess.run(["git", "-C", str(root), *args], capture_output=True, check=False)
    if done.returncode != 0:
        raise NoHistory(done.stderr.decode(errors="replace").strip() or f"git {args[0]} found nothing")
    return done.stdout


def merge_base(root: Path, since: str) -> str:
    try:
        return git(root, "merge-base", since, "HEAD").decode().strip()
    except (NoHistory, OSError) as error:
        raise NoHistory(f"error: skin look: no merge base with {since}, so what a skin newly inherits cannot be told"
                        f" ({error}).\n  Fetch the whole history (git fetch --unshallow origin; fetch-depth: 0 in"
                        f" actions/checkout), or name another start with --since") from error


def parent_at(root: Path, commit: str, skin: str) -> str | None:
    try:
        data = yaml.safe_load(git(root, "show", f"{commit}:./{SKINS}/{skin}/skin.yaml"))
    except NoHistory:
        return None
    return (data or {}).get("extends")


def start_of(root: Path, base: str, skin: str, parent: str) -> str:
    """The commit to compare the skin with: the merge base, or the first one after it that gives it this parent."""
    if parent_at(root, base, skin) == parent:
        return base
    commits = git(root, "log", "--reverse", "--topo-order", "--format=%H", f"{base}..HEAD", "--",
                  f"{SKINS}/{skin}/skin.yaml").decode().split()
    for commit in commits:
        if parent_at(root, commit, skin) == parent:
            return commit
    raise NoHistory(f"error: skin look: {skin} extends {parent}, but neither the merge base {base[:9]} nor a commit"
                    f" after it says so, so what {skin} newly inherits cannot be told.\n  Commit"
                    f" {SKINS}/{skin}/skin.yaml, or fetch the whole history (fetch-depth: 0 in actions/checkout)")


def write_tree(root: Path, commit: str, folder: Path) -> None:
    """Writes what the check reads of the commit's packs into the folder."""
    with tarfile.open(fileobj=io.BytesIO(git(root, "archive", commit, "packs/ui_classic"))) as archive:
        archive.extractall(folder, [entry for entry in archive if entry.isfile() and entry.name.endswith(READ)],
                           filter="data")
