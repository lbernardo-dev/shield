#!/usr/bin/env python3
"""Generate MaskID's pure-vector editorial App Store header (3840x1646).

Matches the RomeroDev Studio App Store header family (VitalsPath, UpLedger,
StreakReps):
- 100% native 3840x1646 SVG rendered via headless Chrome (zero raster sources)
- Zero text so one image works identically across es-ES, en-US, and future locales
- Deep teal-navy radial backdrop with a staggered mini-shield tapestry and
  subtle multi-hue ambient color drift across the canvas
- Full-wing SDF lit-shield patterns strictly outside Apple's centered 1646x661
  safe zone (x: 1097..2743, y: 492..1153):
  - Left wing: incoming redaction rails + closed Vault Padlock (with keyhole)
  - Right wing: Privacy Eye-Slash ("hidden identity") + outgoing verified rails
- Cohesive vector centerpiece inside the 1646x661 safe zone: dark-glass crest,
  canonical MaskedCharacter.swift hero, tilted ID card with optical scan beam
  and redaction bars, flattened protected document with Vault Padlock &
  verified seal, dotted arcs, and four crisp circular privacy badges.

Usage:
  python3 scripts/render_header_illustrated.py [output.png] [--review-dir DIR]
"""
from __future__ import annotations

import argparse
import math
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

W, H, CX, CY = 3840, 1646, 1920, 823
SAFE_W, SAFE_H = 1646, 661
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
INK = "#050e1d"


def _hash(c: int, r: int) -> float:
    n = (c * 374761393 + r * 668265263) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65536.0


def _lerp_hex(c1: str, c2: str, t: float) -> str:
    t = max(0.0, min(1.0, t))
    r1, g1, b1 = int(c1[1:3], 16), int(c1[3:5], 16), int(c1[5:7], 16)
    r2, g2, b2 = int(c2[1:3], 16), int(c2[3:5], 16), int(c2[5:7], 16)
    return (
        f"#{round(r1 + (r2 - r1) * t):02x}"
        f"{round(g1 + (g2 - g1) * t):02x}"
        f"{round(b1 + (b2 - b1) * t):02x}"
    )


def _sd_round_box(px: float, py: float, bx: float, by: float, r: float) -> float:
    dx = abs(px) - bx + r
    dy = abs(py) - by + r
    return math.hypot(max(dx, 0.0), max(dy, 0.0)) + min(max(dx, dy), 0.0) - r


def _sd_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
    vx, vy = bx - ax, by - ay
    wx, wy = px - ax, py - ay
    denom = vx * vx + vy * vy
    t = max(0.0, min(1.0, (wx * vx + wy * vy) / denom)) if denom else 0.0
    return math.hypot(px - (ax + t * vx), py - (ay + t * vy))


def _eye_half_h(sx: float) -> float:
    if abs(sx) > 265.0:
        return 0.0
    return 162.0 * max(0.0, 1.0 - (abs(sx) / 265.0) ** 1.85)


def build_shield_tapestry() -> str:
    """Staggered mini-shield grid with full-wing Vault Padlock and Eye-Slash SDF patterns."""
    dx, dy = 64, 56
    parts: list[str] = []

    row_idx = 0
    y = -56
    while y <= H + 56:
        x_shift = dx // 2 if (row_idx % 2 == 1) else 0
        col_idx = 0
        x = -dx + x_shift
        while x <= W + dx:
            h = _hash(col_idx, row_idx)
            fx, fy = float(x), float(y)

            # Default ambient shield color drift: violet-blue -> aqua -> seafoam
            t_bg = max(0.0, min(1.0, fx / W))
            if t_bg < 0.5:
                amb_col = _lerp_hex("#8b7eff", "#56d6eb", t_bg * 2.0)
            else:
                amb_col = _lerp_hex("#56d6eb", "#27cf9f", (t_bg - 0.5) * 2.0)
            amb_op = 0.075 + (h - 0.5) * 0.044
            if math.hypot(fx - CX, fy - CY) < 520.0:
                amb_op = 0.05 + (h - 0.5) * 0.016

            col = amb_col
            op = max(0.032, amb_op)

            # ---------------- LEFT WING (x <= 1045) ----------------
            if fx <= 1045.0:
                assigned = False
                lx, ly = fx - 650.0, fy - 835.0
                d_body = _sd_round_box(fx - 650.0, fy - 920.0, 224.0, 186.0, 52.0)
                r_sh = math.hypot(fx - 650.0, fy - 725.0)
                in_shackle = (
                    (80.0 <= r_sh <= 156.0 and fy <= 725.0)
                    or (80.0 <= abs(fx - 650.0) <= 156.0 and 725.0 <= fy <= 742.0)
                )
                in_keyhole = (
                    math.hypot(fx - 650.0, fy - 888.0) <= 40.0
                    or _sd_round_box(
                        fx - 650.0,
                        fy - 952.0,
                        24.0 + max(0.0, (fy - 915.0) * 0.22),
                        50.0,
                        10.0,
                    ) <= 0.0
                )

                if d_body <= 0.0:
                    assigned = True
                    if in_keyhole:
                        col = "#041826"
                        op = 0.10
                    elif d_body >= -48.0:
                        t = max(0.0, min(1.0, (fx - 426.0) / 448.0))
                        col = _lerp_hex("#7b88ff", "#6ef2ff", t)
                        op = 0.88 + 0.08 * h
                    else:
                        tx = max(0.0, min(1.0, (fx - 426.0) / 448.0))
                        ty = max(0.0, min(1.0, 1.0 - (fy - 734.0) / 372.0))
                        t = 0.62 * tx + 0.38 * ty
                        if t < 0.5:
                            col = _lerp_hex("#4f6bff", "#1fc2dc", t * 2.0)
                        else:
                            col = _lerp_hex("#1fc2dc", "#4be4f7", (t - 0.5) * 2.0)
                        op = 0.48 + 0.24 * t
                elif in_shackle:
                    assigned = True
                    t = max(0.0, min(1.0, (fx - 494.0) / 312.0))
                    col = _lerp_hex("#9fd6ff", "#b8f6ff", t)
                    op = 0.88 + 0.08 * h
                elif (0.0 < d_body <= 46.0) or (156.0 < r_sh <= 196.0 and fy <= 735.0):
                    assigned = True
                    col = _lerp_hex("#7880ff", "#49d6ee", max(0.0, min(1.0, (fx - 400.0) / 500.0)))
                    op = 0.20 + 0.10 * h

                # Incoming encrypted redaction rails (0 <= x <= 395)
                if not assigned and 0.0 <= fx <= 395.0:
                    rail_hit = False
                    rail_halo = False
                    for ry, blocks in (
                        (667.0, ((10.0, 175.0), (235.0, 385.0))),
                        (835.0, ((40.0, 215.0), (275.0, 395.0))),
                        (1003.0, ((10.0, 175.0), (235.0, 385.0))),
                    ):
                        dy_r = abs(fy - ry)
                        if dy_r <= 30.0 and any(a <= fx <= b for a, b in blocks):
                            rail_hit = True
                            break
                        if dy_r <= 82.0 and any(a - 24.0 <= fx <= b + 24.0 for a, b in blocks):
                            rail_halo = True
                    if rail_hit:
                        t = max(0.0, min(1.0, fx / 395.0))
                        col = _lerp_hex("#b678ff", "#6f86ff", t)
                        op = 0.55 + 0.27 * t + (h - 0.5) * 0.06
                        assigned = True
                    elif rail_halo:
                        col = "#9378ff"
                        op = 0.18
                        assigned = True

                # Outgoing middle pulse tapering before safe zone (905 <= x <= 1035)
                if not assigned and 905.0 <= fx <= 1035.0 and abs(fy - 835.0) <= 26.0:
                    t = (fx - 905.0) / 130.0
                    col = _lerp_hex("#5ce8fa", "#45bfd6", t)
                    op = 0.65 + (0.22 - 0.65) * t

            # ---------------- RIGHT WING (x >= 2795) ----------------
            elif fx >= 2795.0:
                assigned = False
                sx, sy = fx - 3190.0, fy - 823.0
                # Slightly taller, bolder almond silhouette so the Eye-Slash reads instantly on 64x56 grid
                half_h = 0.0 if abs(sx) > 290.0 else 192.0 * max(0.0, 1.0 - (abs(sx) / 290.0) ** 1.75)
                in_eye = abs(sx) <= 290.0 and abs(sy) <= half_h
                d_slash = _sd_segment(sx, sy, -225.0, 195.0, 225.0, -195.0)
                r_eye = math.hypot(sx, sy)

                if d_slash <= 32.0:
                    assigned = True
                    t = max(0.0, min(1.0, (sx + 225.0) / 450.0))
                    col = _lerp_hex("#48eab2", "#98fde0", t)
                    op = 0.92 + 0.06 * h
                elif d_slash <= 52.0 and in_eye:
                    assigned = True
                    col = "#041824"
                    op = 0.08
                elif in_eye and (half_h - abs(sy) <= 68.0):
                    assigned = True
                    t = max(0.0, min(1.0, (sx + 290.0) / 580.0))
                    col = _lerp_hex("#38d6f0", "#3ee6b5", t)
                    op = 0.84 + 0.12 * h
                elif in_eye and 42.0 <= r_eye <= 108.0:
                    assigned = True
                    col = "#1ec4dc" if h < 0.5 else "#26cfa6"
                    op = 0.54 + 0.16 * h
                elif in_eye and r_eye < 42.0:
                    assigned = True
                    col = "#041824"
                    op = 0.09
                elif in_eye:
                    assigned = True
                    col = "#157c8f"
                    op = 0.24 + 0.10 * h
                elif (
                    (not in_eye and abs(sx) <= 320.0 and abs(sy) <= (0.0 if abs(sx) > 320.0 else 192.0 * max(0.0, 1.0 - (abs(sx) / 320.0) ** 1.75)) + 36.0)
                ):
                    assigned = True
                    col = "#2dd4bf"
                    op = 0.16 + 0.06 * h

                # Incoming middle pulse (2805 <= x <= 2890)
                if not assigned and 2805.0 <= fx <= 2890.0 and abs(fy - 823.0) <= 26.0:
                    t = (fx - 2805.0) / 85.0
                    col = _lerp_hex("#38d6f0", "#2dd4bf", t)
                    op = 0.22 + (0.58 - 0.22) * t
                    assigned = True

                # Outgoing verified copy rails (3510 <= x <= 3830)
                if not assigned and 3510.0 <= fx <= 3830.0:
                    rail_hit = False
                    rail_halo = False
                    for ry in (655.0, 823.0, 991.0):
                        dy_r = abs(fy - ry)
                        in_blk = (3515.0 <= fx <= 3655.0) or (3700.0 <= fx <= 3828.0)
                        if dy_r <= 30.0 and in_blk:
                            rail_hit = True
                            break
                        if dy_r <= 80.0 and (3495.0 <= fx <= 3675.0 or 3682.0 <= fx <= 3836.0):
                            rail_halo = True
                    if rail_hit:
                        t = max(0.0, min(1.0, (fx - 3510.0) / 320.0))
                        col = _lerp_hex("#2dd4bf", "#6ef7c8", t)
                        op = 0.78 + (0.42 - 0.78) * t
                    elif rail_halo:
                        col = "#26cfa6"
                        op = 0.16

            parts.append(
                f'<use href="#cell" x="{x}" y="{y}" color="{col}" opacity="{op:.3f}"/>'
            )
            col_idx += 1
            x += dx
        row_idx += 1
        y += dy

    return "\n".join(parts)


def eye_path(cx: float, cy: float, radius: float = 64.0, top: float = 0.05, bottom: float = 0.14, arch: float = 0.42) -> str:
    """Exact EyeShape polygon math from Shield/Views/Components/MaskedCharacter.swift."""
    steps = 32
    upper: list[tuple[float, float]] = []
    lower: list[tuple[float, float]] = []
    for step in range(steps + 1):
        u = -math.cos(step / steps * math.pi)
        half = math.sqrt(max(0.0, 1.0 - u * u))
        lid_top = -1.0 + 2.0 * top
        lid_bot = 1.0 - 2.0 * bottom - arch * (1.0 - u * u)
        t_val = max(-half, min(lid_top, half))
        b_val = min(half, max(lid_bot, -half))
        px = cx + u * radius
        upper.append((px, cy + min(t_val, max(b_val, t_val)) * radius))
        lower.append((px, cy + max(b_val, t_val) * radius))
    pts = upper + list(reversed(lower))
    return "M" + " L".join(f"{px:.1f},{py:.1f}" for px, py in pts) + " Z"


def shield_crest_svg() -> str:
    return """<g filter="url(#crest-sh)">
  <path d="M1920 506 L2165 588 V810 C2165 960 2055 1045 1920 1092 C1785 1045 1675 960 1675 810 V588 Z"
        fill="url(#crest-fill)"/>
  <path d="M1920 506 L2165 588 V810 C2165 960 2055 1045 1920 1092 C1785 1045 1675 960 1675 810 V588 Z"
        fill="none" stroke="url(#crest-rim)" stroke-width="7" stroke-linejoin="round"/>
  <path d="M1920 526 L2147 602 V808 C2147 944 2046 1024 1920 1070 C1794 1024 1693 944 1693 808 V602 Z"
        fill="none" stroke="#7dd3fc" stroke-opacity=".22" stroke-width="2"/>
  <path d="M1920 526 V1070" stroke="#7dd3fc" stroke-opacity=".08" stroke-width="2"/>
</g>"""


def left_id_card_svg() -> str:
    mosaic_colors = [
        ["#0c2a3f", "#1e5d75", "#3d8ea6", "#16465c"],
        ["#194960", "#0b2236", "#236c87", "#327f98"],
        ["#34829c", "#144259", "#0c273b", "#1c5a73"],
        ["#0a1d2e", "#2b6f8a", "#17485f", "#0e2d42"],
        ["#1d5b73", "#0b2438", "#358099", "#153d52"],
    ]
    mosaic = []
    for r, row in enumerate(mosaic_colors):
        for c, col in enumerate(row):
            mosaic.append(
                f'<rect x="{-158 + c * 22}" y="{-42 + r * 22}" width="23" height="23" fill="{col}"/>'
            )

    stripes = []
    for sx in range(-80, 210, 18):
        stripes.append(f'<line x1="{sx}" y1="22" x2="{sx - 26}" y2="54" stroke="#060e22" stroke-width="8"/>')

    return f"""<g transform="translate(1501 882) rotate(-7)" filter="url(#prop-sh)">
  <!-- Passport card peeking behind -->
  <g transform="translate(-14 -16) rotate(-4)">
    <rect x="-176" y="-128" width="356" height="242" rx="28" fill="#122b47" stroke="{INK}" stroke-width="10"/>
    <circle cx="-116" cy="-76" r="18" fill="none" stroke="#eab308" stroke-opacity=".55" stroke-width="3.5"/>
    <path d="M-134 -76 H-98 M-116 -94 V-58" stroke="#eab308" stroke-opacity=".45" stroke-width="2.5"/>
    <rect x="-74" y="-82" width="108" height="11" rx="5" fill="#7da2c2" fill-opacity=".35"/>
  </g>
  <!-- Front porcelain ID card -->
  <rect x="-192" y="-126" width="372" height="248" rx="30" fill="#f4fbff" stroke="{INK}" stroke-width="11"/>
  <g clip-path="url(#id-card-clip)">
    <rect x="-192" y="-126" width="372" height="56" fill="#10b4c9"/>
    <rect x="-192" y="-73" width="372" height="7" fill="{INK}"/>
    <!-- Smart chip / badge -->
    <rect x="-162" y="-108" width="44" height="22" rx="6" fill="#dcfbff" fill-opacity=".9"/>
    <rect x="-102" y="-102" width="84" height="10" rx="5" fill="#dcfbff" fill-opacity=".55"/>
    <circle cx="144" cy="-97" r="12" fill="#41e2f2"/>
    <circle cx="144" cy="-97" r="5" fill="{INK}" fill-opacity=".35"/>
  </g>
  <!-- Anonymized pixelated portrait -->
  <g clip-path="url(#portrait-clip)">
    {"".join(mosaic)}
  </g>
  <rect x="-162" y="-46" width="96" height="118" rx="14" fill="none" stroke="{INK}" stroke-width="7"/>
  <!-- Redacted data fields -->
  <rect x="-44" y="-40" width="184" height="22" rx="7" fill="#060e22"/>
  <rect x="-44" y="-6" width="92" height="15" rx="5" fill="#9cc0cf"/>
  <rect x="60" y="-8" width="80" height="20" rx="6" fill="#060e22"/>
  <g clip-path="url(#stripe-bar-clip)">
    <rect x="-44" y="26" width="168" height="22" rx="7" fill="#f59e0b"/>
    {"".join(stripes)}
  </g>
  <rect x="-44" y="26" width="168" height="22" rx="7" fill="none" stroke="{INK}" stroke-width="2.5"/>
  <!-- MRZ bottom zone -->
  <rect x="-162" y="84" width="144" height="10" rx="4" fill="#060e22"/>
  <rect x="-6" y="85" width="146" height="8" rx="4" fill="#b7d2de"/>
  <rect x="-162" y="102" width="212" height="8" rx="4" fill="#b7d2de"/>
  <rect x="62" y="101" width="78" height="10" rx="4" fill="#060e22"/>
  <!-- Subtle porcelain top highlight -->
  <path d="M-162 -120 H150" stroke="#fff" stroke-opacity=".55" stroke-width="3" stroke-linecap="round"/>
  <!-- Luminous cyan optical scan beam -->
  <g>
    <rect x="82" y="-144" width="28" height="282" rx="14" fill="#41e2f2" opacity=".28" filter="url(#beam-glow)"/>
    <rect x="93.5" y="-142" width="5" height="278" rx="2.5" fill="#a5f8ff"/>
    <rect x="78" y="-148" width="36" height="10" rx="5" fill="#e0fcff" stroke="#14b8d4" stroke-width="2"/>
    <rect x="78" y="132" width="36" height="10" rx="5" fill="#e0fcff" stroke="#14b8d4" stroke-width="2"/>
  </g>
</g>"""


def right_doc_and_lock_svg() -> str:
    return f"""<g transform="translate(2329 870) rotate(6)" filter="url(#prop-sh)">
  <!-- Back sheet peeking -->
  <rect x="-152" y="-186" width="286" height="352" rx="26" fill="#cde7f0" stroke="{INK}" stroke-width="10"/>
  <!-- Front document sheet with folded top-right dog-ear -->
  <path d="M-112 -172 H92 L148 -116 V154 Q148 180 122 180 H-112 Q-138 180 -138 154 V-146 Q-138 -172 -112 -172 Z"
        fill="#f5fbff" stroke="{INK}" stroke-width="11" stroke-linejoin="round"/>
  <path d="M92 -172 V-132 Q92 -116 108 -116 H148 Z" fill="#c7e4ef" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>
  <!-- Teal header pill -->
  <rect x="-102" y="-134" width="128" height="22" rx="11" fill="#10b4c9"/>
  <circle cx="52" cy="-123" r="9" fill="#9cd8e3"/>
  <!-- Structured lines + 3 solid obsidian redaction bars -->
  <rect x="-102" y="-82" width="194" height="13" rx="6" fill="#9cc0cf"/>
  <rect x="-102" y="-50" width="212" height="24" rx="7" fill="#060e22"/>
  <rect x="-102" y="-6" width="136" height="13" rx="6" fill="#b4d0dc"/>
  <rect x="-102" y="26" width="184" height="24" rx="7" fill="#060e22"/>
  <rect x="-102" y="72" width="154" height="13" rx="6" fill="#b4d0dc"/>
  <rect x="-102" y="104" width="138" height="24" rx="7" fill="#060e22"/>
  <!-- Angled recipient-watermark capsule (zero text) -->
  <g transform="translate(-8 56) rotate(-18)">
    <rect x="-82" y="-20" width="164" height="40" rx="20" fill="#12b8cc" fill-opacity=".18"
          stroke="#12b8cc" stroke-opacity=".48" stroke-width="3"/>
    <path d="M-54 0 V-5 a7 7 0 0 1 14 0 V0" fill="none" stroke="#0d8ea3" stroke-width="3.5" stroke-linecap="round"/>
    <rect x="-58" y="-1" width="22" height="14" rx="4" fill="#0d8ea3"/>
    <rect x="-26" y="-4" width="66" height="8" rx="4" fill="#0d8ea3" fill-opacity=".55"/>
    <circle cx="54" cy="0" r="4" fill="#0d8ea3" fill-opacity=".65"/>
  </g>
  <!-- Sculptural Vault Padlock anchored at bottom-right -->
  <g transform="translate(96 108)" filter="url(#lock-sh)">
    <path d="M-40 -26 V-62 A40 40 0 0 1 40 -62 V-26"
          fill="none" stroke="{INK}" stroke-width="30" stroke-linecap="round"/>
    <path d="M-40 -26 V-62 A40 40 0 0 1 40 -62 V-26"
          fill="none" stroke="#e2f4fb" stroke-width="14" stroke-linecap="round"/>
    <path d="M-28 -74 A26 26 0 0 1 10 -88"
          fill="none" stroke="#fff" stroke-opacity=".75" stroke-width="4" stroke-linecap="round"/>
    <rect x="-72" y="-34" width="144" height="122" rx="30" fill="url(#lock-grad)"
          stroke="{INK}" stroke-width="10"/>
    <path d="M-46 -12 H16" stroke="#fff" stroke-opacity=".52" stroke-width="7" stroke-linecap="round"/>
    <circle cx="0" cy="18" r="14" fill="{INK}"/>
    <path d="M-7 22 L-11 50 H11 L7 22 Z" fill="{INK}"/>
    <!-- Emerald verified check badge -->
    <g transform="translate(58 58)">
      <circle r="30" fill="#1fc08a" stroke="{INK}" stroke-width="8"/>
      <path d="M-11 1 L-3 9 L12 -9" fill="none" stroke="#fff" stroke-width="7.5" stroke-linecap="round" stroke-linejoin="round"/>
    </g>
  </g>
</g>"""


def canonical_masked_hero_svg() -> str:
    """Exact MaskedCharacter.swift geometry & multi-stop gradients, centered at x=1920."""
    s = 0.64
    tx = CX - 500.0 * s
    ty = 526.0 - 32.0 * s
    eye_l = eye_path(405.0, 520.0)
    eye_r = eye_path(674.0, 520.0)
    return f"""<g transform="translate({tx:.1f} {ty:.1f}) scale({s})" filter="url(#hero-sh)">
  <!-- Head base -->
  <g fill="url(#mk-head)">
    <circle cx="179" cy="528" r="68"/>
    <rect x="158" y="244" width="672" height="564" rx="150"/>
  </g>
  <!-- Magenta & cobalt edge lighting -->
  <g fill="url(#mk-edge)">
    <circle cx="179" cy="528" r="68"/>
    <rect x="158" y="244" width="672" height="564" rx="150"/>
  </g>
  <!-- Domino mask & confident guardian eyes clipped to head -->
  <g clip-path="url(#mk-head-clip)">
    <path fill="url(#mk-ink)" d="M268 352C236 362 225 440 227 490C230 585 295 651 385 651C465 651 495 592 542 592C588 592 612 647 684 647C775 645 834 575 834 490C834 420 822 362 790 352C650 372 410 372 268 352Z"/>
    <path fill="url(#mk-eye)" d="{eye_l}"/>
    <path fill="url(#mk-eye)" d="{eye_r}"/>
    <!-- Shade cast by the fedora brim onto the head -->
    <path d="M207 262C350 302 650 302 793 262C870 284 940 312 952 330C966 358 760 398 500 398C240 398 30 358 45 330C58 312 130 284 207 262Z"
          transform="translate(0 16)" fill="#05052b" opacity=".35" filter="url(#brim-blur)"/>
  </g>
  <!-- Fedora crown, crease, under-lip, brim & specular highlight -->
  <path fill="url(#mk-crown)" d="M205 268C265 130 315 36 400 36C450 36 488 64 528 89C570 62 620 32 670 32C735 32 752 120 795 268C650 304 350 304 205 268Z"/>
  <path fill="url(#mk-crease)" d="M528 89C570 62 620 32 670 32C722 32 744 90 757 150C680 172 590 130 528 89Z" mask="url(#mk-crease-mask)"/>
  <path fill="#5712f0" transform="translate(0 9)" d="M207 262C350 302 650 302 793 262C870 284 940 312 952 330C966 358 760 398 500 398C240 398 30 358 45 330C58 312 130 284 207 262Z"/>
  <path fill="url(#mk-brim)" d="M207 262C350 302 650 302 793 262C870 284 940 312 952 330C966 358 760 398 500 398C240 398 30 358 45 330C58 312 130 284 207 262Z"/>
  <path fill="none" stroke="url(#mk-brim-spec)" stroke-width="4" d="M207 262C350 302 650 302 793 262C870 284 940 312 952 330C966 358 760 398 500 398C240 398 30 358 45 330C58 312 130 284 207 262Z"/>
</g>"""


def badge_svg(x: float, y: float, fill: str, icon_svg: str) -> str:
    return (
        f'<g transform="translate({x:.0f},{y:.0f})">'
        f'<g filter="url(#sh)"><circle r="74" fill="{fill}" stroke="#051824" stroke-width="5"/></g>'
        f'{icon_svg}'
        f'</g>'
    )


def build_svg() -> str:
    tapestry = build_shield_tapestry()
    badges = "".join([
        # Scan reticle (top-left)
        badge_svg(
            1212, 616, "#f5fbff",
            '<g fill="none" stroke="#083649" stroke-width="9" stroke-linecap="round" stroke-linejoin="round">'
            '<path d="M-32-14V-24Q-32-32-24-32H-14M32-14V-24Q32-32 24-32H14M-32 14V24Q-32 32-24 32H-14M32 14V24Q32 32 24 32H14"/>'
            '</g><path d="M-30 0H30" fill="none" stroke="#12b8cc" stroke-width="9" stroke-linecap="round"/>',
        ),
        # Eye-slash / hide data (bottom-left)
        badge_svg(
            1198, 1020, "url(#badge-teal)",
            '<g fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" stroke-linejoin="round">'
            '<path d="M-35 0Q0-28 35 0Q0 28-35 0Z"/>'
            '<circle r="10.5" fill="#fff"/>'
            '<path d="M-28 28L28-28" stroke-width="9.5"/>'
            '</g>',
        ),
        # Find & cover (top-right)
        badge_svg(
            2628, 616, "url(#badge-violet)",
            '<g fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" stroke-linejoin="round">'
            '<circle cx="-7" cy="-7" r="24" fill="#6366f1" fill-opacity=".45"/>'
            '<path d="M11 11L30 30" stroke-width="10"/>'
            '</g>'
            '<rect x="-20" y="-17" width="18" height="5" rx="2.5" fill="#e0e7ff" fill-opacity=".85"/>'
            '<rect x="-20" y="-6" width="26" height="9" rx="4.5" fill="#41e2f2"/>',
        ),
        # Verified flat copy (bottom-right)
        badge_svg(
            2642, 1020, "#f5fbff",
            f'<path d="M0-36L31-23V2C31 19 15 31 0 38C-15 31-31 19-31 2V-23Z" '
            f'fill="#1fc08a" stroke="{INK}" stroke-width="7.5" stroke-linejoin="round"/>'
            '<path d="M-12 2L-3 11L14-10" fill="none" stroke="#fff" stroke-width="8.5" stroke-linecap="round" stroke-linejoin="round"/>',
        ),
    ])

    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<defs>
  <radialGradient id="bg" gradientUnits="userSpaceOnUse" cx="{CX}" cy="{CY}" r="2150">
    <stop offset="0" stop-color="#135b72"/>
    <stop offset=".48" stop-color="#0a3548"/>
    <stop offset="1" stop-color="#041622"/>
  </radialGradient>
  <radialGradient id="glow">
    <stop offset="0" stop-color="#3be2f5" stop-opacity=".30"/>
    <stop offset=".52" stop-color="#1e8ca8" stop-opacity=".10"/>
    <stop offset="1" stop-color="#1e8ca8" stop-opacity="0"/>
  </radialGradient>
  <radialGradient id="vglow">
    <stop offset="0" stop-color="#8b5cf6" stop-opacity=".24"/>
    <stop offset="1" stop-color="#8b5cf6" stop-opacity="0"/>
  </radialGradient>
  <linearGradient id="crest-fill" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#0a263a" stop-opacity=".72"/>
    <stop offset="1" stop-color="#051322" stop-opacity=".84"/>
  </linearGradient>
  <linearGradient id="crest-rim" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#f472b6"/>
    <stop offset=".5" stop-color="#818cf8"/>
    <stop offset="1" stop-color="#38bdf8"/>
  </linearGradient>
  <linearGradient id="lock-grad" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#4be8f8"/>
    <stop offset="1" stop-color="#0e9ab3"/>
  </linearGradient>
  <linearGradient id="badge-teal" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#22d3ee"/>
    <stop offset="1" stop-color="#0d9488"/>
  </linearGradient>
  <linearGradient id="badge-violet" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#9333ea"/>
    <stop offset="1" stop-color="#4f46e5"/>
  </linearGradient>
  <linearGradient id="mk-head" x1=".35" y1=".5" x2=".62" y2="1">
    <stop offset="0" stop-color="#ffffff"/>
    <stop offset=".5" stop-color="#f5f2fc"/>
    <stop offset="1" stop-color="#b8b3fc"/>
  </linearGradient>
  <linearGradient id="mk-edge" x1="0" y1="0" x2="1" y2="0">
    <stop offset=".10" stop-color="#db8cfc" stop-opacity=".45"/>
    <stop offset=".30" stop-color="#db8cfc" stop-opacity="0"/>
    <stop offset=".68" stop-color="#616bfc" stop-opacity="0"/>
    <stop offset=".84" stop-color="#616bfc" stop-opacity=".75"/>
  </linearGradient>
  <radialGradient id="mk-ink" gradientUnits="userSpaceOnUse" cx="370" cy="560" r="330">
    <stop offset="0" stop-color="#24215c"/>
    <stop offset=".55" stop-color="#05052b"/>
    <stop offset="1" stop-color="#05052b"/>
  </radialGradient>
  <linearGradient id="mk-eye" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#d6cfff"/>
    <stop offset=".45" stop-color="#ffffff"/>
    <stop offset="1" stop-color="#ffffff"/>
  </linearGradient>
  <linearGradient id="mk-crown" x1=".24" y1=".14" x2=".80" y2=".30">
    <stop offset="0" stop-color="#f785fc"/>
    <stop offset=".20" stop-color="#c245fa"/>
    <stop offset=".40" stop-color="#6114f7"/>
    <stop offset=".60" stop-color="#0f0fed"/>
    <stop offset=".80" stop-color="#146bff"/>
    <stop offset="1" stop-color="#73dbff"/>
  </linearGradient>
  <linearGradient id="mk-crease" x1=".66" y1=".03" x2=".61" y2=".19">
    <stop offset="0" stop-color="#66c7ff"/>
    <stop offset=".45" stop-color="#1a57fc"/>
    <stop offset="1" stop-color="#080d9e"/>
  </linearGradient>
  <linearGradient id="mk-brim" x1=".05" y1=".5" x2=".95" y2=".5">
    <stop offset="0" stop-color="#fa99fc"/>
    <stop offset=".20" stop-color="#b845fc"/>
    <stop offset=".40" stop-color="#541afa"/>
    <stop offset=".60" stop-color="#141ff7"/>
    <stop offset=".80" stop-color="#1461ff"/>
    <stop offset="1" stop-color="#61d6ff"/>
  </linearGradient>
  <linearGradient id="mk-brim-spec" x1="0" y1="0" x2="1" y2="0">
    <stop offset="0" stop-color="#ffffff" stop-opacity=".9"/>
    <stop offset=".5" stop-color="#ffffff" stop-opacity="0"/>
    <stop offset="1" stop-color="#ffffff" stop-opacity=".35"/>
  </linearGradient>
  <linearGradient id="mk-crease-fade" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="1000" y2="0">
    <stop offset=".56" stop-color="#fff"/>
    <stop offset=".72" stop-color="#000"/>
  </linearGradient>
  <clipPath id="mk-head-clip">
    <circle cx="179" cy="528" r="68"/>
    <rect x="158" y="244" width="672" height="564" rx="150"/>
  </clipPath>
  <mask id="mk-crease-mask">
    <rect x="0" y="0" width="1000" height="400" fill="url(#mk-crease-fade)"/>
  </mask>
  <clipPath id="id-card-clip">
    <rect x="-186" y="-120" width="360" height="236" rx="24"/>
  </clipPath>
  <clipPath id="portrait-clip">
    <rect x="-158" y="-42" width="88" height="110" rx="10"/>
  </clipPath>
  <clipPath id="stripe-bar-clip">
    <rect x="-44" y="26" width="168" height="22" rx="7"/>
  </clipPath>
  <filter id="sh" x="-40%" y="-40%" width="180%" height="180%">
    <feDropShadow dx="0" dy="12" stdDeviation="14" flood-color="#020c14" flood-opacity=".50"/>
  </filter>
  <filter id="crest-sh" x="-25%" y="-25%" width="150%" height="150%">
    <feDropShadow dx="0" dy="18" stdDeviation="24" flood-color="#020b14" flood-opacity=".58"/>
  </filter>
  <filter id="prop-sh" x="-25%" y="-25%" width="150%" height="150%">
    <feDropShadow dx="0" dy="14" stdDeviation="18" flood-color="#020c14" flood-opacity=".52"/>
  </filter>
  <filter id="lock-sh" x="-30%" y="-30%" width="160%" height="160%">
    <feDropShadow dx="0" dy="10" stdDeviation="12" flood-color="#020c14" flood-opacity=".46"/>
  </filter>
  <filter id="hero-sh" x="-20%" y="-20%" width="140%" height="150%">
    <feDropShadow dx="0" dy="18" stdDeviation="20" flood-color="#020a18" flood-opacity=".55"/>
  </filter>
  <filter id="brim-blur" x="-15%" y="-50%" width="130%" height="200%">
    <feGaussianBlur stdDeviation="12"/>
  </filter>
  <filter id="beam-glow" x="-100%" y="-10%" width="300%" height="120%">
    <feGaussianBlur stdDeviation="10"/>
  </filter>
  <g id="cell">
    <path d="M0-20 L16.5-12.5 V2 C16.5 12 8.2 18.5 0 22 C-8.2 18.5 -16.5 12 -16.5 2 V-12.5 Z" fill="currentColor"/>
    <path d="M0-14 L10.8-9 V1.5 C10.8 8.3 5.4 12.8 0 15.4 C-5.4 12.8 -10.8 8.3 -10.8 1.5 V-9 Z" fill="none" stroke="#020d16" stroke-opacity=".32" stroke-width="2.2"/>
  </g>
</defs>

<rect width="100%" height="100%" fill="url(#bg)"/>
{tapestry}

<ellipse cx="{CX}" cy="830" rx="960" ry="600" fill="url(#glow)"/>
<ellipse cx="{CX}" cy="700" rx="520" ry="360" fill="url(#vglow)"/>

<!-- Dotted arcs linking the centerpiece to the 4 feature badges -->
<path d="M1212,616 Q1465,452 1705,568" fill="none" stroke="#5ce8fa" stroke-width="8" stroke-linecap="round" stroke-dasharray="1 24"/>
<path d="M2628,616 Q2375,452 2135,568" fill="none" stroke="#5ce8fa" stroke-width="8" stroke-linecap="round" stroke-dasharray="1 24"/>

<!-- Floor contact shadows -->
<ellipse cx="1920" cy="1102" rx="230" ry="22" fill="#020c14" opacity=".46"/>
<ellipse cx="1545" cy="1096" rx="165" ry="18" fill="#020c14" opacity=".46"/>
<ellipse cx="2295" cy="1096" rx="165" ry="18" fill="#020c14" opacity=".46"/>

{shield_crest_svg()}
{left_id_card_svg()}
{right_doc_and_lock_svg()}
{canonical_masked_hero_svg()}
{badges}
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

    final_rgb = Image.open(target).convert("RGB")
    assert final_rgb.size == (W, H), f"Expected {(W, H)}, got {final_rgb.size}"
    safe_box = (CX - SAFE_W // 2, CY - SAFE_H // 2, CX + SAFE_W // 2, CY + SAFE_H // 2)
    final_rgb.crop(safe_box).save(review_dir / "safe-zone-1646x661.png")
    wide_box = (CX - 2926 // 2, 0, CX + 2926 // 2, H)
    final_rgb.crop(wide_box).save(review_dir / "crop-16x9-2926x1646.png")

    print(f"Wrote {target} ({final_rgb.size[0]}x{final_rgb.size[1]}, {target.stat().st_size} bytes)")
    print(f"Wrote previews in {review_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
