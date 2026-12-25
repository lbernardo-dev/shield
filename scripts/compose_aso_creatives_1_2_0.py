#!/usr/bin/env python3
"""Compose 10 distinct localized MaskID 1.2.0 App Store creatives per device & locale.

All source screenshots must be captured with the MaskID Original base theme active
(never seasonal/event themes). Generated outputs stay under build/shots/aso-1.2.0/
so heavy binaries are not committed to Git.
"""

from __future__ import annotations

import hashlib
import json
import math
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / "build/shots/aso-1.2.0"
RAW = WORK / "raw"
OUTPUT = WORK / "creatives"

COLORS = {
    "navy_top": (5, 13, 28),
    "navy_bottom": (9, 31, 52),
    "cyan": (32, 199, 217),
    "white": (250, 252, 255),
    "body": (194, 211, 225),
    "border": (48, 78, 101),
    "amber": (255, 190, 72),
    "mint": (112, 233, 188),
}

FONT_BLACK = "/System/Library/Fonts/Supplemental/Arial Black.ttf"
FONT_BOLD = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
FONT_SF = "/System/Library/Fonts/SFNS.ttf"

CREATIVES: dict[str, list[dict[str, str]]] = {
    "es-ES": [
        {"file": "01-protege-tu-documento.png", "scene": "01-editor-dni.png", "badge": "PRIVACIDAD DOCUMENTAL", "action": "TAPA SOLO", "title": "LO QUE SOBRA", "subtitle": "El documento ocupa el centro con las herramientas debajo.", "callout": "MISMA GEOMETRÍA AL EXPORTAR", "accent": "cyan"},
        {"file": "02-guia-enmascarado.png", "scene": "02-onboarding-character.png", "badge": "NUEVO EN 1.2", "action": "TU GUÍA", "title": "EN CADA PASO", "subtitle": "Te acompaña al analizar, revisar y guardar tus copias.", "callout": "COMPLETO · DISCRETO · OCULTO", "accent": "mint"},
        {"file": "03-inicio-directo.png", "scene": "03-home-library.png", "badge": "SIN RODEOS", "action": "TUS DOCUMENTOS", "title": "LO PRIMERO", "subtitle": "Escanea, importa o retoma lo último en un toque.", "callout": "PROCESADO EN EL DISPOSITIVO", "accent": "cyan"},
        {"file": "04-mejora-el-escaneo.png", "scene": "04-scan-review.png", "badge": "ESCÁNER INTELIGENTE", "action": "ESCANEA Y", "title": "MEJORA LA PÁGINA", "subtitle": "Recorta, gira y ajusta contraste antes de tapar datos.", "callout": "AUTO · ORIGINAL · DOCUMENTO", "accent": "mint"},
        {"file": "05-ocr-y-campos.png", "scene": "05-ocr-fields.png", "badge": "DETECCIÓN LOCAL", "action": "OCR SUGIERE.", "title": "TÚ MANDAS.", "subtitle": "Detecta DNI, IBAN, tarjetas, QR y firmas sin pisar tus marcas.", "callout": "PCC OPCIONAL CON CONFIRMACIÓN", "accent": "cyan"},
        {"file": "06-marca-con-destinatario.png", "scene": "06-recipient-watermark.png", "badge": "COPIA IDENTIFICADA", "action": "DI PARA QUIÉN", "title": "ES LA COPIA", "subtitle": "Añade destinatario, finalidad y fecha bajo las máscaras.", "callout": "«SOLO PARA… · FINALIDAD · FECHA»", "accent": "amber"},
        {"file": "07-buscar-y-tapar.png", "scene": "07-find-and-cover.png", "badge": "VARIAS PÁGINAS", "action": "BUSCA Y TAPA", "title": "DE UNA VEZ", "subtitle": "Encuentra un nombre o número en todo el contrato.", "callout": "DESHACER EN UN SOLO PASO", "accent": "mint"},
        {"file": "08-estilos-de-mascara.png", "scene": "08-mask-styles.png", "badge": "CONTROL VISUAL", "action": "ELIGE CÓMO", "title": "PROTEGER", "subtitle": "Bloque sólido, pixelado, desenfoque o estilo reforzado.", "callout": "SIN TEXTO OCULTO DEBAJO", "accent": "cyan"},
        {"file": "09-exportacion-honesta.png", "scene": "09-honest-export.png", "badge": "REVISIÓN REAL", "action": "EXPORTA SIN", "title": "FALSOS SELLOS", "subtitle": "Avisa de páginas pendientes y aplana cada página en imagen.", "callout": "PDF O IMAGEN APLANADA", "accent": "amber"},
        {"file": "10-boveda-cifrada.png", "scene": "10-encrypted-vault.png", "badge": "BÓVEDA LOCAL", "action": "SIEMPRE EN", "title": "TU DISPOSITIVO", "subtitle": "Face ID o PIN, bloqueo automático y miniaturas difuminadas.", "callout": "EXCLUIDA DE ICLOUD", "accent": "mint"},
    ],
    "en-US": [
        {"file": "01-protect-your-document.png", "scene": "01-editor-dni.png", "badge": "DOCUMENT PRIVACY", "action": "COVER ONLY", "title": "WHAT’S SURPLUS", "subtitle": "Your document takes center stage with tools right below.", "callout": "EXACT GEOMETRY ON EXPORT", "accent": "cyan"},
        {"file": "02-masked-guide.png", "scene": "02-onboarding-character.png", "badge": "NEW IN 1.2", "action": "A QUIET GUIDE", "title": "AT EVERY STEP", "subtitle": "Helps you scan, review, and protect sensitive copies.", "callout": "FULL · SUBTLE · HIDDEN", "accent": "mint"},
        {"file": "03-documents-first.png", "scene": "03-home-library.png", "badge": "CLEAN WORKSPACE", "action": "DOCUMENTS", "title": "COME FIRST", "subtitle": "Scan, import, or pick up where you left off in one tap.", "callout": "ON-DEVICE BY DEFAULT", "accent": "cyan"},
        {"file": "04-refine-the-scan.png", "scene": "04-scan-review.png", "badge": "DOCUMENT SCANNER", "action": "SCAN AND", "title": "REFINE EACH PAGE", "subtitle": "Crop, rotate, and sharpen contrast before redacting.", "callout": "AUTO · ORIGINAL · DOCUMENT", "accent": "mint"},
        {"file": "05-ocr-and-fields.png", "scene": "05-ocr-fields.png", "badge": "LOCAL DETECTION", "action": "OCR SUGGESTS.", "title": "YOU DECIDE.", "subtitle": "Finds IDs, IBANs, cards, QRs, and signatures. Keeps your edits.", "callout": "OPTIONAL CONFIRMED PCC", "accent": "cyan"},
        {"file": "06-recipient-watermark.png", "scene": "06-recipient-watermark.png", "badge": "COPY LABELING", "action": "SAY WHO", "title": "IT IS FOR", "subtitle": "Add recipient, purpose, and date beneath your masks.", "callout": "“ONLY FOR… · PURPOSE · DATE”", "accent": "amber"},
        {"file": "07-find-and-cover.png", "scene": "07-find-and-cover.png", "badge": "MULTI-PAGE", "action": "FIND & COVER", "title": "EVERY MATCH", "subtitle": "Mask a name or number across every page of a contract.", "callout": "ONE-STEP UNDO", "accent": "mint"},
        {"file": "08-mask-styles.png", "scene": "08-mask-styles.png", "badge": "VISUAL CONTROL", "action": "CHOOSE HOW", "title": "TO REDACT", "subtitle": "Solid block, pixelate, blur, or reinforced style.", "callout": "NO HIDDEN TEXT LEFT", "accent": "cyan"},
        {"file": "09-honest-export.png", "scene": "09-honest-export.png", "badge": "HONEST CHECK", "action": "EXPORT WITH", "title": "REAL REVIEW", "subtitle": "Flags pending pages and flattens every page to pixels.", "callout": "FLATTENED PDF OR IMAGE", "accent": "amber"},
        {"file": "10-encrypted-vault.png", "scene": "10-encrypted-vault.png", "badge": "ON-DEVICE VAULT", "action": "STAYS ON", "title": "YOUR DEVICE", "subtitle": "Face ID or PIN, auto-lock, and blurred thumbnails.", "callout": "EXCLUDED FROM ICLOUD", "accent": "mint"},
    ],
}

# (canvas_w, canvas_h, max_screen_w, screen_y, headline_size, corner_r)
DEVICE_SPECS = {
    "iphone-6.9": (1320, 2868, 970, 620, 78, 52),
    "iphone-6.1": (1206, 2622, 886, 568, 72, 48),
    "iphone-duo": (2853, 2007, 2120, 480, 74, 42),
    "ipad-13": (2064, 2752, 1620, 500, 102, 42),
}

SOURCE_FAMILY = {
    "iphone-6.9": "iphone",
    "iphone-6.1": "iphone",
    "iphone-duo": "duo",
    "ipad-13": "ipad",
}


def load_font(path: str, size: int) -> ImageFont.FreeTypeFont:
    for candidate in (path, FONT_BOLD, FONT_SF):
        try:
            return ImageFont.truetype(candidate, size=size)
        except OSError:
            continue
    return ImageFont.load_default()


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def text_size(draw: ImageDraw.ImageDraw, value: str, face: ImageFont.FreeTypeFont) -> tuple[int, int]:
    box = draw.textbbox((0, 0), value, font=face)
    return box[2] - box[0], box[3] - box[1]


def wrap(draw: ImageDraw.ImageDraw, value: str, face: ImageFont.FreeTypeFont, max_w: int) -> list[str]:
    lines: list[str] = []
    cur = ""
    for word in value.split():
        cand = f"{cur} {word}".strip()
        if cur and text_size(draw, cand, face)[0] > max_w:
            lines.append(cur)
            cur = word
        else:
            cur = cand
    if cur:
        lines.append(cur)
    return lines


def gradient_canvas(width: int, height: int, accent: tuple[int, int, int]) -> Image.Image:
    img = Image.new("RGBA", (width, height), (0, 0, 0, 255))
    draw = ImageDraw.Draw(img)
    for y in range(height):
        t = y / max(1, height - 1)
        rgb = tuple(round(COLORS["navy_top"][i] * (1 - t) + COLORS["navy_bottom"][i] * t) for i in range(3))
        draw.line((0, y, width, y), fill=(*rgb, 255))
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    cx, cy = width // 2, int(height * 0.45)
    r = min(width, height) // 3
    gd.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(*accent, 34))
    return Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(max(30, width // 18))))


def rounded_clip(im: Image.Image, radius: int) -> Image.Image:
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, im.width, im.height), radius=radius, fill=255)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(im.convert("RGBA"), (0, 0), mask)
    return out


def compose_one(device: str, locale: str, idx: int, item: dict[str, str]) -> tuple[Path, Path]:
    w, h, max_sw, screen_y, head_sz, corner = DEVICE_SPECS[device]
    is_tall = device.startswith("iphone-6")
    accent = COLORS[item["accent"]]
    canvas = gradient_canvas(w, h, accent)
    draw = ImageDraw.Draw(canvas)

    scale = w / 1320.0 if is_tall else (0.95 if w > h else w / 2064.0)
    pad_side = round(72 * (1 if is_tall else 1.15))

    small = load_font(FONT_BOLD, round((26 if is_tall else 32) * scale))
    header = "MASKID  /  DOCUMENT PRIVACY" if locale == "en-US" else "MASKID  /  PRIVACIDAD DOCUMENTAL"
    draw.text((pad_side, round(46 * scale)), header, font=small, fill=COLORS["body"])

    seq = f"{idx:02d} / 10"
    seq_w, seq_h = text_size(draw, seq, small)
    box_h = seq_h + round(24 * scale)
    draw.rounded_rectangle(
        (w - pad_side - seq_w - round(34 * scale), round(36 * scale), w - pad_side, round(36 * scale) + box_h),
        radius=box_h // 2,
        fill=(13, 30, 48, 255),
        outline=accent,
        width=2,
    )
    draw.text((w - pad_side - seq_w - round(17 * scale), round(46 * scale)), seq, font=small, fill=accent)

    badge_face = load_font(FONT_BOLD, round((22 if is_tall else 26) * scale))
    bw, bh = text_size(draw, item["badge"], badge_face)
    py = round((112 if is_tall else 108) * scale)
    bpx, bpy = round(28 * scale), round(12 * scale)
    ph = bh + 2 * bpy
    px = (w - (bw + 2 * bpx)) // 2
    draw.rounded_rectangle((px, py, px + bw + 2 * bpx, py + ph), radius=ph // 2, fill=(13, 30, 48, 255), outline=accent, width=2)
    draw.text((px + bpx, py + bpy - 1), item["badge"], font=badge_face, fill=accent)

    action_face = load_font(FONT_BLACK, head_sz)
    title_face = load_font(FONT_BOLD, head_sz - 6)
    cy = py + ph + round((24 if is_tall else 22) * scale)
    line_gap = int(head_sz * 1.12)
    max_tw = w - round(160 * scale)
    for line in wrap(draw, item["action"], action_face, max_tw):
        lw, _ = text_size(draw, line, action_face)
        draw.text(((w - lw) // 2, cy), line, font=action_face, fill=accent)
        cy += line_gap
    for line in wrap(draw, item["title"], title_face, max_tw):
        lw, _ = text_size(draw, line, title_face)
        draw.text(((w - lw) // 2, cy), line, font=title_face, fill=COLORS["white"])
        cy += line_gap

    sub_face = load_font(FONT_SF, round((31 if is_tall else 38) * scale))
    sub_lines = wrap(draw, item["subtitle"], sub_face, w - round(180 * scale))
    cy += round(8 * scale)
    for line in sub_lines:
        lw, lh = text_size(draw, line, sub_face)
        draw.text(((w - lw) // 2, cy), line, font=sub_face, fill=COLORS["body"])
        cy += round((42 if is_tall else 50) * scale)

    cf = load_font(FONT_BOLD, round((20 if is_tall else 24) * scale))
    cw, ch = text_size(draw, item["callout"], cf)
    max_cw = w - round(120 * scale)
    if cw > max_cw:
        cf = load_font(FONT_BOLD, round((17 if is_tall else 20) * scale))
        cw, ch = text_size(draw, item["callout"], cf)
    cp = round(24 * scale)
    ch_box = ch + round(18 * scale)
    cx_box = (w - cw - cp * 2) // 2
    cy_box = cy + round(10 * scale)
    draw.rounded_rectangle((cx_box, cy_box, cx_box + cw + cp * 2, cy_box + ch_box), radius=ch_box // 2, fill=(13, 30, 48, 255), outline=accent, width=2)
    draw.text((cx_box + cp, cy_box + round(8 * scale)), item["callout"], font=cf, fill=accent)

    src = RAW / SOURCE_FAMILY[device] / locale / item["scene"]
    if not src.exists():
        raise FileNotFoundError(src)
    shot = Image.open(src).convert("RGB")
    actual_sy = max(screen_y, cy_box + ch_box + round(36 * scale))
    avail_h = h - actual_sy - round(34 * scale)
    sw = max_sw
    sh = round(sw * shot.height / shot.width)
    if sh > avail_h:
        sw = int(avail_h * shot.width / shot.height)
        sh = round(sw * shot.height / shot.width)
    shot = shot.resize((sw, sh), Image.Resampling.LANCZOS)
    sx = (w - sw) // 2

    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((sx - 14, actual_sy + 18, sx + sw + 14, actual_sy + sh + 26), radius=corner + 18, fill=(0, 0, 0, 195))
    canvas = Image.alpha_composite(canvas, shadow.filter(ImageFilter.GaussianBlur(30 if is_tall else 36)))
    frame = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle((sx - 7, actual_sy - 7, sx + sw + 7, actual_sy + sh + 7), radius=corner + 7, fill=(23, 36, 53, 255), outline=COLORS["border"], width=4)
    canvas = Image.alpha_composite(canvas, frame)
    canvas.alpha_composite(rounded_clip(shot, corner), (sx, actual_sy))

    out = OUTPUT / device / locale / item["file"]
    out.parent.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(out, "PNG", optimize=True)
    return out, src


def make_contact_sheet(paths: list[Path], out: Path, device: str) -> None:
    is_tall = device.startswith("iphone-6")
    thumb = (240, 520) if is_tall else ((480, 340) if device == "iphone-duo" else (360, 480))
    cols = 5 if is_tall else 5
    gap = 18
    rows = math.ceil(len(paths) / cols)
    label_h = 34
    sheet = Image.new("RGB", (gap + cols * (thumb[0] + gap), gap + rows * (thumb[1] + label_h + gap)), "#081322")
    draw = ImageDraw.Draw(sheet)
    face = load_font(FONT_BOLD, 16)
    for i, p in enumerate(paths):
        im = Image.open(p).convert("RGB")
        im.thumbnail(thumb, Image.Resampling.LANCZOS)
        x = gap + (i % cols) * (thumb[0] + gap)
        y = gap + (i // cols) * (thumb[1] + label_h + gap)
        sheet.paste(im, (x, y))
        draw.text((x, y + thumb[1] + 6), f"{i + 1:02d} {p.stem[:24]}", font=face, fill=COLORS["white"])
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out, "PNG", optimize=True)


def main() -> None:
    manifest: dict[str, Any] = {
        "version": "1.2.0",
        "build": "10202026122502",
        "baseTheme": "MaskID Original",
        "locales": {},
    }
    for device in DEVICE_SPECS:
        manifest["locales"][device] = {}
        for locale, items in CREATIVES.items():
            paths: list[Path] = []
            entries = []
            for idx, item in enumerate(items, 1):
                out, src = compose_one(device, locale, idx, item)
                paths.append(out)
                im = Image.open(out)
                entries.append({
                    "order": idx,
                    "file": str(out.relative_to(ROOT)),
                    "source": str(src.relative_to(ROOT)),
                    "size": f"{im.width}x{im.height}",
                    "sha256": sha256(out),
                })
            make_contact_sheet(paths, WORK / "review" / f"contact-{locale}-{device}.png", device)
            manifest["locales"][device][locale] = entries
    (OUTPUT / "MANIFEST.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
    print(f"Generated {sum(len(v) for d in manifest['locales'].values() for v in d.values())} creatives in {OUTPUT}")


if __name__ == "__main__":
    main()
