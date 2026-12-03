#!/usr/bin/env python3
"""Migrate Material `Icons.*` usages to the Bariisaa SVG icon widgets.

Dry run by default:

    python tools/migrate_icons.py

Apply:

    python tools/migrate_icons.py --write

Force one style:

    python tools/migrate_icons.py --write --style kids
    python tools/migrate_icons.py --write --style mono

The script preserves CRLF/LF line endings, adds the right import, converts
`Icon(Icons.x)` to `AppIcon(AppIcons.x)` / `KidIcon(KidIcons.x)`, then reports
remaining `Icons.` / `IconData` / variable-icon spots that need a human.
"""
from __future__ import annotations

import argparse
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LIB = ROOT / "mobile" / "lib"
ICONS_DIR = LIB / "shared" / "icons"

APP_IMPORT = "import 'package:naik_mobile/shared/icons/app_icons.dart';"
KID_IMPORT = "import 'package:naik_mobile/shared/icons/kid_icons.dart';"

KIDS_PATHS = (
    "features/discovery/",
    "features/books/",
    "features/storytelling/",
    "features/music/",
    "features/favorites/",
    "features/media/",
    "shared/widgets/shared_widgets.dart",
)

ICON_CALL = re.compile(r"Icon\(\s*Icons\.([A-Za-z0-9_]+)")
ICONS_REF = re.compile(r"(?<![A-Za-z0-9_])Icons\.([A-Za-z0-9_]+)")
IMPORT_LINE = re.compile(r"^import .*;$", re.MULTILINE)


def style_for(path: Path, forced: str | None) -> str:
    if forced:
        return forced
    rel = str(path.relative_to(LIB)).replace("\\", "/")
    return "kids" if any(rel.startswith(p) or rel == p for p in KIDS_PATHS) else "mono"


def add_import(text: str, style: str) -> str:
    imports = APP_IMPORT if style == "mono" else KID_IMPORT
    if imports in text:
        return text
    matches = list(IMPORT_LINE.finditer(text))
    if not matches:
        return imports + "\n" + text
    index = matches[-1].end()
    return text[:index] + "\n" + imports + text[index:]


def migrate(path: Path, style: str, write: bool) -> tuple[int, int]:
    raw = path.open("r", encoding="utf-8", newline="").read()
    if "Icons." not in raw:
        return 0, 0

    prefix = "App" if style == "mono" else "Kid"
    calls = 0

    def replace_call(match: re.Match[str]) -> str:
        nonlocal calls
        calls += 1
        return f"{prefix}Icon({prefix}Icons.{match.group(1)}"

    updated = ICON_CALL.sub(replace_call, raw)
    updated = ICONS_REF.sub(lambda m: f"{prefix}Icons.{m.group(1)}", updated)
    if updated != raw:
        updated = add_import(updated, style)
        if write:
            path.open("w", encoding="utf-8", newline="").write(updated)

    return calls, len(ICONS_REF.findall(updated))


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--style", choices=["mono", "kids"])
    parser.add_argument("--path", default=str(LIB))
    args = parser.parse_args()

    root = Path(args.path)
    files = sorted(p for p in root.rglob("*.dart") if ICONS_DIR not in p.parents)
    total_calls = 0
    changed = 0
    manual: list[str] = []

    for path in files:
        style = style_for(path, args.style)
        calls, remaining = migrate(path, style, args.write)
        if calls:
            total_calls += calls
            changed += 1
        if remaining:
            manual.append(f"{path.relative_to(LIB)}: {remaining} Icons.* left")

    print(f"{'WROTE' if args.write else 'DRY RUN'}: {changed} files, {total_calls} Icon(...) calls")
    for item in manual:
        print("  manual:", item)

    # Variables typed as IconData / Icon(...) with a variable need a human.
    for path in files:
        text = path.open("r", encoding="utf-8", newline="").read()
        if "IconData" in text:
            print(f"  check IconData: {path.relative_to(LIB)}")


if __name__ == "__main__":
    main()
