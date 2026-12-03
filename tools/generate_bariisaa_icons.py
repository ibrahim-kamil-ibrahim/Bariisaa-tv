#!/usr/bin/env python3
"""Generate the Bariisaa icon set (mono + kids SVG) from Flutter's Material font.

Run from the repository root:

    python tools/generate_bariisaa_icons.py

Outputs:
    mobile/assets/icons/bariisaa/*.svg
    mobile/assets/icons/kids/*.svg
    tools/icon_manifest.json

The manifest is the source of truth for lib/shared/icons/app_icons.dart and
kid_icons.dart. Re-run this script after adding a name to the icon list.
"""
from __future__ import annotations

import json
import os
import re
import shutil
from pathlib import Path

from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parent.parent
MOBILE = ROOT / "mobile"
LIB = MOBILE / "lib"
def _flutter_root() -> Path:
    env = os.environ.get("FLUTTER_ROOT")
    if env:
        return Path(env)
    exe = shutil.which("flutter")
    if exe:
        return Path(exe).resolve().parent.parent
    return Path("C:/flutter")


FLUTTER_ROOT = _flutter_root()
ICONS_DART = FLUTTER_ROOT / "packages/flutter/lib/src/material/icons.dart"
FONT = FLUTTER_ROOT / "bin/cache/artifacts/material_fonts/materialicons-regular.otf"

MONO_DIR = MOBILE / "assets" / "icons" / "bariisaa"
KIDS_DIR = MOBILE / "assets" / "icons" / "kids"
MANIFEST = ROOT / "tools" / "icon_manifest.json"
NAMES_FILE = ROOT / "tools" / "icon_names.txt"

# badge, dark ring/shadow, glyph
PALETTE = {
    "yellow": ("#FFC53D", "#D99A00", "#1F2A4A"),
    "blue": ("#2196F3", "#1769B5", "#FFFFFF"),
    # Darkened from #4FD1A5 so white glyphs reach >= 3:1 contrast.
    "mint": ("#2FA67D", "#1F7F5E", "#FFFFFF"),
    "red": ("#FF6B6B", "#D94B4B", "#FFFFFF"),
    "purple": ("#8A6BD0", "#6A4FB3", "#FFFFFF"),
    "amber": ("#FFB74D", "#E08A1E", "#1F2A4A"),
}

YELLOW = {
    "home_rounded", "book", "auto_stories", "auto_stories_rounded",
    "menu_book_rounded", "folder_open_rounded", "pin_rounded",
    "bookmark_add_rounded", "bookmark_border_rounded",
    "bookmark_outline_rounded", "bookmark_rounded", "star", "star_border",
    "star_border_rounded", "star_outline", "star_rounded", "text_fields",
}
BLUE = {
    "access_time_rounded", "add_rounded", "alternate_email_rounded",
    "arrow_back", "arrow_back_ios_new", "arrow_back_rounded",
    "arrow_downward_rounded", "arrow_forward_ios", "arrow_forward_ios_rounded",
    "arrow_forward_rounded", "chat_bubble_outline", "check", "chevron_right",
    "chevron_right_rounded", "circle", "close", "close_rounded",
    "devices_rounded", "download_done_rounded", "download_outlined",
    "download_rounded", "expand_more_rounded", "explore_rounded",
    "fullscreen_exit_rounded", "fullscreen_rounded", "grid_view_rounded", "help_outline_rounded",
    "headphones", "headphones_rounded", "history", "history_rounded",
    "info_outline_rounded", "keyboard_arrow_down",
    "keyboard_arrow_down_rounded", "login_rounded",
    "logout_rounded", "mail_outline_rounded",
    "more_horiz_rounded", "open_in_new", "open_in_new_rounded", "pause_rounded",
    "play_arrow_rounded", "play_circle_fill_rounded",
    "play_circle_outline_rounded", "refresh", "refresh_rounded",
    "replay_10_rounded", "replay_rounded", "schedule_rounded", "search",
    "search_rounded", "send_rounded", "settings_rounded", "share_rounded",
    "skip_next_rounded", "skip_previous_rounded", "sms_outlined",
    "smile_rounded", "video_library_rounded", "volume_off_rounded",
    "volume_up_rounded",
}
MINT = {
    "account_balance_wallet_rounded", "check_circle_rounded",
    "check_rounded", "done_all", "face_outlined", "face_retouching_natural",
    "face_retouching_natural_rounded", "person_add_rounded",
    "person_outline_rounded", "person_rounded", "task_alt_rounded",
    "language_rounded", "medical_services_rounded",
}
RED = {
    "cloud_off_rounded", "delete", "delete_outline",
    "delete_outline_rounded", "delete_sweep", "error_outline",
    "error_outline_rounded", "favorite_border_rounded", "favorite_rounded",
    "notifications_rounded", "picture_as_pdf_rounded", "wifi_off_rounded",
    "redeem_rounded",
}
PURPLE = {
    "auto_awesome_rounded", "bedtime_rounded", "badge_rounded",
    "diamond_rounded", "lock_open_rounded", "lock_outline_rounded",
    "lock_person_rounded", "lock_rounded", "password_rounded",
    "remove_red_eye_rounded", "shield_outlined", "shield_rounded",
    "verified_rounded", "verified_user_rounded", "visibility_off_rounded",
    "visibility_rounded", "workspace_premium_rounded",
}
AMBER = {
    "camera_alt", "camera_alt_rounded", "edit_rounded", "local_offer_rounded",
    "music_note", "music_note_rounded", "photo_camera_rounded",
    "photo_library_rounded", "receipt_long_rounded", "speed_rounded",
    "tune_rounded",
}


def category(name: str) -> str:
    if name in YELLOW:
        return "yellow"
    if name in BLUE:
        return "blue"
    if name in MINT:
        return "mint"
    if name in RED:
        return "red"
    if name in PURPLE:
        return "purple"
    if name in AMBER:
        return "amber"
    # Family fallbacks for variants added later.
    if any(k in name for k in ("lock", "shield", "verified", "visibility", "eye")):
        return "purple"
    if any(k in name for k in ("heart", "favorite", "delete", "error", "bell")):
        return "red"
    if any(k in name for k in ("star", "book", "bookmark", "folder", "home")):
        return "yellow"
    if any(k in name for k in ("face", "person", "check", "task_alt")):
        return "mint"
    if any(k in name for k in ("camera", "photo", "edit", "music", "tag")):
        return "amber"
    return "blue"


def used_names() -> list[str]:
    # The explicit list is the stable source after migration (the app no longer
    # references Icons.*). Add new names there and re-run the generator.
    names = set()
    if NAMES_FILE.exists():
        names.update(
            line.strip()
            for line in NAMES_FILE.read_text(encoding="utf-8").splitlines()
            if line.strip() and not line.startswith("#")
        )
    pattern = re.compile(
        r"(?<![A-Za-z0-9_])(?:Icons|AppIcons|KidIcons)\.([A-Za-z0-9_]+)"
    )
    for path in LIB.rglob("*.dart"):
        if "shared/icons" in str(path).replace("\\", "/"):
            continue
        text = path.read_text(encoding="utf-8", errors="ignore")
        names.update(pattern.findall(text))
    if not names:
        raise SystemExit("No icon names found; populate tools/icon_names.txt")
    # Static members of the generated classes are not icon names.
    names.difference_update({"assets", "byName", "all"})
    return sorted(names)


def codepoints() -> dict[str, int]:
    text = ICONS_DART.read_text(encoding="utf-8")
    result = {}
    for match in re.finditer(
        r"static const IconData ([A-Za-z0-9_]+)\s*=\s*IconData\(\s*0x([0-9a-fA-F]+)",
        text,
    ):
        result[match.group(1)] = int(match.group(2), 16)
    return result


def glyph_path(font: TTFont, code: int) -> str | None:
    cmap = font.getBestCmap()
    glyph_name = cmap.get(code)
    if glyph_name is None:
        return None
    glyph_set = font.getGlyphSet()
    glyph = glyph_set[glyph_name]

    bounds_pen = BoundsPen(glyph_set)
    glyph.draw(bounds_pen)
    if bounds_pen.bounds is None:
        return None

    # Flutter's Material font: 512 units per em, baseline at y=0.
    scale = 24.0 / font["head"].unitsPerEm
    output = SVGPathPen(glyph_set, ntos=lambda value: f"{value:.1f}")
    glyph.draw(TransformPen(output, (scale, 0, 0, -scale, 0, 24)))
    return output.getCommands()


def mono_svg(path: str) -> str:
    # A small stroke over the filled silhouette makes the set feel chunkier and
    # keeps the outline style consistent at 24 px.
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="none">'
        f'<path d="{path}" fill="currentColor" fill-rule="evenodd" '
        'stroke="currentColor" stroke-width="0.35" stroke-linejoin="round" '
        'stroke-linecap="round"/>'
        "</svg>"
    )


CUSTOM = {
    "forward_10_rounded",
    "forward_30_rounded",
    "replay_10_rounded",
    "pin_rounded",
    "password_rounded",
}


def _digit(number: str, x: float, color: str) -> str:
    if number == "1":
        return (
            f'<path d="M{x + 0.9} 8.8v6" stroke="{color}" '
            'stroke-width="1.2" stroke-linecap="round"/>'
        )
    if number == "0":
        return (
            f'<rect x="{x}" y="8.5" width="3.4" height="6.8" rx="1.3" '
            f'stroke="{color}" stroke-width="1.2"/>'
        )
    # 3
    return (
        f'<path d="M{x} 9h2.5a1.6 1.6 0 0 1 0 3.2h-1.5'
        f'a1.6 1.6 0 0 1 0 3.2H{x + 2.8}" stroke="{color}" '
        'stroke-width="1.2" stroke-linecap="round"/>'
    )


def _custom_inner(name: str, color: str) -> str:
    if name in ("forward_10_rounded", "forward_30_rounded", "replay_10_rounded"):
        number = "30" if "30" in name else "10"
        if name.startswith("replay"):
            arrow = (
                f'<path d="M20 12a8 8 0 1 1-3-6.2" stroke="{color}" '
                'stroke-width="1.8" stroke-linecap="round"/>'
                f'<path d="M20.4 7.4v4.4H16" stroke="{color}" '
                'stroke-width="1.8" stroke-linecap="round" '
                'stroke-linejoin="round"/>'
            )
        else:
            arrow = (
                f'<path d="M4 12a8 8 0 1 0 3-6.2" stroke="{color}" '
                'stroke-width="1.8" stroke-linecap="round"/>'
                f'<path d="M3.6 7.4v4.4H8" stroke="{color}" '
                'stroke-width="1.8" stroke-linecap="round" '
                'stroke-linejoin="round"/>'
            )
        if number == "10":
            digits = _digit("1", 9.0, color) + _digit("0", 11.4, color)
        else:
            digits = _digit("3", 8.5, color) + _digit("0", 12.4, color)
        return arrow + digits

    if name == "pin_rounded":
        return (
            f'<rect x="4.5" y="4.5" width="15" height="15" rx="4" '
            f'stroke="{color}" stroke-width="1.8"/>'
            f'<circle cx="8.8" cy="12" r="1.15" fill="{color}"/>'
            f'<circle cx="12" cy="12" r="1.15" fill="{color}"/>'
            f'<circle cx="15.2" cy="12" r="1.15" fill="{color}"/>'
        )

    # password_rounded: rounded card with three asterisks.
    marks = []
    for cx in (8.6, 12.0, 15.4):
        marks.append(
            f'<path d="M{cx - 1} 11l2 2m0-2l-2 2" stroke="{color}" '
            'stroke-width="1.2" stroke-linecap="round"/>'
        )
    return (
        f'<rect x="4.5" y="4.5" width="15" height="15" rx="4" '
        f'stroke="{color}" stroke-width="1.8"/>' + "".join(marks)
    )


def custom_mono(name: str) -> str:
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="none">'
        f"{_custom_inner(name, 'currentColor')}"
        "</svg>"
    )


def custom_kids(name: str, tone: str) -> str:
    badge, dark, glyph = PALETTE[tone]
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="none">'
        f'<circle cx="12" cy="13" r="11.2" fill="{dark}" opacity=".18"/>'
        f'<circle cx="12" cy="12" r="11.2" fill="{badge}" stroke="{dark}" '
        'stroke-width="1.2"/>'
        '<ellipse cx="9.2" cy="6.9" rx="5.1" ry="2.4" fill="#FFFFFF" '
        'fill-opacity=".28"/>'
        '<g transform="translate(12 12) scale(0.68) translate(-12 -12)">'
        f"{_custom_inner(name, glyph)}"
        "</g>"
        "</svg>"
    )


def kids_svg(path: str, tone: str) -> str:
    badge, dark, glyph = PALETTE[tone]
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="none">'
        f'<circle cx="12" cy="13" r="11.2" fill="{dark}" opacity=".18"/>'
        f'<circle cx="12" cy="12" r="11.2" fill="{badge}" stroke="{dark}" '
        'stroke-width="1.2"/>'
        '<ellipse cx="9.2" cy="6.9" rx="5.1" ry="2.4" fill="#FFFFFF" '
        'fill-opacity=".28"/>'
        '<g transform="translate(0 0.8)" opacity=".22">'
        f'<path d="{path}" fill="{dark}" fill-rule="evenodd"/>'
        "</g>"
        '<g transform="translate(12 12) scale(0.68) translate(-12 -12)">'
        f'<path d="{path}" fill="{glyph}" fill-rule="evenodd"/>'
        "</g>"
        "</svg>"
    )


def main() -> None:
    names = used_names()
    codes = codepoints()
    missing = [name for name in names if name not in codes]
    if missing:
        raise SystemExit(f"Missing codepoints: {missing}")

    font = TTFont(FONT)
    paths: dict[int, str] = {}
    for name in names:
        code = codes[name]
        if code not in paths:
            path = glyph_path(font, code)
            if path is None:
                raise SystemExit(f"No glyph for {name} (0x{code:x})")
            paths[code] = path

    MONO_DIR.mkdir(parents=True, exist_ok=True)
    KIDS_DIR.mkdir(parents=True, exist_ok=True)
    for old in list(MONO_DIR.glob("*.svg")) + list(KIDS_DIR.glob("*.svg")):
        old.unlink()

    # Canonical file name per codepoint: shortest name wins.
    canonical: dict[int, str] = {}
    for name in sorted(names, key=lambda value: (len(value), value)):
        canonical.setdefault(codes[name], name)

    manifest: dict[str, dict[str, str]] = {}
    mono_files: dict[int, str] = {}
    kids_files: dict[tuple[int, str], str] = {}

    for name in names:
        code = codes[name]
        base = canonical[code]
        if code not in mono_files:
            mono_name = f"{base}.svg"
            svg = custom_mono(name) if name in CUSTOM else mono_svg(paths[code])
            (MONO_DIR / mono_name).write_text(svg, encoding="utf-8")
            mono_files[code] = f"assets/icons/bariisaa/{mono_name}"

        tone = category(name)
        key = (code, tone)
        if key not in kids_files:
            suffix = "" if tone == "blue" else f"_{tone}"
            kids_name = f"{base}{suffix}.svg"
            svg = custom_kids(name, tone) if name in CUSTOM else kids_svg(paths[code], tone)
            (KIDS_DIR / kids_name).write_text(svg, encoding="utf-8")
            kids_files[key] = f"assets/icons/kids/{kids_name}"

        manifest[name] = {
            "mono": mono_files[code],
            "kids": kids_files[key],
            "codepoint": f"0x{code:x}",
            "tone": tone,
        }

    MANIFEST.write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )

    sizes = [
        (path.stat().st_size, path.name)
        for path in list(MONO_DIR.glob("*.svg")) + list(KIDS_DIR.glob("*.svg"))
    ]
    too_big = [item for item in sizes if item[0] > 3072]
    print(f"names: {len(names)}")
    print(f"mono files: {len(mono_files)}")
    print(f"kids files: {len(kids_files)}")
    print(f"largest: {max(sizes)}")
    if too_big:
        raise SystemExit(f"SVGs over 3 KB: {too_big[:10]}")


if __name__ == "__main__":
    main()
