#!/usr/bin/env python3
"""Generate the unified 3D brand icon set from the mono Bariisaa glyphs.

Run from the repository root:

    python tools/generate_brand3d_icons.py

Outputs:
    mobile/assets/icons/brand3d/badge/*.svg        large / tappable icons
    mobile/assets/icons/brand3d/glyph/*.svg        small icons on light surfaces
    mobile/assets/icons/brand3d/glyph_light/*.svg  small icons on dark surfaces
    mobile/assets/icons/brand3d/parts/*.svg        decomposed 3D layers used by
                                                   the tap split/rejoin motion

All variants share the Bariisaa 3D language used by the bottom navigation and
the primary buttons:

    face      #FFC53D sunny gold      (badge tile)
    edge      #D99A00 deep gold       (3D bottom edge)
    glyph     #1F2A4A navy            (detail on the gold tile)
    glyph edge #D99A00 deep gold      (3D edge under the bare glyph)
    light face #FFF7E6 cream          (bare glyph on dark backgrounds)

The script also rewrites the `assets`, `glyphAssets`, `glyphLightAssets` and
the matching `badgeLayers`, `glyphLayers`, `glyphLightLayers` maps in
`lib/shared/icons/app_icons.dart` and `kid_icons.dart`, so both classes point
at the new set and the tap animation can move the real 3D parts. Re-running is
safe: the mono source files are only read, never modified.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MOBILE = ROOT / "mobile"
ICONS = MOBILE / "assets" / "icons"
MONO_DIR = ICONS / "bariisaa"
OUT_DIR = ICONS / "brand3d"
BADGE_DIR = OUT_DIR / "badge"
GLYPH_DIR = OUT_DIR / "glyph"
GLYPH_LIGHT_DIR = OUT_DIR / "glyph_light"
PARTS_DIR = OUT_DIR / "parts"
APP_ICONS = MOBILE / "lib" / "shared" / "icons" / "app_icons.dart"
KID_ICONS = MOBILE / "lib" / "shared" / "icons" / "kid_icons.dart"

GOLD = "#FFC53D"
GOLD_LIGHT = "#FFE08A"
GOLD_DEEP = "#D99A00"
GOLD_MID = "#F2B01E"
NAVY = "#1F2A4A"
CREAM = "#FFF7E6"

SVG_HEADER = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none">'


def inner_markup(text: str) -> str:
    """Return everything between the outer <svg> tags."""
    match = re.search(r"<svg[^>]*>(.*)</svg>", text, re.S)
    if not match:
        raise ValueError("SVG without an <svg> root")
    return match.group(1).strip()


def recolor(markup: str, color: str) -> str:
    """Swap the mono `currentColor` paints for one brand colour."""
    return markup.replace("currentColor", color)


SHAPE_TAG = re.compile(r"<(?:path|rect|circle|ellipse|line|polyline|polygon)\b[^>]*?/>")


def normalize_markup(markup: str) -> str:
    """Make stroke-only shapes explicitly unfilled.

    Some hand-authored glyphs (forward/replay/pin/password) use `stroke` with
    no `fill`; per the SVG spec that defaults to a black fill, which turns the
    glyph into a dark blob. The mono set hides this behind a colour filter, but
    the full-colour 3D set needs the explicit `fill="none"`.
    """

    def fix(match: re.Match[str]) -> str:
        tag = match.group(0)
        if "stroke=" in tag and "fill=" not in tag:
            return f'{tag[:-2]} fill="none"/>'
        return tag

    return SHAPE_TAG.sub(fix, markup)


BADGE_FACE_GRADIENT = (
    "<defs>"
    '<linearGradient id="bariisaaFace" x1="0" y1="0" x2="0" y2="1">'
    f'<stop offset="0" stop-color="{GOLD_LIGHT}"/>'
    f'<stop offset="0.55" stop-color="{GOLD}"/>'
    f'<stop offset="1" stop-color="{GOLD_MID}"/>'
    "</linearGradient>"
    "</defs>"
)

# Layer 0: contact shadow plus the extruded bottom edge.
BADGE_EDGE_PART = (
    f'<ellipse cx="12" cy="22" rx="8" ry="1.4" fill="{NAVY}" opacity=".12"/>'
    f'<rect x="1.5" y="3.1" width="21" height="20" rx="6.2" fill="{GOLD_DEEP}"/>'
)

# Layer 1: the raised gold face, its rim and the glossy sheen.
BADGE_FACE_PART = (
    f"{BADGE_FACE_GRADIENT}"
    '<rect x="1.5" y="1.5" width="21" height="20" rx="6.2" fill="url(#bariisaaFace)"/>'
    f'<rect x="1.5" y="1.5" width="21" height="20" rx="6.2" fill="none" '
    f'stroke="{GOLD_DEEP}" stroke-width="0.8"/>'
    '<rect x="3.4" y="2.9" width="17.2" height="5" rx="2.8" '
    'fill="#FFFFFF" fill-opacity=".22"/>'
)

# Layer 2: the navy detail glyph, already scaled for the badge face.
BADGE_GLYPH_TRANSFORM = 'transform="translate(12 11.5) scale(0.62) translate(-12 -12)"'

GLYPH_TRANSFORM = 'transform="translate(12 12) scale(0.92) translate(-12 -12)"'


def badge_edge_svg() -> str:
    return f"{SVG_HEADER}{BADGE_EDGE_PART}</svg>"


def badge_face_svg() -> str:
    return f"{SVG_HEADER}{BADGE_FACE_PART}</svg>"


def badge_glyph_svg(markup: str) -> str:
    return (
        f"{SVG_HEADER}"
        f"<g {BADGE_GLYPH_TRANSFORM}>{recolor(markup, NAVY)}</g>"
        "</svg>"
    )


def badge_svg(markup: str) -> str:
    """A sunny-gold 3D squircle with a navy glyph, for icons >= 32 px."""
    return (
        f"{SVG_HEADER}"
        f"{BADGE_EDGE_PART}"
        f"{BADGE_FACE_PART}"
        f"<g {BADGE_GLYPH_TRANSFORM}>{recolor(markup, NAVY)}</g>"
        "</svg>"
    )


def glyph_edge_svg(markup: str) -> str:
    return (
        f"{SVG_HEADER}"
        f'<g {GLYPH_TRANSFORM}>'
        f'<g transform="translate(0 1.15)">{recolor(markup, GOLD_DEEP)}</g>'
        "</g>"
        "</svg>"
    )


def glyph_face_svg(markup: str, face: str = NAVY) -> str:
    return f"{SVG_HEADER}<g {GLYPH_TRANSFORM}>{recolor(markup, face)}</g></svg>"


def glyph_svg(markup: str, face: str = NAVY) -> str:
    """A bare 3D glyph (coloured face + deep-gold edge) for inline sizes."""
    return (
        f"{SVG_HEADER}"
        f'<g {GLYPH_TRANSFORM}>'
        # Extruded bottom edge behind the face.
        f'<g transform="translate(0 1.15)">{recolor(markup, GOLD_DEEP)}</g>'
        f"{recolor(markup, face)}"
        "</g>"
        "</svg>"
    )


def read_entries() -> list[tuple[str, str, str]]:
    """Read codepoint -> canonical file + icon name from app_icons.dart."""
    text = APP_ICONS.read_text(encoding="utf-8")
    pattern = re.compile(
        r"0x([0-9a-fA-F]+): const IconAsset\(\s*'"
        r"assets/icons/(?:bariisaa|brand3d/badge)/([^']+)'\s*,\s*'([^']+)'\s*\)"
    )
    entries = pattern.findall(text)
    if not entries:
        raise SystemExit("Could not read the asset map from app_icons.dart")
    return entries


def dart_map(name: str, prefix: str, entries: list[tuple[str, str, str]]) -> str:
    lines = [f"  static final Map<int, IconAsset> {name} = {{"]
    for codepoint, filename, icon_name in entries:
        lines.append(
            f"    0x{codepoint}: const IconAsset("
            f"'{prefix}/{filename}', '{icon_name}'),"
        )
    lines.append("  };")
    return "\n".join(lines)


def dart_layer_map(
    name: str,
    entries: list[tuple[str, str, str]],
    face_part: str,
    with_glyph: bool,
) -> str:
    lines = [f"  static final Map<int, IconLayers> {name} = {{"]
    for codepoint, filename, _icon_name in entries:
        stem = filename[:-4]
        if with_glyph:
            value = (
                f"IconLayers("
                f"base: brandPart('{stem}', 'badge_edge'), "
                f"face: brandPart('{stem}', '{face_part}'), "
                f"glyph: brandPart('{stem}', 'badge_glyph'))"
            )
        else:
            value = (
                f"IconLayers("
                f"base: brandPart('{stem}', 'glyph_edge'), "
                f"face: brandPart('{stem}', '{face_part}'))"
            )
        lines.append(f"    0x{codepoint}: {value},")
    lines.append("  };")
    return "\n".join(lines)


def rewrite_maps(path: Path, entries: list[tuple[str, str, str]]) -> None:
    text = path.read_text(encoding="utf-8")
    block = (
        dart_map("assets", "assets/icons/brand3d/badge", entries)
        + "\n\n"
        + "  /// Compact bare 3D glyphs used for inline icons smaller than 32 px.\n"
        + dart_map("glyphAssets", "assets/icons/brand3d/glyph", entries)
        + "\n\n"
        + "  /// Cream-face glyphs for inline icons on dark or photo backgrounds.\n"
        + dart_map("glyphLightAssets", "assets/icons/brand3d/glyph_light", entries)
        + "\n\n"
        + "  /// Decomposed badge (edge / face / glyph) for the tap split motion.\n"
        + dart_layer_map("badgeLayers", entries, "badge_face", True)
        + "\n\n"
        + "  /// Decomposed inline glyph (edge / face) for the tap split motion.\n"
        + dart_layer_map("glyphLayers", entries, "glyph_face", False)
        + "\n\n"
        + "  /// Decomposed cream glyph (edge / face) for dark backgrounds.\n"
        + dart_layer_map("glyphLightLayers", entries, "glyph_light_face", False)
    )

    start_marker = "  static final Map<int, IconAsset> assets = {"
    start = text.find(start_marker)
    if start < 0:
        raise SystemExit(f"Could not find the assets map in {path}")
    class_end_marker = "\n}\n\nclass"
    class_end = text.find(class_end_marker, start)
    if class_end < 0:
        raise SystemExit(f"Could not find the end of the icon class in {path}")
    last_map_end = text.rfind("\n  };", start, class_end)
    if last_map_end < 0:
        raise SystemExit(f"Could not find the end of the asset maps in {path}")
    last_map_end += len("\n  };")

    path.write_text(
        text[:start] + block + text[last_map_end:], encoding="utf-8"
    )


def main() -> None:
    sources = sorted(MONO_DIR.glob("*.svg"))
    if not sources:
        raise SystemExit(f"No mono SVGs found in {MONO_DIR}")

    BADGE_DIR.mkdir(parents=True, exist_ok=True)
    GLYPH_DIR.mkdir(parents=True, exist_ok=True)
    GLYPH_LIGHT_DIR.mkdir(parents=True, exist_ok=True)
    PARTS_DIR.mkdir(parents=True, exist_ok=True)
    for old in (
        list(BADGE_DIR.glob("*.svg"))
        + list(GLYPH_DIR.glob("*.svg"))
        + list(GLYPH_LIGHT_DIR.glob("*.svg"))
        + list(PARTS_DIR.glob("*.svg"))
    ):
        old.unlink()

    largest = 0
    for source in sources:
        markup = normalize_markup(inner_markup(source.read_text(encoding="utf-8")))
        badge = badge_svg(markup)
        glyph = glyph_svg(markup)
        glyph_light = glyph_svg(markup, CREAM)
        (BADGE_DIR / source.name).write_text(badge, encoding="utf-8")
        (GLYPH_DIR / source.name).write_text(glyph, encoding="utf-8")
        (GLYPH_LIGHT_DIR / source.name).write_text(glyph_light, encoding="utf-8")

        stem = source.stem
        parts = {
            "badge_edge": badge_edge_svg(),
            "badge_face": badge_face_svg(),
            "badge_glyph": badge_glyph_svg(markup),
            "glyph_edge": glyph_edge_svg(markup),
            "glyph_face": glyph_face_svg(markup, NAVY),
            "glyph_light_face": glyph_face_svg(markup, CREAM),
        }
        for part, svg in parts.items():
            (PARTS_DIR / f"{stem}__{part}.svg").write_text(svg, encoding="utf-8")
            largest = max(largest, len(svg))
        largest = max(largest, len(badge), len(glyph), len(glyph_light))

    entries = read_entries()
    rewrite_maps(APP_ICONS, entries)
    rewrite_maps(KID_ICONS, entries)

    print(f"source icons: {len(sources)}")
    print(f"badge SVGs:   {len(list(BADGE_DIR.glob('*.svg')))}")
    print(f"glyph SVGs:   {len(list(GLYPH_DIR.glob('*.svg')))}")
    print(f"light SVGs:   {len(list(GLYPH_LIGHT_DIR.glob('*.svg')))}")
    print(f"part SVGs:    {len(list(PARTS_DIR.glob('*.svg')))}")
    print(f"map entries:  {len(entries)}")
    print(f"largest SVG:  {largest} bytes")


if __name__ == "__main__":
    main()
