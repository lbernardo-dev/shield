#!/usr/bin/env python3
"""Generate MaskID's text-free illustrated App Store header (3840x1646).

Matches the illustrated header family used across RomeroDev Studio apps:
- Full 21:9 canvas (3840x1646) with deep brand backdrop and subtle wing motifs
- Zero text so a single image works across es-ES, en-US, and any future locale
- Every key element stays inside Apple's centered 1646x661 safe zone
  (x: 1097..2743, y: 492..1153)

Usage:
  python3 scripts/render_header_illustrated.py [output.png] [--review-dir DIR]
"""
from __future__ import annotations

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

W, H, CX, CY = 3840, 1646, 1920, 823
INK = "#060d24"
WHITE = "#f5fbff"
TEAL_DARK = "#0a6f82"
TEAL = "#12b8cc"
CYAN = "#41e2f2"
GREEN = "#22c584"
VIOLET = "#6338f7"
CORAL = "#ff859d"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"


def shield_tile(x: float, y: float, col: str, op: float) -> str:
    return (
        f'<g transform="translate({x:.0f} {y:.0f})" opacity="{op:.3f}">'
        f'<path d="M0-22L18-14V2C18 13 9 20 0 24C-9 20-18 13-18 2V-14Z" fill="{col}"/>'
        f'<path d="M0-16L12-10.5V1.5C12 9 6 14 0 17C-6 14-12 9-12 1.5V-10.5Z" '
        f'fill="none" stroke="#020c14" stroke-opacity=".35" stroke-width="2.6"/>'
        f"</g>"
    )


def build_background_tiles() -> str:
    """Repeating shield motif: redaction columns on the left, verified wave on the right."""
    parts: list[str] = []
    step = 62
    cols, rows = W // step + 2, H // step + 2
    base = 20
    bars = [3, 5, 4, 7, 6, 9, 8, 11, 13]
    wave = [2, 4, 3, 5, 7, 6, 9, 10, 12, 14]

    def highlight(c: int, r: int) -> tuple[str, float] | None:
        h = base - r
        if 1 <= c <= 17 and (c - 1) % 2 == 0:
            height = bars[(c - 1) // 2]
            if 0 <= h < height:
                alpha = 0.92 if h == height - 1 else 0.24 + 0.34 * h / height
                col = "#6bf0ff" if h == height - 1 else "#1ec6dc"
                return col, alpha
        k = c - (cols - 17)
        if 0 <= k < 16:
            a = wave[k // 2]
            b = wave[min(k // 2 + 1, len(wave) - 1)]
            y_val = round(a + (b - a) * (k % 2) / 2)
            if h == y_val:
                return "#46e8ab", 0.95
            if 0 <= h < y_val:
                return "#24c98b", 0.10 + 0.24 * h / max(y_val, 1)
        return None

    for r in range(rows):
        for c in range(cols):
            x, y = c * step + (step * 0.5 if r % 2 else 0), r * step
            hit = highlight(c, r)
            col, op = hit or ("#86e8f6", 0.05)
            parts.append(shield_tile(x, y, col, op))
    return "".join(parts)


def face(x: float, y: float, s: float = 1.0, wink: bool = False, look: float = 4) -> str:
    g = [f'<g transform="translate({x} {y}) scale({s})">']
    for i, dx in enumerate((-42, 42)):
        if wink and i == 1:
            g.append(
                f'<path d="M{dx-22} 3q22-24 44 0" fill="none" stroke="{INK}" '
                f'stroke-width="11" stroke-linecap="round"/>'
            )
        else:
            g.append(
                f'<ellipse cx="{dx}" cy="0" rx="25" ry="29" fill="#fff" stroke="{INK}" stroke-width="8"/>'
                f'<circle cx="{dx+look}" cy="4" r="14" fill="{INK}"/>'
                f'<circle cx="{dx+look+5}" cy="-3" r="5" fill="#fff"/>'
            )
    g.append(
        f'<ellipse cx="-76" cy="36" rx="17" ry="10" fill="{CORAL}" opacity=".55"/>'
        f'<ellipse cx="76" cy="36" rx="17" ry="10" fill="{CORAL}" opacity=".55"/>'
        f'<path d="M-22 34q22 34 44 0z" fill="{INK}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
        f'<path d="M-9 48q9 7 18 0" fill="{CORAL}"/>'
        f"</g>"
    )
    return "".join(g)


def limb(d: str, col: str, w: int = 28) -> str:
    return (
        f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w+16}" stroke-linecap="round"/>'
        f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linecap="round"/>'
    )


def leg(x: float, y0: float, y1: float, col: str) -> str:
    return limb(f"M{x} {y0}V{y1}", col, 26) + (
        f'<path d="M{x-30} {y1+19}q0-34 32-34t36 34z" fill="{INK}" stroke="{INK}" '
        f'stroke-width="8" stroke-linejoin="round"/>'
    )


def id_card_buddy(floor: int) -> str:
    """Friendly ID card character with redacted photo mosaic & navy redaction bars."""
    parts = [
        '<g transform="translate(-44 -10)">',
        leg(1458, 998, floor + 10, "#2fa8bd"),
        leg(1538, 998, floor + 10, "#2fa8bd"),
        limb("M1648 912Q1702 938 1726 888", "#e4f6fb"),
        limb("M1352 912Q1302 882 1312 830", "#e4f6fb"),
        # Card body
        f'<rect x="1342" y="742" width="312" height="252" rx="34" fill="{WHITE}" '
        f'stroke="{INK}" stroke-width="14"/>',
        # Teal header stripe
        f'<clipPath id="id-clip"><rect x="1349" y="749" width="298" height="238" rx="28"/></clipPath>',
        f'<g clip-path="url(#id-clip)">'
        f'<rect x="1342" y="742" width="312" height="58" fill="{TEAL}"/>'
        f'<rect x="1342" y="794" width="312" height="8" fill="{INK}"/>'
        f'<rect x="1372" y="762" width="54" height="18" rx="9" fill="#bff6fc" opacity=".88"/>'
        f'<circle cx="1612" cy="771" r="11" fill="{CYAN}"/>'
        f"</g>",
        # Pixelated / masked portrait box on left
        f'<rect x="1372" y="828" width="90" height="114" rx="14" fill="#d9eef5" '
        f'stroke="{INK}" stroke-width="8"/>',
    ]
    palette = [
        ["#0c2a3f", "#1d5b73", "#3689a3"],
        ["#194960", "#0b2236", "#236c87"],
        ["#34829c", "#144259", "#0c273b"],
        ["#0a1d2e", "#2b6f8a", "#17485f"],
    ]
    for ri, row in enumerate(palette):
        for ci, col in enumerate(row):
            parts.append(
                f'<rect x="{1380+ci*24}" y="{836+ri*24.5}" width="26" height="26.5" rx="2" fill="{col}"/>'
            )
    parts.append(
        f'<rect x="1372" y="828" width="90" height="114" rx="14" fill="none" '
        f'stroke="{INK}" stroke-width="8"/>'
    )
    # Expressive face on right side + clean redaction bars beneath
    parts.append(face(1552, 858, 0.56, look=6))
    parts.append(
        f'<rect x="1484" y="914" width="136" height="22" rx="7" fill="{INK}"/>'
        f'<rect x="1372" y="958" width="152" height="18" rx="6" fill="#9bc2d1"/>'
        f'<rect x="1540" y="956" width="80" height="22" rx="7" fill="{INK}"/>'
        f"</g>"
    )
    return "".join(parts)


def vault_padlock_buddy(floor: int) -> str:
    """Friendly cyan vault padlock character."""
    return "".join([
        '<g transform="translate(46 -10)">',
        leg(2302, 1002, floor + 10, "#0f8ea3"),
        leg(2382, 1002, floor + 10, "#0f8ea3"),
        limb("M2220 916Q2166 942 2140 890", CYAN),
        limb("M2464 892Q2514 868 2504 816", CYAN),
        # Padlock shackle
        f'<path d="M2274 824V768a68 68 0 0 1 136 0v56" fill="none" stroke="{INK}" '
        f'stroke-width="46" stroke-linecap="round"/>',
        f'<path d="M2274 824V768a68 68 0 0 1 136 0v56" fill="none" stroke="#dceff7" '
        f'stroke-width="22" stroke-linecap="round"/>',
        f'<path d="M2292 752a50 50 0 0 1 56-34" fill="none" stroke="#fff" '
        f'stroke-width="7" stroke-linecap="round" opacity=".8"/>',
        # Body
        f'<rect x="2212" y="792" width="260" height="220" rx="52" fill="#0d9eb5" '
        f'stroke="{INK}" stroke-width="14"/>',
        f'<rect x="2224" y="802" width="236" height="190" rx="44" fill="{CYAN}"/>',
        f'<path d="M2252 848a34 34 0 0 1 30-26h34" fill="none" stroke="#fff" '
        f'stroke-width="12" stroke-linecap="round" opacity=".7"/>',
        face(2342, 874, 0.72, wink=True),
        # Crisp keyhole emblem below face
        f'<circle cx="2342" cy="942" r="17" fill="{INK}"/>'
        f'<path d="M2332 948l-6 28h32l-6-28z" fill="{INK}"/>',
        "</g>",
    ])


def canonical_masked_hero() -> str:
    """Exact MaskID mascot vector paths from build/web/tools/mascots.py (MASK_SVG)."""
    # Source viewBox: x=45..952 (center 500), y=32..808.
    # Placed at center CX=1920, crown top y=532, chin bottom y=1005 (scale=0.61).
    s = 0.61
    tx = CX - 500 * s
    ty = 532 - 32 * s
    return f'''<g transform="translate({tx:.1f} {ty:.1f}) scale({s})">
<g filter="url(#mk-shadow)">
<g fill="url(#mk-head)"><circle cx="179" cy="528" r="68"/><rect x="158" y="244" width="672" height="564" rx="150"/></g>
<rect x="158" y="244" width="672" height="564" rx="150" fill="url(#mk-edge)"/>
<path fill="url(#mk-ink)" d="M268 352C236 362 225 440 227 490C230 585 295 651 385 651C465 651 495 592 542 592C588 592 612 647 684 647C775 645 834 575 834 490C834 420 822 362 790 352C650 372 410 372 268 352Z"/>
<g fill="#fff"><circle cx="405" cy="520" r="64"/><circle cx="674" cy="520" r="64"/></g>
<path fill="url(#mk-crown)" d="M205 268C265 130 315 36 400 36C450 36 488 64 528 89C570 62 620 32 670 32C735 32 752 120 795 268C650 304 350 304 205 268Z"/>
<path fill="url(#mk-crease)" d="M528 89C570 62 620 32 670 32C722 32 744 90 757 150C680 172 590 130 528 89Z"/>
<path fill="#5712f0" transform="translate(0 9)" d="M207 262C350 302 650 302 793 262C870 284 940 312 952 330C966 358 760 398 500 398C240 398 30 358 45 330C58 312 130 284 207 262Z"/>
<path fill="url(#mk-brim)" d="M207 262C350 302 650 302 793 262C870 284 940 312 952 330C966 358 760 398 500 398C240 398 30 358 45 330C58 312 130 284 207 262Z"/>
</g>
</g>'''


def badge(x: float, y: float, col: str, icon_svg: str) -> str:
    return (
        f'<circle cx="{x}" cy="{y+9}" r="64" fill="#000" opacity=".32"/>'
        f'<circle cx="{x}" cy="{y}" r="64" fill="{col}" stroke="{INK}" stroke-width="5"/>'
        f'<g transform="translate({x} {y})" fill="none" stroke="{INK}" stroke-width="9" '
        f'stroke-linecap="round" stroke-linejoin="round">{icon_svg}</g>'
    )


def build_svg() -> str:
    floor = 1076
    bg_tiles = build_background_tiles()
    fg = [
        # Contact shadows inside safe zone (bottom <= 1122 < 1153)
        f'<ellipse cx="{CX}" cy="{floor+22}" rx="236" ry="22" fill="#000" opacity=".36"/>',
        f'<ellipse cx="1454" cy="{floor+22}" rx="148" ry="20" fill="#000" opacity=".36"/>',
        f'<ellipse cx="2388" cy="{floor+22}" rx="148" ry="20" fill="#000" opacity=".36"/>',
        # Side buddies then hero centerpiece
        id_card_buddy(floor),
        vault_padlock_buddy(floor),
        canonical_masked_hero(),
        # Dotted arcs linking hero to the four action badges
        f'<path d="M1284 640Q1480 486 1684 612M2156 612Q2360 486 2556 640" '
        f'fill="none" stroke="{CYAN}" stroke-width="7" stroke-dasharray="1 22" stroke-linecap="round" opacity=".9"/>',
        # Scan reticle badge (top-left)
        badge(
            1226, 682, "#f5fbff",
            f'<g stroke="{TEAL_DARK}">'
            f'<path d="M-30-14v-9q0-8 8-8h9M30-14v-9q0-8-8-8h-9M-30 14v9q0 8 8 8h9M30 14v9q0 8-8 8h-9"/>'
            f'</g><path d="M-28 0h56" stroke="{TEAL}"/>'
        ),
        # Eye-slash / hide badge (bottom-left)
        badge(
            1196, 988, TEAL,
            '<g stroke="#fff">'
            '<path d="M-32 0Q0-28 32 0Q0 28-32 0Z"/>'
            '<circle r="10" fill="#fff"/>'
            '<path d="M-26 26L26-26" stroke="#fff" stroke-width="9"/>'
            '</g>'
        ),
        # Find & cover badge (top-right)
        badge(
            2614, 682, VIOLET,
            '<g stroke="#fff">'
            '<circle cx="-6" cy="-6" r="22" fill="#7c59ff"/>'
            '<path d="M-17-12a14 14 0 0 1 14-8" stroke="#9cf2ff" stroke-width="6"/>'
            '<path d="M11 11L28 28" stroke-width="10"/>'
            '</g>'
        ),
        # Shield verified badge (bottom-right)
        badge(
            2644, 988, "#f5fbff",
            f'<path d="M0-31L26-20V2C26 17 13 27 0 32C-13 27-26 17-26 2V-20Z" '
            f'fill="{GREEN}" stroke="{INK}" stroke-width="7"/>'
            f'<path d="M-11 2l8 8 15-17" stroke="#fff" stroke-width="8"/>'
        ),
    ]

    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<defs>
  <radialGradient id="bg" gradientUnits="userSpaceOnUse" cx="{CX}" cy="{CY}" r="2050">
    <stop offset="0" stop-color="#145e77"/>
    <stop offset=".34" stop-color="#0b384d"/>
    <stop offset=".72" stop-color="#051c2c"/>
    <stop offset="1" stop-color="#030f18"/>
  </radialGradient>
  <radialGradient id="halo" gradientUnits="userSpaceOnUse" cx="{CX}" cy="{CY}" r="920">
    <stop offset="0" stop-color="#41e2f2" stop-opacity=".38"/>
    <stop offset=".6" stop-color="#22a5bd" stop-opacity=".12"/>
    <stop offset="1" stop-color="#41e2f2" stop-opacity="0"/>
  </radialGradient>
  <radialGradient id="violet-glow" gradientUnits="userSpaceOnUse" cx="{CX}" cy="640" r="500">
    <stop offset="0" stop-color="#7c4dff" stop-opacity=".28"/>
    <stop offset="1" stop-color="#7c4dff" stop-opacity="0"/>
  </radialGradient>
  <filter id="mk-shadow" x="-15%" y="-15%" width="130%" height="135%">
    <feDropShadow dx="0" dy="18" stdDeviation="20" flood-color="#020b17" flood-opacity=".55"/>
  </filter>
  <linearGradient id="mk-head" x1=".35" y1=".5" x2=".62" y2="1">
    <stop stop-color="#fff"/><stop offset=".5" stop-color="#f5f2fc"/><stop offset="1" stop-color="#b8b3fc"/>
  </linearGradient>
  <linearGradient id="mk-edge">
    <stop offset=".1" stop-color="#db8cfc" stop-opacity=".45"/>
    <stop offset=".3" stop-color="#db8cfc" stop-opacity="0"/>
    <stop offset=".68" stop-color="#616bfc" stop-opacity="0"/>
    <stop offset=".84" stop-color="#616bfc" stop-opacity=".75"/>
  </linearGradient>
  <radialGradient id="mk-ink" gradientUnits="userSpaceOnUse" cx="370" cy="560" r="330">
    <stop stop-color="#24215c"/><stop offset=".5" stop-color="#05052b"/>
  </radialGradient>
  <linearGradient id="mk-crown" x1=".06" y1=".35" x2="1" y2="1">
    <stop stop-color="#f785fc"/><stop offset=".2" stop-color="#c245fa"/>
    <stop offset=".4" stop-color="#6114f7"/><stop offset=".6" stop-color="#0f0fed"/>
    <stop offset=".8" stop-color="#146bff"/><stop offset="1" stop-color="#73dbff"/>
  </linearGradient>
  <linearGradient id="mk-crease" x1=".6" y1="0" x2=".35" y2="1">
    <stop stop-color="#66c7ff"/><stop offset=".45" stop-color="#1a57fc"/><stop offset="1" stop-color="#080d9e"/>
  </linearGradient>
  <linearGradient id="mk-brim" x1=".05" x2=".95">
    <stop stop-color="#fa99fc"/><stop offset=".2" stop-color="#b845fc"/>
    <stop offset=".4" stop-color="#541afa"/><stop offset=".6" stop-color="#141ff7"/>
    <stop offset=".8" stop-color="#1461ff"/><stop offset="1" stop-color="#61d6ff"/>
  </linearGradient>
</defs>
<rect width="100%" height="100%" fill="url(#bg)"/>
{bg_tiles}
<rect width="100%" height="100%" fill="url(#halo)"/>
<rect width="100%" height="100%" fill="url(#violet-glow)"/>
{"".join(fg)}
</svg>'''


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "output",
        nargs="?",
        default=".asc/artifacts/header/maskid-header-illustrated-3840x1646.png",
    )
    parser.add_argument("--review-dir", default="build/header-review")
    args = parser.parse_args()

    target = Path(args.output).resolve()
    target.parent.mkdir(parents=True, exist_ok=True)
    review_dir = Path(args.review_dir).resolve()
    review_dir.mkdir(parents=True, exist_ok=True)

    svg = build_svg()
    with tempfile.TemporaryDirectory() as tmp:
        page = Path(tmp) / "header.html"
        page.write_text(f"<style>*{{margin:0}}svg{{display:block}}</style>{svg}", encoding="utf-8")
        subprocess.run(
            [
                CHROME,
                "--headless=new",
                "--disable-gpu",
                "--hide-scrollbars",
                f"--user-data-dir={tmp}/profile",
                "--force-device-scale-factor=1",
                f"--window-size={W},{H}",
                f"--screenshot={target}",
                page.as_uri(),
            ],
            check=True,
            capture_output=True,
            timeout=90,
        )

    img = Image.open(target)
    assert img.size == (W, H), f"Unexpected size: {img.size}"
    # Apple's centered safe zone: 1646x661
    safe_box = (CX - 1646 // 2, CY - 661 // 2, CX + 1646 // 2, CY + 661 // 2)
    img.crop(safe_box).save(review_dir / "safe-zone-1646x661.png")
    # 16:9 crop check: 2926x1646
    wide_box = (CX - 2926 // 2, 0, CX + 2926 // 2, H)
    img.crop(wide_box).save(review_dir / "crop-16x9-2926x1646.png")
    print(f"Wrote {target} ({img.size[0]}x{img.size[1]}, {target.stat().st_size} bytes)")
    print(f"Wrote previews in {review_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
