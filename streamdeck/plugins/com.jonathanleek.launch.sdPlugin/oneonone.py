"""Today's 1:1 note: one section per active customer, with its SDM.

    oneonone.py <active clients folder> <1:1 folder> [--client-note "Client Info"]

Creates `YYYY.MM.DD.md` in the 1:1 folder (the vault's naming for these),
or opens it if today's already exists. Customers are the folders under the
active clients folder, read at press time; each one's SDM comes from the
`SDM` row of its Client Info table, blank when missing. Run by a deck key as
its own process. Standard library only, like the plugin.
"""

from __future__ import annotations

import argparse
import datetime as dt
import re
import sys
from pathlib import Path

# run with -I (isolated), which drops this directory from sys.path
sys.path.insert(0, str(Path(__file__).resolve().parent))

import notes  # noqa: E402


def table_field(note: Path, name: str) -> str:
    """A row's value from a Client Info table ("| SDM | Dana | 2026-11-03 |"),
    or "" when the note or row is missing."""
    if not note.is_file():
        return ""
    m = re.search(rf"^\|\s*{re.escape(name)}\s*\|([^|\n]*)\|", note.read_text(errors="replace"), re.M | re.I)
    return m.group(1).strip() if m else ""


def body(clients: Path, client_note: str) -> str:
    lines = []
    for client in sorted((p for p in clients.iterdir() if p.is_dir()), key=lambda p: p.name.lower()):
        sdm = table_field(client / f"{client_note}.md", "SDM")
        lines += [f"## {client.name}", f"SDM: {sdm}".rstrip(), "", ""]
    lines += ["## Internal", "", ""]
    return "\n".join(lines)


def create(clients: Path, folder: Path, client_note: str, now: dt.datetime | None = None) -> Path:
    """Today's note, created if new. An existing one is left as it is
    (pressing twice opens, never clobbers)."""
    now = now or dt.datetime.now()
    path = folder / f"{now:%Y.%m.%d}.md"
    if not path.exists():
        folder.mkdir(parents=True, exist_ok=True)
        path.write_text(body(clients, client_note))
    return path


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("clients", type=Path, help="the vault's active clients folder")
    ap.add_argument("folder", type=Path, help="the vault's 1:1 folder")
    ap.add_argument("--client-note", default="Client Info")
    args = ap.parse_args(argv)
    if not args.clients.is_dir():
        print(f"no such clients folder: {args.clients}", file=sys.stderr)
        return 1
    new = not (args.folder / f"{dt.date.today():%Y.%m.%d}.md").exists()
    path = create(args.clients, args.folder, args.client_note)
    print(path)
    notes.open_in_obsidian(path, new)
    return 0


if __name__ == "__main__":
    sys.exit(main())
