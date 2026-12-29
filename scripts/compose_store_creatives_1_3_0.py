#!/usr/bin/env python3
"""Ten MaskID 1.3.0 App Store pictures per language and device (iPhone 6.9", iPad 13", iPhone Duo).

Usage: compose_store_creatives_1_3_0.py RAW_DIR OUT_DIR [device] [language]
RAW_DIR/{iphone,ipad,duo}/{es,en}/<scene>.png are real screens taken with `-aso-store`, base theme only.
Every picture shows the whole screen, and most of them enlarge the part that matters.
"""
import html
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
FONT = ROOT / "Shield/Resources/Fonts/BricolageGrotesque-Bold.ttf"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SIZES = {"iphone": (1320, 2868), "ipad": (2064, 2752), "duo": (2853, 2007)}
FOLDER = {"iphone": "iphone-69", "ipad": "ipad-13", "duo": "iphone-duo"}
LOCALE = {"es": "es-ES", "en": "en-US"}

INK, PAPER = "#17324A", "#F4FAF6"
MINT, YELLOW, PINK, BLUE, GREEN, NIGHT, RED = "#DCEBE2", "#F2C53D", "#F3ACB6", "#9CCBE8", "#A9D9A2", "#12261F", "#C22B22"

# scene, background, mascot pose, (headline, line) in Spanish and English. The first three carry the most value.
SLIDES = [
    ("editor", NIGHT, "smile", ("Enseña solo lo justo", "Tapa lo que sobra en tu DNI antes de enviarlo"), ("Show only what they need", "Cover the rest of your ID before you send it")),
    ("new-copy", YELLOW, "doc", ("Una copia para cada quien", "Di para qué es y MaskID sabe qué tapar"), ("A copy for each person", "Say what it’s for. MaskID knows what to cover")),
    ("copies", PINK, "doubt", ("¿Quién tiene tu DNI?", "Recuerda a quién se lo diste y qué enseñaba"), ("Who has your ID?", "Remember who you gave it to and what it showed")),
    ("export", BLUE, "look", ("Te avisa antes de enviar", "Ves qué sigue a la vista y decides tú"), ("A heads-up before you send", "See what is still visible, then decide")),
    ("findings", MINT, "read", ("Lo encuentra. Tú decides.", "Números, fechas, direcciones, caras y firmas"), ("It finds it. You decide.", "Numbers, dates, addresses, faces, signatures")),
    ("search", GREEN, "read", ("Tápalo en cada página", "Busca una palabra y tápala de una vez"), ("Cover it on every page", "Search for a word and hide it all at once")),
    ("exported", YELLOW, "smile", ("Nada oculto debajo", "Una copia plana, comprobada al terminar"), ("Nothing hidden underneath", "A flat copy, checked when it’s done")),
    ("vault", NIGHT, "lock", ("Tu Bóveda, con llave", "Cifrada, con Face ID y sin salir de aquí"), ("Your Vault, locked", "Encrypted, behind Face ID, never leaves here")),
    ("capture", BLUE, "hello", ("Trae cualquier papel", "Escanea, elige una foto o abre un PDF"), ("Bring any document", "Scan it, pick a photo, or open a PDF")),
    ("home", PINK, "hello", ("Todo se queda contigo", "Sin cuenta: se lee en tu dispositivo"), ("It all stays with you", "No account. It’s read on your device")),
]

# The enlarged part: left, top, right, bottom as fractions of the screen, how much bigger, and how far down it moves.
# It has to hide whole rows, never cut a line of text in two.
SHEET = (0.2225, 0.261, 0.7775, 0.739)
CROPS = {
    "iphone": {
        "editor": ((0.031, 0.311, 0.969, 0.584), 1.75, 0),
        "new-copy": {"es": ((0.036, 0.464, 0.964, 0.703), 1.28, 0.004), "en": ((0.036, 0.348, 0.964, 0.436), 1.28, 0)},
        "copies": {"es": ((0.02, 0.183, 0.98, 0.578), 1.25, 0.012), "en": ((0.02, 0.183, 0.98, 0.562), 1.25, 0.012)},
        "export": ((0.036, 0.4255, 0.964, 0.6095), 1.3, 0),
        "findings": ((0.02, 0.146, 0.98, 0.676), 1.28, 0),
    },
    "ipad": {
        "editor": ((0.012, 0.303, 0.655, 0.612), 1.2, 0), "new-copy": (SHEET, 1.45, 0), "copies": (SHEET, 1.45, 0),
        "export": (SHEET, 1.45, 0), "findings": ((0.675, 0.065, 0.99, 0.535), 1.35, 0.05), "search": (SHEET, 1.45, 0),
        "exported": (SHEET, 1.45, 0), "vault": ((0.008, 0.066, 0.992, 0.247), 1.28, 0.012),
        "capture": ((0.008, 0.068, 0.992, 0.345), 1.28, 0.03), "home": ((0.505, 0.062, 0.998, 0.566), 1.45, 0.05),
    },
    "duo": {
        "editor": ((0.012, 0.204, 0.446, 0.594), 1.35, 0),
        "copies": ((0.168, 0.18, 0.838, 0.722), 1.2, 0),
        "export": ((0.168, 0.523, 0.838, 0.768), 1.25, 0),
        "vault": ((0.005, 0.125, 0.9, 0.48), 1.12, 0.03),
    },
}
# Screens shared by two pictures.
SOURCE = {("ipad", "findings"): "editor", ("duo", "findings"): "ocr"}

POSES = {
    "smile": (".mk-smile{transform:translateY(-52px)}", None),
    "hello": (".mk-hat{transform:translateY(-58px) rotate(-13deg)}.mk-face{transform:rotate(3deg)}.mk-smile{transform:translateY(-52px)}", None),
    "look": (".mk-face{transform:translate(14px,8px)}.mk-hat{transform:rotate(-4deg)}", None),
    "read": (".mk-face{transform:translateY(22px)}", None),
    "doubt": (".mk-hat{transform:translateY(-22px) rotate(7deg)}.mk-smile{transform:translateY(-14px)}.mk-face{transform:rotate(-3deg)}", None),
    "doc": (".mk-hat{transform:rotate(-4deg)}.mk-smile{transform:translateY(-52px)}.mk-prop-doc{opacity:1}", None),
    "lock": (".mk-smile{transform:translateY(-14px)}.mk-prop-lock{opacity:1}", None),
}


def mascot(pose: str) -> str:
    svg = (ROOT / "Marketing/AppStore-Connect/CreativeAssets/masked-character.svg").read_text(encoding="utf-8")
    return f"<style>.mk *{{transform-box:fill-box;transform-origin:50% 60%}}.mk-prop{{opacity:0}}{POSES[pose][0]}</style>{svg}"


def rosette(color: str, opacity: float) -> str:
    """The line drawing behind every screen of the app."""
    loops = "".join(f'<ellipse cx="500" cy="500" rx="470" ry="372" transform="rotate({a} 500 500)"/>' for a in range(0, 180, 6))
    return f'<svg class="ros" viewBox="0 0 1000 1000"><g fill="none" stroke="{color}" stroke-width="1.6" opacity="{opacity}">{loops}</g></svg>'


def crop(device: str, lang: str, scene: str, raw: Path, out: Path):
    rule = CROPS[device].get(scene)
    if isinstance(rule, dict):
        rule = rule[lang]
    if not rule:
        return None
    image = Image.open(raw).convert("RGB")
    w, h = image.size
    box, scale, shift = rule
    path = out / f"{device}-{lang}-{scene}-crop.png"
    image.crop(tuple(round(v * s) for v, s in zip(box, (w, h, w, h)))).save(path)
    return path, box, scale, shift


def page(device: str, lang: str, index: int, raw_dir: Path, tmp: Path) -> str:
    scene, ground, pose, es, en = SLIDES[index]
    title, line = map(html.escape, es if lang == "es" else en)
    raw = raw_dir / device / lang / f"{SOURCE.get((device, scene), scene)}.png"
    W, H = SIZES[device]
    sw, sh = Image.open(raw).size
    dark = ground == NIGHT
    text = "#FFFFFF" if dark else INK
    edge = "#CFE5D9" if dark else INK
    piece = crop(device, lang, scene, raw, tmp)

    if device == "duo":
        dw = 1640
        bezel, radius = 26, 92
        dx, dy = W - dw - 2 * bezel - 90, (H - dw * sh / sw - 2 * bezel) / 2
        copy = f"left:110px;top:210px;width:900px;text-align:left"
        tsize, lsize = 138, 58
        mw = 620
        mx, my = 190, H - 640
        front = True
    elif device == "ipad":
        dw = 1500
        bezel, radius = 34, 66
        dx, dy = (W - dw - 2 * bezel) / 2, H - dw * sh / sw - 2 * bezel - 84
        copy = f"left:120px;top:120px;width:{W - 240 - 560}px;text-align:left"
        tsize, lsize = 146, 60
        mw = 600
        mx, my = W - mw - 110, dy - mw * 0.70
        front = False
    else:
        dw = 700 if index == 0 else 880
        bezel, radius = 24, 128
        dx, dy = (W - dw - 2 * bezel) / 2, H - dw * sh / sw - 2 * bezel - 70
        copy = f"left:70px;top:112px;width:{W - 140}px;text-align:center"
        tsize, lsize = 148, 56
        mw = 760 if index == 0 else 440
        side = index % 2 == 1
        mx = (W - mw) / 2 if index == 0 else (W - mw - 50 if side else 50)
        my = dy - mw * 0.70
        front = False
    dh = dw * sh / sw
    ros = {"iphone": 1760, "ipad": 2060, "duo": 1900}[device]

    zoom = ""
    if piece:
        path, (l, t, r, b), scale, shift = piece
        cw = dw * (r - l) * scale
        ch = dh * (b - t) * scale
        cx = min(max(45, dx + bezel + dw * (l + r) / 2 - cw / 2), W - cw - 45)
        cy = dy + bezel + dh * ((t + b) / 2 + shift) - ch / 2
        zoom = f'<div class="zoom" style="left:{cx:.0f}px;top:{cy:.0f}px;width:{cw:.0f}px"><img src="{path.as_uri()}"></div>'

    figure = f'<div class="who" style="left:{mx:.0f}px;top:{my:.0f}px;width:{mw}px">{mascot(pose)}</div>'
    # Simulator pictures leave the Dynamic Island out most of the time.
    island = f'<i style="left:{bezel + dw * 0.3924:.1f}px;top:{bezel + dh * 0.0146:.1f}px;width:{dw * 0.2152:.1f}px;height:{dh * 0.0384:.1f}px"></i>' if device == "iphone" else ""
    screen = f'<div class="dev" style="left:{dx:.0f}px;top:{dy:.0f}px;padding:{bezel}px;border-radius:{radius}px"><img src="{raw.as_uri()}" style="width:{dw}px;height:{dh:.0f}px;border-radius:{radius - bezel}px">{island}</div>'
    body = screen + figure if front else figure + screen
    return f"""<!doctype html><meta charset="utf-8"><style>
@font-face{{font-family:Brico;src:url({FONT.as_uri()})}}
*{{margin:0;box-sizing:border-box}}body{{width:{W}px;height:{H}px;overflow:hidden;position:relative;background:{ground};color:{text};font-family:-apple-system,"SF Pro Text",sans-serif}}
.ros{{position:absolute;width:{ros:.0f}px;left:{dx + bezel + dw / 2 - ros / 2:.0f}px;top:{dy + dh / 2 - ros / 2 + 30:.0f}px}}
.copy{{position:absolute;{copy}}}h1{{font:700 {tsize}px/1.0 Brico;letter-spacing:-.028em;text-wrap:balance}}
p{{margin-top:{lsize * .55:.0f}px;font-size:{lsize}px;line-height:1.22;font-weight:500;text-wrap:balance;opacity:.92}}
.who,.dev,.zoom{{position:absolute}}.who svg{{display:block;width:100%;overflow:visible}}
.dev{{background:#0B1116;box-shadow:0 0 0 5px {edge},0 16px 0 5px {edge if not dark else '#07140F'}}}.dev img{{display:block}}.dev i{{position:absolute;background:#000;border-radius:99px}}
.zoom{{border:7px solid {INK};border-radius:34px;overflow:hidden;box-shadow:0 18px 0 {INK if not dark else '#07140F'};background:#fff}}.zoom img{{display:block;width:100%}}
</style>{rosette('#CFE5D9' if dark else INK, .16 if dark else .13)}<div class="copy"><h1>{title}</h1><p>{line}</p></div>{body}{zoom}"""


def render(device: str, lang: str, index: int, raw_dir: Path, out_dir: Path, tmp: Path) -> Path:
    W, H = SIZES[device]
    source = tmp / f"{device}-{lang}-{index}.html"
    source.write_text(page(device, lang, index, raw_dir, tmp), encoding="utf-8")
    target = out_dir / LOCALE[lang] / FOLDER[device] / f"{index + 1:02d}-{SLIDES[index][0]}.png"
    target.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([
        CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
        f"--user-data-dir={tmp}/chrome-{device}-{lang}-{index}", "--force-device-scale-factor=1",
        f"--window-size={W},{H}", "--virtual-time-budget=3000", f"--screenshot={target}", source.as_uri(),
    ], check=True, capture_output=True, timeout=90)
    image = Image.open(target).convert("RGB")
    assert image.size == (W, H), (target, image.size)
    image.save(target, optimize=True)
    return target


def main() -> None:
    raw_dir, out_dir = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    devices = [sys.argv[3]] if len(sys.argv) > 3 else list(SIZES)
    langs = [sys.argv[4]] if len(sys.argv) > 4 else list(LOCALE)
    with tempfile.TemporaryDirectory() as folder, ThreadPoolExecutor(4) as pool:
        jobs = [pool.submit(render, d, l, i, raw_dir, out_dir, Path(folder)) for d in devices for l in langs for i in range(len(SLIDES))]
        for job in jobs:
            print(job.result().relative_to(out_dir))


if __name__ == "__main__":
    main()
